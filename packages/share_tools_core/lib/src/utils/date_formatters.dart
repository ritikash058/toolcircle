import 'package:intl/intl.dart';

class DateFormatters {
  DateFormatters._();

  static final DateFormat _shortDate = DateFormat('MMM d, yyyy');
  static final DateFormat _monthDay = DateFormat('MMM d');

  static String shortDate(DateTime date) => _shortDate.format(date.toLocal());

  static String monthDay(DateTime date) => _monthDay.format(date.toLocal());

  static String relativeDue(DateTime dueDate) {
    final now = DateTime.now();
    final localDue = dueDate.toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(localDue.year, localDue.month, localDue.day);
    final diff = dueDay.difference(today).inDays;

    if (diff < 0) {
      final overdue = diff.abs();
      return overdue == 1 ? 'Overdue by 1 day' : 'Overdue by $overdue days';
    }
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    return 'Due in $diff days';
  }
}
