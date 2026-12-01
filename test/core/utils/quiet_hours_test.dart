import 'package:flutter_test/flutter_test.dart';
import 'package:yukdiet/core/utils/quiet_hours.dart';

void main() {
  group('QuietHoursHelper', () {
    test('detects midnight-crossing quiet hours correctly', () {
      expect(
        QuietHoursHelper.isWithinQuietHours(
          minuteOfDay: 23 * 60 + 30,
          startHhmm: '22:00',
          endHhmm: '06:00',
        ),
        isTrue,
      );
      expect(
        QuietHoursHelper.isWithinQuietHours(
          minuteOfDay: 5 * 60 + 45,
          startHhmm: '22:00',
          endHhmm: '06:00',
        ),
        isTrue,
      );
      expect(
        QuietHoursHelper.isWithinQuietHours(
          minuteOfDay: 12 * 60,
          startHhmm: '22:00',
          endHhmm: '06:00',
        ),
        isFalse,
      );
    });

    test('generates up to 8 water slots outside quiet hours', () {
      final slots = QuietHoursHelper.generateWaterSlots(
        intervalHours: 2,
        quietStartHhmm: '22:00',
        quietEndHhmm: '06:00',
      );
      expect(slots.length, 8);
      expect(slots.first, (6, 0));
      expect(slots.last, (20, 0));
    });
  });
}
