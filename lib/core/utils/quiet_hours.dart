class QuietHoursHelper {
  const QuietHoursHelper._();

  static int? parseMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  static bool isWithinQuietHours({
    required int minuteOfDay,
    required String startHhmm,
    required String endHhmm,
  }) {
    final start = parseMinutes(startHhmm);
    final end = parseMinutes(endHhmm);
    if (start == null || end == null || start == end) return false;
    if (start < end) {
      return minuteOfDay >= start && minuteOfDay < end;
    }
    return minuteOfDay >= start || minuteOfDay < end;
  }

  /// Menghasilkan maksimal 8 slot pengingat air (ID 201-208) di luar rentang Quiet Hours.
  static List<(int hour, int minute)> generateWaterSlots({
    required int intervalHours,
    required String quietStartHhmm,
    required String quietEndHhmm,
    int maxSlots = 8,
  }) {
    final safeInterval = intervalHours < 1 ? 2 : intervalHours;
    final slots = <(int, int)>[];
    for (
      var hour = 6;
      hour < 24 && slots.length < maxSlots;
      hour += safeInterval
    ) {
      final mins = hour * 60;
      if (!isWithinQuietHours(
        minuteOfDay: mins,
        startHhmm: quietStartHhmm,
        endHhmm: quietEndHhmm,
      )) {
        slots.add((hour, 0));
      }
    }
    return slots;
  }
}
