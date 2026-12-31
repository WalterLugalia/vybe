abstract final class PlaybackUrls {
  static final RegExp _validId = RegExp(r'^[A-Za-z0-9]+$');

  static bool isValidPlaybackId(String playbackId) {
    return _validId.hasMatch(playbackId);
  }

  static Uri stream(String playbackId) {
    _require(playbackId);
    return Uri.parse('https://stream.mux.com/$playbackId.m3u8');
  }

  static Uri thumbnail(String playbackId) {
    _require(playbackId);
    return Uri.parse('https://image.mux.com/$playbackId/thumbnail.jpg');
  }

  static void _require(String playbackId) {
    if (!isValidPlaybackId(playbackId)) {
      throw ArgumentError.value(playbackId, 'playbackId', 'Not a playback id');
    }
  }
}