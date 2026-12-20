import 'package:video_player/video_player.dart';

import '../../../core/media/playback_urls.dart';
import '../services/media_error_mapper.dart';
import '../../../core/errors/app_exception.dart';

class VideoPlaybackService {
  Future<VideoPlayerController> open(String playbackId) async {
    final Uri url;
    try {
      url = PlaybackUrls.stream(playbackId);
    } on ArgumentError catch (error) {
      throw mediaException(MediaFailure.playbackFailed, cause: error);
    }

    final controller = VideoPlayerController.networkUrl(
      url,
      formatHint: VideoFormat.hls,
    );

    try {
      await controller.initialize();
    } catch (error) {
      await controller.dispose();
      throw mediaException(MediaFailure.playbackFailed, cause: error);
    }
    return controller;
  }
}