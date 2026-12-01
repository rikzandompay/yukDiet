import 'package:intl/intl.dart';

class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _intFormat = NumberFormat('#,##0', 'id_ID');
  static final NumberFormat _decFormat = NumberFormat('#,##0.#', 'id_ID');

  static String integer(num value) => _intFormat.format(value.round());

  static String decimal(num value) => _decFormat.format(value);

  static String kcal(num value) => '${integer(value)} kkal';

  static String grams(num value) => '${decimal(value)} g';

  static String ml(int value) => '${integer(value)} ml';

  static String kg(num value) => '${decimal(value)} kg';

  static String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi,';
    if (hour >= 11 && hour < 15) return 'Selamat siang,';
    if (hour >= 15 && hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  static String isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String shortTime(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
