import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/media/playback_urls.dart';

void main() {
  test('a valid playback id builds the streaming address', () {
    expect(
      PlaybackUrls.stream('abc123XYZ').toString(),
      'https://stream.mux.com/abc123XYZ.m3u8',
    );
  });

  test('a valid playback id builds the thumbnail address', () {
    expect(
      PlaybackUrls.thumbnail('abc123XYZ').toString(),
      'https://image.mux.com/abc123XYZ/thumbnail.jpg',
    );
  });

  test('an id with unsafe characters is refused', () {
    for (final id in ['', 'a/b', '../x', 'a b', 'abc?x=1', 'abc.m3u8']) {
      expect(PlaybackUrls.isValidPlaybackId(id), isFalse);
      expect(() => PlaybackUrls.stream(id), throwsArgumentError);
      expect(() => PlaybackUrls.thumbnail(id), throwsArgumentError);
    }
  });

  test('letters and digits are accepted', () {
    expect(PlaybackUrls.isValidPlaybackId('Abc123'), isTrue);
  });
}