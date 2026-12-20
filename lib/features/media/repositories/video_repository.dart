import '../models/video.dart';
import '../services/video_service.dart';

class VideoRepository {
  VideoRepository(this._service);

  final VideoService _service;

  Future<Video?> fetchLatestPlayable(String userId) {
    return _service.fetchLatestPlayable(userId);
  }
}