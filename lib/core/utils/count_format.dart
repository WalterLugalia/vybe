String formatCount(int count) {
  if (count <= 0) {
    return '0';
  }
  if (count < 1000) {
    return '$count';
  }
  if (count < 1000000) {
    return _short(count / 1000, 'K');
  }
  return _short(count / 1000000, 'M');
}

String _short(double value, String suffix) {
  final truncated = (value * 10).floor() / 10;
  final isWhole = truncated == truncated.roundToDouble();
  final text = isWhole ? truncated.toStringAsFixed(0) : truncated.toStringAsFixed(1);
  return '$text$suffix';
}