import 'dart:typed_data';

import '../models/user_profile.dart';
import '../services/profile_service.dart';

class ProfileRepository {
  ProfileRepository(this._service);

  final ProfileService _service;

  Future<UserProfile?> fetchProfile(String userId) {
    return _service.fetchProfile(userId);
  }

  Future<bool> isUsernameAvailable(String username) {
    return _service.isUsernameAvailable(username);
  }

  Future<UserProfile> createProfile({
    required String userId,
    required String username,
    required String displayName,
    String bio = '',
    String? avatarUrl,
  }) {
    return _service.createProfile(
      userId: userId,
      username: username,
      displayName: displayName,
      bio: bio,
      avatarUrl: avatarUrl,
    );
  }

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String contentType,
  }) {
    return _service.uploadAvatar(
      userId: userId,
      bytes: bytes,
      contentType: contentType,
    );
  }
}