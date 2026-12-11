import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../models/avatar_rules.dart';
import '../models/user_profile.dart';
import 'profile_error_mapper.dart';

class ProfileService {
  static const String _avatarBucket = 'avatars';

  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  Future<UserProfile?> fetchProfile(String userId) {
    return _run(() async {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return row == null ? null : UserProfile.fromJson(row);
    });
  }

  Future<bool> isUsernameAvailable(String username) {
    return _run(() async {
      final result = await _client.rpc(
        'is_username_available',
        params: {'candidate': username},
      );
      return result == true;
    });
  }

  Future<UserProfile> createProfile({
    required String userId,
    required String username,
    required String displayName,
    String bio = '',
    String? avatarUrl,
  }) {
    return _run(() async {
      final row = await _client
          .from('profiles')
          .insert({
            'id': userId,
            'username': username,
            'display_name': displayName,
            'bio': bio,
            'avatar_url': avatarUrl,
          })
          .select()
          .single();
      return UserProfile.fromJson(row);
    });
  }

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String contentType,
  }) {
    return _run(() async {
      final problem = AvatarRules.check(
        contentType: contentType,
        sizeInBytes: bytes.length,
      );
      if (problem != null) {
        throw profileException(problem);
      }

      final extension = AvatarRules.extensionFor(contentType);
      final path =
          '$userId/${DateTime.now().millisecondsSinceEpoch}.$extension';
      final bucket = _client.storage.from(_avatarBucket);

      await bucket.uploadBinary(
        path,
        bytes,
        fileOptions: supabase.FileOptions(contentType: contentType),
      );
      return bucket.getPublicUrl(path);
    });
  }

  Future<R> _run<R>(Future<R> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw mapProfileError(error);
    }
  }
}