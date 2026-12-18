import '../models/video_upload_session.dart';
import '../services/media_service.dart';
import '../services/upload_cancellation.dart';

class MediaRepository {
  MediaRepository(this._service);

  final MediaService _service;

  Future<void> validateVideo(String path) => _service.validateVideo(path);

  Future<VideoUploadSession> createUploadSession() {
    return _service.createUploadSession();
  }

  Future<void> uploadVideo({
    required VideoUploadSession session,
    required String filePath,
    required void Function(double progress) onProgress,
    required UploadCancellation cancellation,
  }) {
    return _service.uploadVideo(
      session: session,
      filePath: filePath,
      onProgress: onProgress,
      cancellation: cancellation,
    );
  }
}