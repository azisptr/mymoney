import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _day = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _dayLong = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final DateFormat _shortDay = DateFormat('d MMM', 'id_ID');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy', 'id_ID');
  static final DateFormat _time = DateFormat('HH:mm', 'id_ID');
  static final DateFormat _apiDate = DateFormat('yyyy-MM-dd');

  static String day(DateTime date) => _day.format(date.toLocal());

  static String shortDay(DateTime date) => _shortDay.format(date.toLocal());

  static String dayLong(DateTime date) => _dayLong.format(date.toLocal());

  static String monthYear(DateTime date) => _monthYear.format(date.toLocal());

  static String time(DateTime date) => _time.format(date.toLocal());

  /// Kolom DATE backend dikirim sebagai UTC tengah malam; baca komponen UTC agar tidak bergeser.
  static String dateOnly(DateTime date) {
    final utc = date.toUtc();
    return _day.format(DateTime(utc.year, utc.month, utc.day));
  }

  /// Untuk body request kolom DATE: `YYYY-MM-DD` dari tanggal kalender lokal pengguna.
  static String toApiDate(DateTime date) => _apiDate.format(date);

  /// Label kelompok riwayat transaksi: Hari ini / Kemarin / Selasa, 17 November 2026.
  static String groupLabel(DateTime date) {
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(local.year, local.month, local.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return dayLong(local);
  }

  /// Kunci pengelompokan (tanggal kalender lokal).
  static String groupKey(DateTime date) {
    final local = date.toLocal();
    return _apiDate.format(local);
  }
}
