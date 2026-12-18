import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../repositories/media_repository.dart';
import '../services/media_service.dart';
import '../services/upload_cancellation.dart';
import 'upload_state.dart';

final mediaServiceProvider = Provider<MediaService>((ref) => MediaService());

final mediaRepositoryProvider = Provider<MediaRepository>((ref) {
  return MediaRepository(ref.watch(mediaServiceProvider));
});

final mediaUploadProvider = NotifierProvider<MediaUploadNotifier, UploadState>(
  MediaUploadNotifier.new,
);

class MediaUploadNotifier extends Notifier<UploadState> {
  UploadCancellation? _cancellation;

  MediaRepository get _repository => ref.read(mediaRepositoryProvider);

  @override
  UploadState build() => const UploadState();

  Future<void> start(String filePath) async {
    if (state.isActive) {
      return;
    }

    final cancellation = UploadCancellation();
    _cancellation = cancellation;
    state = UploadState(phase: UploadPhase.creatingSession, filePath: filePath);

    try {
      await _repository.validateVideo(filePath);
      if (cancellation.isCancelled) {
        return;
      }

      final session = await _repository.createUploadSession();
      if (cancellation.isCancelled) {
        return;
      }

      state = UploadState(
        phase: UploadPhase.uploading,
        filePath: filePath,
        videoId: session.videoId,
      );

      await _repository.uploadVideo(
        session: session,
        filePath: filePath,
        cancellation: cancellation,
        onProgress: (progress) {
          if (cancellation.isCancelled ||
              state.phase != UploadPhase.uploading) {
            return;
          }
          if (progress < 1 && progress - state.progress < 0.01) {
            return;
          }
          state = UploadState(
            phase: UploadPhase.uploading,
            progress: progress,
            filePath: filePath,
            videoId: session.videoId,
          );
        },
      );
      if (cancellation.isCancelled) {
        return;
      }

      state = UploadState(
        phase: UploadPhase.completed,
        progress: 1,
        filePath: filePath,
        videoId: session.videoId,
      );
    } on AppException catch (error) {
      if (cancellation.isCancelled) {
        return;
      }
      state = UploadState(
        phase: UploadPhase.failed,
        filePath: filePath,
        videoId: state.videoId,
        error: error,
      );
    }
  }

  void cancel() {
    if (!state.isActive) {
      return;
    }
    _cancellation?.cancel();
    state = UploadState(
      phase: UploadPhase.cancelled,
      filePath: state.filePath,
      videoId: state.videoId,
    );
  }

  void reset() {
    if (state.isActive) {
      return;
    }
    state = const UploadState();
  }
}