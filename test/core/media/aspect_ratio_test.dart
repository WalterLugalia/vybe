import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/media/aspect_ratio.dart';

void main() {
  test('a valid shape becomes width divided by height', () {
    expect(parseAspectRatio('9:16'), 0.5625);
    expect(parseAspectRatio('16:9'), closeTo(1.7778, 0.0001));
    expect(parseAspectRatio('1:1'), 1.0);
  });

  test('a missing or malformed shape gives no number', () {
    for (final text in [null, '', '916', '0:16', '9:0', 'a:b', '9:16:1']) {
      expect(parseAspectRatio(text), isNull);
    }
  });
}