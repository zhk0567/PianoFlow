import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:webview_windows/webview_windows.dart';

import '../../../shared/models/song.dart';
import '../../../shared/piano_flow_log.dart';
import '../practice_constants.dart';

void _log(String m) => pianoFlowLog('Stage3D', m);

/// Windows-only WebGL stage (WebView2 + Three.js).
bool get stage3dPlatformSupported =>
    !kIsWeb && Platform.isWindows;

/// Process-wide Three.js cinematic stage.
///
/// Serves [assets/stage3d] over localhost; Dart pushes notes / clock / highlights.
/// One [Webview] host at a time — home preview and practice must not mount together.
class Stage3dRuntime {
  Stage3dRuntime._();
  static final Stage3dRuntime instance = Stage3dRuntime._();

  final WebviewController controller = WebviewController();
  Future<void>? _ready;
  bool _pageReady = false;
  HttpServer? _http;
  int? _port;
  String? _root;
  StreamSubscription<dynamic>? _msgSub;
  VoidCallback? _controllerListener;

  /// Bump when `assets/stage3d/stage.js` changes so WebView reloads fresh copy.
  static const _assetEpoch = '20261203-keys1';
  String? _loadedEpoch;

  bool get isPageReady => _pageReady;
  bool get isInitialized => controller.value.isInitialized;

  void prewarm() {
    if (!stage3dPlatformSupported) return;
    unawaited(ensureReady());
  }

  Future<void> ensureReady() {
    if (!stage3dPlatformSupported) {
      return Future.error(StateError('Stage3D 仅支持 Windows'));
    }
    return _ready ??= () async {
      try {
        await _init();
      } catch (e, st) {
        _log('ensureReady FAILED: $e\n$st');
        _ready = null;
        rethrow;
      }
    }();
  }

  Future<void> _init() async {
    if (!controller.value.isInitialized) {
      await controller.initialize();
      await controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);
      await controller.setBackgroundColor(const Color(0xFF05070B));
    }
    _msgSub ??= controller.webMessage.listen((msg) {
      final s = msg?.toString() ?? '';
      if (s.contains('"type":"ready"')) {
        _pageReady = true;
        _log('page ready');
      } else if (s.isNotEmpty) {
        _log('msg $s');
      }
    });

    final dir = await _materializeAssets();
    _root = dir;
    if (_http == null) {
      _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _port = _http!.port;
      _http!.listen(_handleHttp);
      _log('HTTP http://127.0.0.1:$_port/ root=$dir');
    }
    if (_loadedEpoch == _assetEpoch && _pageReady) {
      _log('assets already loaded epoch=$_assetEpoch');
      return;
    }
    final url =
        'http://127.0.0.1:$_port/index.html?v=$_assetEpoch';
    _pageReady = false;
    _log('load $url');
    await controller.loadUrl(url);
    final sw = Stopwatch()..start();
    while (!_pageReady && sw.elapsed < const Duration(seconds: 8)) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    if (!_pageReady) {
      _log('ready timeout — continue');
      _pageReady = true;
    }
    _loadedEpoch = _assetEpoch;
  }

  Future<String> _materializeAssets() async {
    final support = await getApplicationSupportDirectory();
    final root = p.join(support.path, 'stage3d_web');
    const names = <String>[
      'index.html',
      'stage.js',
      'vendor/three.min.js',
    ];
    for (final rel in names) {
      final data = await rootBundle.load('assets/stage3d/$rel');
      final out = File(p.join(root, rel.replaceAll('/', p.separator)));
      await out.parent.create(recursive: true);
      await out.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return root;
  }

  Future<void> _handleHttp(HttpRequest req) async {
    try {
      var path = req.uri.path;
      if (path == '/' || path.isEmpty) path = '/index.html';
      final rel = path.startsWith('/') ? path.substring(1) : path;
      final file = File(p.join(_root!, rel.replaceAll('/', p.separator)));
      if (!await file.exists()) {
        req.response.statusCode = 404;
        await req.response.close();
        return;
      }
      final lower = file.path.toLowerCase();
      req.response.headers.set('Cache-Control', 'no-store');
      if (lower.endsWith('.html')) {
        req.response.headers.contentType = ContentType.html;
      } else if (lower.endsWith('.js')) {
        req.response.headers.contentType = ContentType(
          'application',
          'javascript',
          charset: 'utf-8',
        );
      } else {
        req.response.headers.contentType = ContentType.binary;
      }
      await req.response.addStream(file.openRead());
      await req.response.close();
    } catch (e, st) {
      _log('http error: $e\n$st');
      try {
        req.response.statusCode = 500;
        await req.response.close();
      } catch (_) {}
    }
  }

  bool _jsBusy = false;
  final List<String> _jsQueue = [];
  double? _coalescedBeats;
  bool _posScheduled = false;

  Future<void> _js(String script) async {
    await ensureReady();
    if (script.isNotEmpty) _jsQueue.add(script);
    await _flushJs();
  }

  Future<void> _flushJs() async {
    if (_jsBusy) return;
    _jsBusy = true;
    try {
      while (_jsQueue.isNotEmpty) {
        final batch = _jsQueue.join('\n');
        _jsQueue.clear();
        try {
          await controller.executeScript(batch);
        } catch (e, st) {
          _log('js failed: $e\n$st');
        }
      }
    } finally {
      _jsBusy = false;
      if (_jsQueue.isNotEmpty) unawaited(_flushJs());
    }
  }

  Future<void> pushNotes(List<ScoreNote> notes) async {
    final list = [
      for (final n in notes)
        {
          'midi': n.midi,
          'start': n.start,
          'duration': n.duration,
          'hand': n.hand == Hand.left ? 'left' : 'right',
        },
    ];
    await _js('window.Stage3D&&Stage3D.setNotes(${jsonEncode(list)});');
  }

  /// Coalesce to ~20 Hz — WebView executeScript every frame is the main lag source.
  void pushPositionCoalesced(double beats) {
    _coalescedBeats = beats;
    if (_posScheduled) return;
    _posScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 50), () async {
      _posScheduled = false;
      final b = _coalescedBeats;
      if (b == null) return;
      await pushPosition(b);
    });
  }

  Future<void> pushPosition(double beats) async {
    final look = PracticeConstants.fallingLookAheadBeats;
    await _js(
      'window.Stage3D&&Stage3D.setPosition(${beats.toStringAsFixed(4)},$look);',
    );
  }

  Future<void> pushHighlights({
    required Set<int> waiting,
    required Iterable<int> highlighted,
  }) async {
    final payload = jsonEncode({
      'waiting': waiting.toList(),
      'highlighted': highlighted.toList(),
    });
    await _js('window.Stage3D&&Stage3D.setHighlights($payload);');
  }

  Future<void> pushResize(Size size) async {
    final w = size.width.round().clamp(2, 8192);
    final h = size.height.round().clamp(2, 8192);
    await _js('window.Stage3D&&Stage3D.resize($w,$h);');
  }

  Future<void> playPreview({
    required double bpm,
    required double durationBeats,
  }) async {
    await _js(
      'window.Stage3D&&Stage3D.playPreview({bpm:$bpm,duration:$durationBeats});',
    );
  }

  Future<void> stopPreview() async {
    await _js('window.Stage3D&&Stage3D.stopPreview&&Stage3D.stopPreview();');
  }

  /// Force re-copy assets + reload (after stage.js edits).
  Future<void> reloadAssets() async {
    _pageReady = false;
    _loadedEpoch = null;
    _ready = null;
    await ensureReady();
  }

  /// Listen for controller init so [buildView] can rebuild.
  void addControllerListener(VoidCallback listener) {
    _controllerListener = listener;
    controller.addListener(listener);
  }

  void removeControllerListener(VoidCallback listener) {
    controller.removeListener(listener);
    if (identical(_controllerListener, listener)) {
      _controllerListener = null;
    }
  }

  Widget buildView({Key? key}) {
    if (!controller.value.isInitialized) {
      return ColoredBox(
        key: key,
        color: const Color(0xFF05070B),
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFE0A35A),
            ),
          ),
        ),
      );
    }
    final view = Webview(
      controller,
      permissionRequested: (url, kind, isUserInitiated) async =>
          WebviewPermissionDecision.deny,
    );
    if (key == null) return view;
    return KeyedSubtree(key: key, child: view);
  }
}
