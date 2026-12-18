import 'package:vybe/core/errors/app_exception.dart';

enum UploadPhase {
  initial,
  creatingSession,
  uploading,
  completed,
  failed,
  cancelled,
}

class UploadState {
  const UploadState({
    this.phase =UploadPhase.initial,
    this.progress = 0,
    this.filePath,
    this.videoId,
    this.error,

  });
  final UploadPhase phase;
  final double progress;
  final String? filePath;
  final String? videoId;
  final AppException? error;
  bool get isActive =>
  phase == UploadPhase.creatingSession || phase == UploadPhase.uploading;
}