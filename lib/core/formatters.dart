const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// `09 Dec 2026, 14:03:27`
String formatTimestamp(DateTime time) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(time.day)} ${_months[time.month - 1]} ${time.year}, '
      '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}
