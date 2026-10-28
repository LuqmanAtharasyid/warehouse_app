import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _numberFormatter = NumberFormat('#,###', 'id_ID');
  static final DateFormat _dateTimeFormatter = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
  static final DateFormat _dateOnlyFormatter = DateFormat('dd MMM yyyy', 'id_ID');
  static final DateFormat _timeOnlyFormatter = DateFormat('HH:mm', 'id_ID');

  static String number(num value) {
    try {
      return _numberFormatter.format(value).replaceAll(',', '.');
    } catch (_) {
      return value.toString();
    }
  }

  static String dateTime(DateTime? date) {
    if (date == null) return '-';
    try {
      return _dateTimeFormatter.format(date.toLocal());
    } catch (_) {
      return date.toString().split('.')[0];
    }
  }

  static String dateOnly(DateTime? date) {
    if (date == null) return '-';
    try {
      return _dateOnlyFormatter.format(date.toLocal());
    } catch (_) {
      return date.toString().split(' ')[0];
    }
  }

  static String timeOnly(DateTime? date) {
    if (date == null) return '-';
    try {
      return _timeOnlyFormatter.format(date.toLocal());
    } catch (_) {
      return '';
    }
  }
}
