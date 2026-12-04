import 'package:flutter_test/flutter_test.dart';
import 'package:piano_flow/features/practice/practice_constants.dart';

void main() {
  test('特效开：谱区贴刻线高度，多余高度给瀑布', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 700,
      compact: false,
      showFalling: true,
      staffInk: 210,
    );
    expect(lanes.staff, 210);
    expect(lanes.keyboard, PracticeConstants.keyboardHComfort);
    expect(lanes.falling, greaterThan(200));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(700, 0.01),
    );
  });

  test('特效关：谱贴刻线，多余给上方留白（不撑出空谱垫）', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 700,
      compact: false,
      showFalling: false,
      staffInk: 210,
    );
    expect(lanes.keyboard, PracticeConstants.keyboardHComfort);
    expect(lanes.staff, 210);
    expect(lanes.falling, greaterThan(200));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(700, 0.01),
    );
  });

  test('特效关：矮窗口仍保住键盘底线', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 220,
      compact: true,
      showFalling: false,
      staffInk: 200,
    );
    expect(lanes.keyboard, lessThanOrEqualTo(PracticeConstants.keyboardHCompact));
    expect(lanes.keyboard, greaterThan(0));
    expect(lanes.staff, lessThanOrEqualTo(200));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(220, 0.01),
    );
  });

  test('折叠谱 + 关特效：琴键不吃满屏，多余给上方留白', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 700,
      compact: false,
      showFalling: false,
      staffInk: 210,
      staffCollapsed: true,
    );
    expect(lanes.staff, 0);
    expect(lanes.keyboard, PracticeConstants.keyboardHComfort);
    expect(lanes.falling, greaterThan(400));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(700, 0.01),
    );
  });

  test('琴键高度与折叠谱/特效开关无关', () {
    const stageH = 720.0;
    final variants = <({bool showFalling, bool staffCollapsed})>[
      (showFalling: true, staffCollapsed: false),
      (showFalling: true, staffCollapsed: true),
      (showFalling: false, staffCollapsed: false),
      (showFalling: false, staffCollapsed: true),
    ];
    for (final v in variants) {
      final lanes = PracticeConstants.stageColumn(
        stageHeight: stageH,
        compact: false,
        showFalling: v.showFalling,
        staffInk: 210,
        staffCollapsed: v.staffCollapsed,
      );
      expect(
        lanes.keyboard,
        PracticeConstants.keyboardHComfort,
        reason: 'showFalling=${v.showFalling} collapsed=${v.staffCollapsed}',
      );
    }
  });

  test('未回报刻线高度时用一行回退，而不是 310 的空井', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 800,
      compact: false,
      showFalling: true,
    );
    expect(lanes.staff, PracticeConstants.staffInkFallbackComfort);
    expect(lanes.staff, lessThan(280));
    expect(lanes.falling, greaterThan(lanes.staff));
  });

  test('D02 staff bias：矮窗 + 大 staffInk 不抛 clamp 错', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 360,
      compact: true,
      showFalling: true,
      staffInk: 400,
      bias: StageLaneBias.staff,
    );
    expect(lanes.staff + lanes.keyboard + lanes.falling, lessThanOrEqualTo(360));
    expect(lanes.staff, greaterThan(0));
  });

  test('D01 waterfall bias + 折叠谱：谱高为 0', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 700,
      compact: false,
      showFalling: true,
      staffInk: 210,
      bias: StageLaneBias.waterfall,
      staffCollapsed: true,
    );
    expect(lanes.staff, 0);
    expect(lanes.falling, greaterThan(0));
  });

  test('D01 waterfall bias + 大 staffInk：瀑布仍 ≥ minFall', () {
    final lanes = PracticeConstants.stageColumn(
      stageHeight: 700,
      compact: false,
      showFalling: true,
      staffInk: 400,
      bias: StageLaneBias.waterfall,
    );
    expect(
      lanes.falling,
      greaterThanOrEqualTo(PracticeConstants.fallingMinHeightComfortFx),
    );
    expect(lanes.staff, lessThanOrEqualTo(220));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(700, 0.01),
    );
  });

  test('D03 balanced：矮 stageHeight + 大 staffInk 仍保键盘与瀑布下限', () {
    const stageH = 360.0;
    final lanes = PracticeConstants.stageColumn(
      stageHeight: stageH,
      compact: true,
      showFalling: true,
      staffInk: 400,
      bias: StageLaneBias.balanced,
    );
    expect(
      lanes.keyboard,
      greaterThanOrEqualTo(88),
    );
    expect(
      lanes.falling,
      greaterThanOrEqualTo(PracticeConstants.fallingMinHeightCompactFx),
    );
    // 谱区可被压矮，但不能反过来把可视化吃光。
    expect(lanes.staff, lessThan(lanes.keyboard + lanes.falling));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(stageH, 0.01),
    );
  });

  test('D03 balanced：更矮窗时键盘优先，瀑布仍 > 0', () {
    const stageH = 220.0;
    final lanes = PracticeConstants.stageColumn(
      stageHeight: stageH,
      compact: true,
      showFalling: true,
      staffInk: 400,
      bias: StageLaneBias.balanced,
    );
    expect(lanes.keyboard, greaterThanOrEqualTo(88));
    expect(lanes.falling, greaterThan(0));
    expect(
      lanes.falling +
          lanes.keyboard +
          lanes.staff +
          PracticeConstants.stageLaneGap,
      closeTo(stageH, 0.01),
    );
  });
}
