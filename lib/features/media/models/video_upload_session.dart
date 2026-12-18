class VideoUploadSession {
  const VideoUploadSession({
    required this.videoId,
    required this.uploadSessionId,
    required this.uploadUrl,
    required this.expiresAt,
  });

  factory VideoUploadSession.fromJson(Map<String, dynamic> json) {
    return VideoUploadSession(
      videoId: json['videoId'] as String,
      uploadSessionId: json['uploadSessionId'] as String,
      uploadUrl: json['uploadUrl'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  final String videoId;
  final String uploadSessionId;
  final String uploadUrl;
  final DateTime expiresAt;
}