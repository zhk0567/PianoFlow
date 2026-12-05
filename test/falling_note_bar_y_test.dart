import 'package:flutter_test/flutter_test.dart';
import 'package:piano_flow/features/practice/widgets/falling_notes_lane.dart';

void main() {
  const hitY = 400.0;
  const ppb = 80.0;

  test('before onset: full bar approaches above hit line', () {
    final y = fallingNoteBarY(
      positionBeats: 0,
      noteStart: 2,
      noteDuration: 1,
      hitY: hitY,
      pixelsPerBeat: ppb,
    )!;
    expect(y.bottom, hitY - 2 * ppb);
    expect(y.bottom - y.top, 1 * ppb);
    expect(y.bottom, lessThan(hitY));
  });

  test('at onset: bottom pins to hit line', () {
    final y = fallingNoteBarY(
      positionBeats: 2,
      noteStart: 2,
      noteDuration: 1,
      hitY: hitY,
      pixelsPerBeat: ppb,
    )!;
    expect(y.bottom, hitY);
    expect(y.bottom - y.top, closeTo(1 * ppb, 1e-9));
  });

  test('mid sustain: shrinks upward, never below hit line', () {
    final y = fallingNoteBarY(
      positionBeats: 2.5,
      noteStart: 2,
      noteDuration: 1,
      hitY: hitY,
      pixelsPerBeat: ppb,
    )!;
    expect(y.bottom, hitY);
    expect(y.bottom - y.top, closeTo(0.5 * ppb, 1e-9));
    expect(y.top, lessThanOrEqualTo(hitY));
  });

  test('at end: gone', () {
    expect(
      fallingNoteBarY(
        positionBeats: 3,
        noteStart: 2,
        noteDuration: 1,
        hitY: hitY,
        pixelsPerBeat: ppb,
      ),
      isNull,
    );
  });
}
