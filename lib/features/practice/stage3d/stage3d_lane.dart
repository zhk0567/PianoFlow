import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/models/song.dart';
import '../../../shared/piano_flow_log.dart';
import '../practice_clock.dart';
import 'stage3d_runtime.dart';

/// WebGL Three.js stage surface synced to practice notes / clock / highlights.
class Stage3dLane extends StatefulWidget {
  const Stage3dLane({
    super.key,
    required this.notes,
    required this.positionBeats,
    this.clock,
    this.waitingFor = const {},
    this.highlighted = const {},
    this.highlightAt,
    this.previewMode = false,
    this.previewBpm = 96,
    this.previewDurationBeats = 16,
  });

  final List<ScoreNote> notes;

  /// Used when [clock] is null and [previewMode] is false.
  final double positionBeats;
  final PracticeClock? clock;
  final Set<int> waitingFor;
  final Map<int, Hand> highlighted;

  /// When set with [clock], recomputed on clock ticks (practice page).
  final Map<int, Hand> Function(double pos)? highlightAt;

  /// Home stage: JS drives the clock — no Dart executeScript flood.
  final bool previewMode;
  final double previewBpm;
  final double previewDurationBeats;

  @override
  State<Stage3dLane> createState() => _Stage3dLaneState();
}

class _Stage3dLaneState extends State<Stage3dLane> {
  final _runtime = Stage3dRuntime.instance;
  int? _notesStamp;
  double _lastBeats = double.nan;
  String _lastHi = '';
  Size? _lastSize;
  bool _booting = true;
  String? _bootError;

  @override
  void initState() {
    super.initState();
    _runtime.addControllerListener(_onController);
    widget.clock?.addListener(_onClock);
    unawaited(_boot());
  }

  @override
  void didUpdateWidget(covariant Stage3dLane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clock != widget.clock) {
      oldWidget.clock?.removeListener(_onClock);
      widget.clock?.addListener(_onClock);
    }
    if (!identical(oldWidget.notes, widget.notes)) {
      unawaited(_syncNotes());
    }
    if (!widget.previewMode &&
        (oldWidget.waitingFor != widget.waitingFor ||
            oldWidget.highlighted != widget.highlighted)) {
      unawaited(_syncHighlights());
    }
    if (!widget.previewMode &&
        widget.clock == null &&
        (widget.positionBeats - _lastBeats).abs() > 0.02) {
      _runtime.pushPositionCoalesced(widget.positionBeats);
      _lastBeats = widget.positionBeats;
    }
    if (widget.previewMode &&
        (oldWidget.previewBpm != widget.previewBpm ||
            oldWidget.previewDurationBeats != widget.previewDurationBeats ||
            !identical(oldWidget.notes, widget.notes))) {
      unawaited(_startPreview());
    }
  }

  @override
  void dispose() {
    widget.clock?.removeListener(_onClock);
    _runtime.removeControllerListener(_onController);
    if (widget.previewMode) {
      unawaited(_runtime.stopPreview());
    }
    super.dispose();
  }

  void _onController() {
    if (mounted) setState(() {});
  }

  void _onClock() {
    final c = widget.clock;
    if (c == null || widget.previewMode) return;
    _runtime.pushPositionCoalesced(c.positionBeats);
    if (widget.highlightAt != null) {
      unawaited(_syncHighlights());
    }
  }

  Future<void> _boot() async {
    if (!stage3dPlatformSupported) {
      setState(() {
        _booting = false;
        _bootError = 'Stage3D 仅 Windows';
      });
      return;
    }
    try {
      await _runtime.ensureReady();
      if (!mounted) return;
      await _syncNotes();
      if (widget.previewMode) {
        await _startPreview();
      } else {
        await _syncHighlights();
        await _runtime.pushPosition(
          widget.clock?.positionBeats ?? widget.positionBeats,
        );
      }
      setState(() {
        _booting = false;
        _bootError = null;
      });
    } catch (e, st) {
      pianoFlowLog('Stage3D', 'lane boot failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _booting = false;
        _bootError = '3D 舞台加载失败';
      });
    }
  }

  Future<void> _startPreview() async {
    if (!_runtime.isPageReady) return;
    await _runtime.playPreview(
      bpm: widget.previewBpm,
      durationBeats: widget.previewDurationBeats,
    );
  }

  int _notesContentStamp(List<ScoreNote> notes) {
    var h = notes.length;
    if (notes.isEmpty) return h;
    final a = notes.first;
    final b = notes.last;
    h = Object.hash(h, a.midi, a.start, b.midi, b.start, b.duration);
    if (notes.length > 2) {
      final m = notes[notes.length ~/ 2];
      h = Object.hash(h, m.midi, m.start);
    }
    return h;
  }

  Future<void> _syncNotes() async {
    if (!_runtime.isPageReady) return;
    final stamp = _notesContentStamp(widget.notes);
    if (_notesStamp == stamp) return;
    _notesStamp = stamp;
    await _runtime.pushNotes(widget.notes);
  }

  Map<int, Hand> _currentHighlighted() {
    final at = widget.highlightAt;
    final c = widget.clock;
    if (at != null && c != null) return at(c.positionBeats);
    return widget.highlighted;
  }

  Future<void> _syncHighlights() async {
    if (!_runtime.isPageReady || widget.previewMode) return;
    final hi = _currentHighlighted();
    final key =
        '${widget.waitingFor.join(',')}|${hi.keys.join(',')}';
    if (key == _lastHi) return;
    _lastHi = key;
    await _runtime.pushHighlights(
      waiting: widget.waitingFor,
      highlighted: hi.keys,
    );
  }

  Future<void> _syncSize(Size size) async {
    if (!_runtime.isPageReady) return;
    if (_lastSize != null &&
        (_lastSize!.width - size.width).abs() < 1 &&
        (_lastSize!.height - size.height).abs() < 1) {
      return;
    }
    _lastSize = size;
    await _runtime.pushResize(size);
  }

  @override
  Widget build(BuildContext context) {
    if (_bootError != null) {
      return ColoredBox(
        color: const Color(0xFF05070B),
        child: Center(
          child: Text(
            _bootError!,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_syncSize(size));
        });
        return Stack(
          fit: StackFit.expand,
          children: [
            _runtime.buildView(),
            if (_booting)
              const ColoredBox(
                color: Color(0xFF05070B),
                child: Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFE0A35A),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
