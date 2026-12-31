import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/utils/count_format.dart';

void main() {
  test('small numbers are shown as they are', () {
    expect(formatCount(0), '0');
    expect(formatCount(1), '1');
    expect(formatCount(999), '999');
  });

  test('thousands use a K with at most one decimal', () {
    expect(formatCount(1000), '1K');
    expect(formatCount(1500), '1.5K');
    expect(formatCount(10000), '10K');
    expect(formatCount(12345), '12.3K');
  });

  test('a number is cut down, never rounded up', () {
    expect(formatCount(1999), '1.9K');
    expect(formatCount(999999), '999.9K');
  });

  test('millions use an M', () {
    expect(formatCount(1000000), '1M');
    expect(formatCount(2500000), '2.5M');
  });

  test('a negative number is shown as zero', () {
    expect(formatCount(-5), '0');
  });
}