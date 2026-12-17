/// Consistent lightweight date & time formatters for Teacher dashboard & session views.
abstract final class SessionFormatters {
  const SessionFormatters._();

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _monthsFull = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// e.g. `Wednesday, 14 October 2026`
  static String fullDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _monthsFull[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  /// e.g. `12 Oct`
  static String shortDayMonth(DateTime date) {
    final month = _monthsShort[date.month - 1];
    return '${date.day} $month';
  }

  /// e.g. `14 Oct 2026`
  static String shortDate(DateTime date) {
    final month = _monthsShort[date.month - 1];
    return '${date.day} $month ${date.year}';
  }

  /// e.g. `10:02 AM`
  static String time12h(DateTime date) {
    final hour24 = date.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  /// e.g. `10:00:28 AM`
  static String timeWithSeconds12h(DateTime date) {
    final hour24 = date.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour12:$minute:$second $period';
  }

  /// e.g. `10:00–10:02 AM • 14 Oct 2026`
  static String sessionWindowSummary(DateTime start, DateTime end) {
    final startHour = start.hour % 12 == 0 ? 12 : start.hour % 12;
    final startMin = start.minute.toString().padLeft(2, '0');
    final endText = time12h(end);
    return '$startHour:$startMin–$endText • ${shortDate(start)}';
  }
}
