import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../repositories/profile_repository.dart';
import '../services/profile_service.dart';
import 'profile_state.dart';

final profileServiceProvider = Provider<ProfileService>(
  (ref) => ProfileService(),
);

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(profileServiceProvider));
});

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);

class ProfileNotifier extends Notifier<ProfileState> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);

  @override
  ProfileState build() {
    final userId = ref.watch(authProvider.select((state) => state.user?.id));
    if (userId != null) {
      Future.microtask(load);
    }
    return const ProfileState();
  }

    Future<void> load() async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) {
      return;
    }

    final before = state;
    state = ProfileState(
      profile: before.profile,
      isLoaded: before.isLoaded,
      isBusy: true,
    );
    try {
      final profile = await _repository.fetchProfile(userId);
      if (ref.read(authProvider).user?.id != userId) {
        return;
      }
      state = ProfileState(profile: profile, isLoaded: true);
    } on AppException catch (error) {
      state = ProfileState(
        profile: before.profile,
        isLoaded: before.isLoaded,
        error: error,
      );
    }
  }

  Future<void> createProfile({
    required String username,
    required String displayName,
    String bio = '',
    Uint8List? photoBytes,
    String? photoContentType,
  }) async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) {
      return;
    }

    final current = state;
    state = ProfileState(
      profile: current.profile,
      isLoaded: current.isLoaded,
      isBusy: true,
    );
    try {
      String? avatarUrl;
      if (photoBytes != null && photoContentType != null) {
        avatarUrl = await _repository.uploadAvatar(
          userId: userId,
          bytes: photoBytes,
          contentType: photoContentType,
        );
      }

      final profile = await _repository.createProfile(
        userId: userId,
        username: username,
        displayName: displayName,
        bio: bio,
        avatarUrl: avatarUrl,
      );
      state = ProfileState(profile: profile, isLoaded: true);
    } on AppException catch (error) {
      state = ProfileState(
        profile: current.profile,
        isLoaded: current.isLoaded,
        error: error,
      );
    }
  }

  Future<bool> isUsernameAvailable(String username) async {
    try {
      return await _repository.isUsernameAvailable(username);
    } on AppException {
      return true;
    }
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = ProfileState(
      profile: state.profile,
      isLoaded: state.isLoaded,
      isBusy: state.isBusy,
    );
  }
}