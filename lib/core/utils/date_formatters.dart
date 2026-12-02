import 'package:intl/intl.dart';

/// Türkçe tarih/saat biçimlendirme yardımcıları.
abstract final class AppDateFormatters {
  static final DateFormat _date = DateFormat('d MMMM yyyy', 'tr_TR');
  static final DateFormat _shortDate = DateFormat('d MMM yyyy', 'tr_TR');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, HH:mm', 'tr_TR');
  static final DateFormat _time = DateFormat('HH:mm', 'tr_TR');
  static final DateFormat _longDateTime = DateFormat(
    'd MMMM yyyy EEEE, HH:mm',
    'tr_TR',
  );
  static final DateFormat _fullDate = DateFormat('d MMMM yyyy, EEEE', 'tr_TR');

  static String date(DateTime value) => _date.format(value.toLocal());

  static String shortDate(DateTime value) => _shortDate.format(value.toLocal());

  static String dateTime(DateTime value) => _dateTime.format(value.toLocal());

  static String time(DateTime value) => _time.format(value.toLocal());

  static String longDateTime(DateTime value) =>
      _longDateTime.format(value.toLocal());

  static String fullDate(DateTime value) => _fullDate.format(value.toLocal());

  static String greeting(DateTime now) {
    final int hour = now.hour;
    if (hour < 6) return 'İyi geceler';
    if (hour < 12) return 'Günaydın';
    if (hour < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  /// Veritabanındaki ISO-8601 metnini güvenli biçimde ayrıştırır.
  static DateTime? tryParse(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is! String || value.trim().isEmpty) return null;
    return DateTime.tryParse(value);
  }

  /// SQLite için UTC ISO-8601 metni üretir.
  static String toDatabase(DateTime value) => value.toUtc().toIso8601String();

  static String nowForDatabase() => toDatabase(DateTime.now());
}
