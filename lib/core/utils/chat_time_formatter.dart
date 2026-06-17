class ChatTimeFormatter {
  const ChatTimeFormatter._();

  static String compact(DateTime value) {
    final now = DateTime.now();
    final localValue = value.toLocal();

    if (_isSameDay(now, localValue)) {
      return _time(localValue);
    }

    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameDay(yesterday, localValue)) {
      return 'Hom qua';
    }

    return '${_twoDigits(localValue.day)}/${_twoDigits(localValue.month)}';
  }

  static String detail(DateTime value) {
    final localValue = value.toLocal();
    return '${_twoDigits(localValue.hour)}:${_twoDigits(localValue.minute)} '
        '${_twoDigits(localValue.day)}/${_twoDigits(localValue.month)}/'
        '${localValue.year}';
  }

  static String _time(DateTime value) {
    return '${_twoDigits(value.hour)}:${_twoDigits(value.minute)}';
  }

  static String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  static bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }
}
