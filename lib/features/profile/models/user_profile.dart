class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.createdAt,
    this.bio = '',
    this.avatarUrl,
    this.hasCompletedInterests = false,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      username: json['username'] as String,
      displayName: json['display_name'] as String,
      bio: (json['bio'] as String?) ?? '',
      avatarUrl: json['avatar_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      hasCompletedInterests: json['interests_completed_at'] != null,
    );
  }

  final String id;
  final String username;
  final String displayName;
  final String bio;
  final String? avatarUrl;
  final DateTime createdAt;
  final bool hasCompletedInterests;
}