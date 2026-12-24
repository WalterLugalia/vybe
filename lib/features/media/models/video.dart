import '../../../core/media/aspect_ratio.dart';

enum VideoStatus {
  draft,
  uploading,
  uploaded,
  processing,
  ready,
  failed,
  published,
  deleted,
  unknown;

  static VideoStatus parse(String? value) {
    return VideoStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => VideoStatus.unknown,
    );
  }
}

class Video {
  const Video({
    required this.id,
    required this.userId,
    required this.status,
    required this.createdAt,
    this.muxPlaybackId,
    this.durationSeconds,
    this.aspectRatio,
    this.errorMessage,
  });

  factory Video.fromJson(Map<String, dynamic> json) {
    return Video(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      status: VideoStatus.parse(json['status'] as String?),
      muxPlaybackId: json['mux_playback_id'] as String?,
      durationSeconds: (json['duration_seconds'] as num?)?.toDouble(),
      aspectRatio: json['aspect_ratio'] as String?,
      errorMessage: json['error_message'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String userId;
  final VideoStatus status;
  final String? muxPlaybackId;
  final double? durationSeconds;
  final String? aspectRatio;
  final String? errorMessage;
  final DateTime createdAt;

  bool get isPlayable =>
      (status == VideoStatus.ready || status == VideoStatus.published) &&
      muxPlaybackId != null;

  // double? get aspectRatioValue {
  //   final ratio = aspectRatio;
  //   if (ratio == null) {
  //     return null;
  //   }
  //   final parts = ratio.split(':');
  //   if (parts.length != 2) {
  //     return null;
  //   }
  //   final width = double.tryParse(parts[0]);
  //   final height = double.tryParse(parts[1]);
  //   if (width == null || height == null || width <= 0 || height <= 0) {
  //     return null;
  //   }
  //   return width / height;
  // }

    double? get aspectRatioValue => parseAspectRatio(aspectRatio);
}