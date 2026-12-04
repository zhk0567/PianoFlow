import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/song.dart';
import '../../../shared/piano_flow_log.dart';
import '../../library/library_repository.dart';
import '../../practice/score_audio_player.dart';
import '../../shell/mini_play_mode.dart';

export '../../shell/mini_play_mode.dart';

/// 最近列表优先，否则整库；供切歌 / 播完续播使用。
List<SongSummary> resolveMiniPlayerQueue({
  required List<SongSummary> catalog,
  required List<String> recentIds,
}) {
  if (catalog.isEmpty) return const [];
  final byId = {for (final s in catalog) s.id: s};
  final fromRecent = <SongSummary>[
    for (final id in recentIds)
      if (byId.containsKey(id)) byId[id]!,
  ];
  if (fromRecent.isNotEmpty) return fromRecent;
  return List<SongSummary>.of(catalog);
}

SongSummary? songInQueue(List<SongSummary> queue, String? id) {
  if (queue.isEmpty) return null;
  if (id != null) {
    for (final s in queue) {
      if (s.id == id) return s;
    }
  }
  return queue.first;
}

class MiniPlayerState {
  const MiniPlayerState({
    this.currentSongId,
    this.playMode = MiniPlayMode.sequential,
    this.isPlaying = false,
    this.progress = 0,
    this.busy = false,
  });

  final String? currentSongId;
  final MiniPlayMode playMode;
  final bool isPlaying;
  final double progress;
  final bool busy;

  MiniPlayerState copyWith({
    String? currentSongId,
    MiniPlayMode? playMode,
    bool? isPlaying,
    double? progress,
    bool? busy,
    bool clearSong = false,
  }) {
    return MiniPlayerState(
      currentSongId: clearSong ? null : (currentSongId ?? this.currentSongId),
      playMode: playMode ?? this.playMode,
      isPlaying: isPlaying ?? this.isPlaying,
      progress: progress ?? this.progress,
      busy: busy ?? this.busy,
    );
  }
}

class MiniPlayerController extends Notifier<MiniPlayerState> {
  StreamSubscription<bool>? _playingSub;
  StreamSubscription<double>? _positionSub;
  StreamSubscription<void>? _completedSub;
  bool _ignorePosition = false;
  bool _handlingComplete = false;
  final _rng = Random();
  final List<String> _history = [];
  List<SongSummary> _queue = const [];

  ScoreAudioPlayer get _audio => ref.read(scoreAudioProvider);

  @override
  MiniPlayerState build() {
    final audio = ref.read(scoreAudioProvider);
    _playingSub?.cancel();
    _positionSub?.cancel();
    _completedSub?.cancel();

    _playingSub = audio.playingStream.listen((playing) {
      state = state.copyWith(isPlaying: playing);
    });
    _positionSub = audio.positionBeatsStream.listen((pos) {
      if (_ignorePosition) return;
      final dur = audio.durationBeats;
      if (dur <= 0) return;
      final clamped = (pos / dur).clamp(0.0, 1.0);
      if ((clamped - state.progress).abs() < 0.002) return;
      state = state.copyWith(progress: clamped);
    });
    _completedSub = audio.completedStream.listen((_) {
      unawaited(_onCompleted());
    });

    ref.onDispose(() {
      _playingSub?.cancel();
      _positionSub?.cancel();
      _completedSub?.cancel();
    });

    var progress = 0.0;
    final dur = audio.durationBeats;
    if (dur > 0) {
      progress = (audio.positionBeats / dur).clamp(0.0, 1.0);
    }
    return MiniPlayerState(
      currentSongId: audio.score?.id,
      isPlaying: audio.isPlaying,
      progress: progress,
    );
  }

  /// 由 UI 在曲库/最近列表就绪时同步播放队列。
  void bindQueue(List<SongSummary> queue) {
    _queue = List<SongSummary>.unmodifiable(queue);
    if (_queue.isEmpty) {
      if (state.currentSongId != null) {
        state = state.copyWith(clearSong: true);
      }
      return;
    }
    final current = state.currentSongId;
    final stillThere =
        current != null && _queue.any((s) => s.id == current);
    if (!stillThere) {
      state = state.copyWith(currentSongId: _queue.first.id);
    }
  }

  void cyclePlayMode() {
    final next = state.playMode.nextMode;
    state = state.copyWith(playMode: next);
    pianoFlowLog('MiniPlayer', 'playMode → ${next.name}');
  }

  void previewSeek(double fraction) {
    _ignorePosition = true;
    state = state.copyWith(progress: fraction.clamp(0.0, 1.0));
  }

  Future<void> commitSeek(double fraction) async {
    final audio = _audio;
    final dur = audio.durationBeats;
    final clamped = fraction.clamp(0.0, 1.0);
    state = state.copyWith(progress: clamped);
    if (dur <= 0) {
      _ignorePosition = false;
      return;
    }
    try {
      await audio.seek(clamped * dur);
      pianoFlowLog(
        'MiniPlayer',
        'seek ${(clamped * 100).toStringAsFixed(0)}% '
        '(${audio.score?.id ?? "?"})',
      );
    } catch (e, st) {
      pianoFlowLog('MiniPlayer', 'seek failed: $e\n$st');
    } finally {
      _ignorePosition = false;
    }
  }

  Future<void> togglePlay(SongSummary song) async {
    if (state.busy) return;
    state = state.copyWith(busy: true, currentSongId: song.id);
    bindQueue(_queue.isEmpty ? [song] : _queue);
    final audio = _audio;
    try {
      if (audio.isPlaying && audio.score?.id == song.id) {
        await audio.pause();
        pianoFlowLog('MiniPlayer', 'paused ${song.id}');
        return;
      }
      final needLoad = audio.score?.id != song.id;
      if (needLoad) {
        await _loadDemo(song);
      }
      await audio.play();
      pianoFlowLog('MiniPlayer', 'playing ${song.id}');
    } catch (e, st) {
      pianoFlowLog('MiniPlayer', 'play failed (${song.id}): $e\n$st');
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  Future<void> playNext({bool autoplay = true}) async {
    if (_queue.isEmpty || state.busy) return;
    final currentId = state.currentSongId ?? _queue.first.id;
    final SongSummary next;
    switch (state.playMode) {
      case MiniPlayMode.shuffle:
        next = _pickShuffleNext(currentId);
      case MiniPlayMode.sequential:
      case MiniPlayMode.singleLoop:
        next = _pickSequential(currentId, delta: 1);
    }
    if (currentId != next.id) {
      _history.add(currentId);
      if (_history.length > 40) {
        _history.removeRange(0, _history.length - 40);
      }
    }
    await _switchTo(next, autoplay: autoplay);
  }

  Future<void> playPrevious({bool autoplay = true}) async {
    if (_queue.isEmpty || state.busy) return;
    final audio = _audio;
    final dur = audio.durationBeats;
    final pos = audio.positionBeats;
    // 播放超过约 5% 时「上一首」先回到开头（常见播放器习惯）。
    if (dur > 0 && pos / dur > 0.05) {
      await commitSeek(0);
      if (autoplay && !audio.isPlaying) {
        try {
          await audio.play();
        } catch (e, st) {
          pianoFlowLog('MiniPlayer', 'replay after restart failed: $e\n$st');
        }
      }
      return;
    }

    SongSummary? prev;
    if (state.playMode == MiniPlayMode.shuffle && _history.isNotEmpty) {
      while (_history.isNotEmpty && prev == null) {
        final id = _history.removeLast();
        for (final s in _queue) {
          if (s.id == id) {
            prev = s;
            break;
          }
        }
      }
    }
    prev ??= _pickSequential(
      state.currentSongId ?? _queue.first.id,
      delta: -1,
    );
    await _switchTo(prev, autoplay: autoplay);
  }

  Future<void> stopBeforePractice(SongSummary song) async {
    if (state.busy) return;
    state = state.copyWith(busy: true, currentSongId: song.id);
    try {
      final audio = _audio;
      if (audio.isPlaying || audio.score != null) {
        await audio.stop();
      }
    } catch (e, st) {
      pianoFlowLog('MiniPlayer', 'stop before practice failed: $e\n$st');
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  Future<void> _onCompleted() async {
    if (_handlingComplete) return;
    _handlingComplete = true;
    try {
      if (_queue.isEmpty) return;
      final current = songInQueue(_queue, state.currentSongId);
      if (current == null) return;
      switch (state.playMode) {
        case MiniPlayMode.singleLoop:
          try {
            state = state.copyWith(progress: 0);
            await _audio.seek(0);
            await _audio.play();
            pianoFlowLog('MiniPlayer', 'loop ${current.id}');
          } catch (e, st) {
            pianoFlowLog(
              'MiniPlayer',
              'loop failed (${current.id}): $e\n$st',
            );
          }
        case MiniPlayMode.sequential:
        case MiniPlayMode.shuffle:
          await playNext(autoplay: true);
      }
    } catch (e, st) {
      pianoFlowLog('MiniPlayer', 'onCompleted failed: $e\n$st');
    } finally {
      _handlingComplete = false;
    }
  }

  Future<void> _switchTo(SongSummary song, {required bool autoplay}) async {
    if (state.busy) return;
    state = state.copyWith(
      busy: true,
      currentSongId: song.id,
      progress: 0,
    );
    final audio = _audio;
    try {
      await _loadDemo(song);
      if (autoplay) {
        await audio.play();
        pianoFlowLog('MiniPlayer', 'playing ${song.id}');
      }
    } catch (e, st) {
      pianoFlowLog('MiniPlayer', 'switch failed (${song.id}): $e\n$st');
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  Future<void> _loadDemo(SongSummary song) async {
    pianoFlowLog('MiniPlayer', 'loading demo ${song.id}');
    final score =
        await ref.read(libraryRepositoryProvider).loadScore(song.asset);
    await _audio.load(score);
    _audio.setMetronome(false);
    state = state.copyWith(progress: 0, currentSongId: song.id);
  }

  SongSummary _pickSequential(String currentId, {required int delta}) {
    final idx = _queue.indexWhere((s) => s.id == currentId);
    final base = idx < 0 ? 0 : idx;
    final next = (base + delta) % _queue.length;
    final normalized = next < 0 ? next + _queue.length : next;
    return _queue[normalized];
  }

  SongSummary _pickShuffleNext(String currentId) {
    if (_queue.length == 1) return _queue.first;
    final others = [for (final s in _queue) if (s.id != currentId) s];
    return others[_rng.nextInt(others.length)];
  }
}

final miniPlayerProvider =
    NotifierProvider<MiniPlayerController, MiniPlayerState>(
  MiniPlayerController.new,
);
