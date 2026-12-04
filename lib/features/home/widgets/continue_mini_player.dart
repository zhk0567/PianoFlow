import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/models/song.dart';
import '../../library/library_repository.dart';
import '../../library/user_library_store.dart';
import '../../shell/vinyl_player_bar.dart';
import 'mini_player_controller.dart';

/// 底栏玻璃岛上半：迷你 now-playing（嵌在 [ShellGlassDock.header]）。
///
/// Play/pause = 只播示范音；「继续练习」= 进跟弹页。
class ContinueMiniPlayer extends ConsumerStatefulWidget {
  const ContinueMiniPlayer({super.key});

  @override
  ConsumerState<ContinueMiniPlayer> createState() => _ContinueMiniPlayerState();
}

class _ContinueMiniPlayerState extends ConsumerState<ContinueMiniPlayer> {
  List<SongSummary> _pendingQueue = const [];
  bool _queueSyncScheduled = false;

  void _syncQueue(List<SongSummary> queue) {
    _pendingQueue = queue;
    if (_queueSyncScheduled) return;
    _queueSyncScheduled = true;
    // 避免在 build 同步改 Notifier；下一帧绑定切歌队列。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queueSyncScheduled = false;
      if (!mounted) return;
      ref.read(miniPlayerProvider.notifier).bindQueue(_pendingQueue);
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final recent = ref.watch(userLibraryProvider).recent;
    final mp = ref.watch(miniPlayerProvider);

    if (recent.isEmpty) return const SizedBox.shrink();

    return catalog.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) {
        debugPrint('[PianoFlow/Library] mini player catalog error');
        return const SizedBox.shrink();
      },
      data: (songs) {
        final queue = resolveMiniPlayerQueue(
          catalog: songs,
          recentIds: recent,
        );
        if (queue.isEmpty) return const SizedBox.shrink();
        _syncQueue(queue);

        final song = songInQueue(queue, mp.currentSongId) ?? queue.first;
        final ctrl = ref.read(miniPlayerProvider.notifier);
        final showingThis =
            mp.currentSongId == null || mp.currentSongId == song.id;

        void withQueue(Future<void> Function() action) {
          ctrl.bindQueue(queue);
          unawaited(action());
        }

        return VinylPlayerBar(
          song: song,
          isPlaying: showingThis && mp.isPlaying,
          progress: showingThis ? mp.progress : 0,
          playMode: mp.playMode,
          embedded: true,
          onPlayPause: () => withQueue(() => ctrl.togglePlay(song)),
          onContinue: () => unawaited(_goPractice(song)),
          onSeekPreview: ctrl.previewSeek,
          onSeek: (v) => unawaited(ctrl.commitSeek(v)),
          onPrevious: () => withQueue(ctrl.playPrevious),
          onNext: () => withQueue(ctrl.playNext),
          onCyclePlayMode: ctrl.cyclePlayMode,
        );
      },
    );
  }

  Future<void> _goPractice(SongSummary song) async {
    await ref.read(miniPlayerProvider.notifier).stopBeforePractice(song);
    if (!mounted) return;
    context.push('/practice/${song.id}');
  }
}
