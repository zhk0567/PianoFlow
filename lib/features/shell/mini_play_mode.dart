import 'package:flutter/material.dart';

/// 迷你示范音播放模式（顺序 ↔ 随机 ↔ 单曲循环）。
enum MiniPlayMode {
  sequential,
  shuffle,
  singleLoop;

  MiniPlayMode get nextMode => switch (this) {
        MiniPlayMode.sequential => MiniPlayMode.shuffle,
        MiniPlayMode.shuffle => MiniPlayMode.singleLoop,
        MiniPlayMode.singleLoop => MiniPlayMode.sequential,
      };

  String get labelZh => switch (this) {
        MiniPlayMode.sequential => '顺序播放',
        MiniPlayMode.shuffle => '随机播放',
        MiniPlayMode.singleLoop => '单曲循环',
      };

  IconData get icon => switch (this) {
        MiniPlayMode.sequential => Icons.repeat_rounded,
        MiniPlayMode.shuffle => Icons.shuffle_rounded,
        MiniPlayMode.singleLoop => Icons.repeat_one_rounded,
      };
}
