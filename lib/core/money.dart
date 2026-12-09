/// Money helpers.
///
/// Every amount in the app is an `int` number of **paise** (1 ₹ = 100 paise).
/// Integer arithmetic is exact, so sums, order values and P&L never show
/// floating-point drift. Doubles are never used for money; percentages are
/// computed as integer basis points (1 bp = 0.01%).
abstract final class Money {
  /// `123456789` → `₹12,34,567.89` (Indian digit grouping).
  static String format(int paise, {bool withSymbol = true}) {
    final negative = paise < 0;
    final abs = paise.abs();
    final rupees = _groupIndian(abs ~/ 100);
    final fraction = (abs % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}${withSymbol ? '₹' : ''}$rupees.$fraction';
  }

  /// Like [format] but prefixes positive values with `+`.
  static String signed(int paise, {bool withSymbol = false}) {
    final text = format(paise, withSymbol: withSymbol);
    return paise > 0 ? '+$text' : text;
  }

  /// `numerator / denominator` as rounded basis points; 0 when the
  /// denominator is 0.
  static int basisPoints(int numerator, int denominator) {
    if (denominator == 0) return 0;
    return (numerator * 10000 / denominator).round();
  }

  /// `1234` → `+12.34%`, `-5` → `-0.05%`.
  static String percent(int basisPoints) {
    final sign = basisPoints > 0 ? '+' : (basisPoints < 0 ? '-' : '');
    final abs = basisPoints.abs();
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}%';
  }

  static String _groupIndian(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${groups.join(',')},$lastThree';
  }
}
