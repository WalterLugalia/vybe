import '../models/video.dart';
import '../services/video_service.dart';

class VideoRepository {
  VideoRepository(this._service);

  final VideoService _service;

  Future<List<Video>> fetchLatestPlayableVideos(
    String userId, {
    int limit = 2,
  }) {
    return _service.fetchLatestPlayableVideos(userId, limit: limit);
  }
}