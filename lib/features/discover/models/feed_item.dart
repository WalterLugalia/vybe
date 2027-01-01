import '../../../core/media/aspect_ratio.dart';

class FeedCursor {
  const FeedCursor({required this.publishedAt, required this.id});

  final DateTime publishedAt;
  final String id;
}

class FeedItem {
  const FeedItem({
    required this.id,
    required this.userId,
    required this.caption,
    required this.playbackId,
    required this.publishedAt,
    required this.username,
    required this.displayName,
    this.durationSeconds,
    this.aspectRatio,
    this.avatarUrl,
    this.likeCount = 0,
    this.likedByMe = false,
    this.savedByMe = false,
  });

  factory FeedItem.fromJson(Map<String, dynamic> json) {
    return FeedItem(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      caption: (json['caption'] as String?) ?? '',
      playbackId: json['mux_playback_id'] as String,
      durationSeconds: (json['duration_seconds'] as num?)?.toDouble(),
      aspectRatio: json['aspect_ratio'] as String?,
      publishedAt: DateTime.parse(json['published_at'] as String),
      username: json['username'] as String,
      displayName: json['display_name'] as String,
      avatarUrl: json['avatar_url'] as String?,
      likeCount: (json['like_count'] as num?)?.toInt() ?? 0,
      likedByMe: (json['liked_by_me'] as bool?) ?? false,
      savedByMe: (json['saved_by_me'] as bool?) ?? false,
    );
  }

  final String id;
  final String userId;
  final String caption;
  final String playbackId;
  final double? durationSeconds;
  final String? aspectRatio;
  final DateTime publishedAt;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final int likeCount;
  final bool likedByMe;
  final bool savedByMe;

  double? get aspectRatioValue => parseAspectRatio(aspectRatio);

  FeedCursor get cursor => FeedCursor(publishedAt: publishedAt, id: id);
}