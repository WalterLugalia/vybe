import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/auth/models/app_user.dart';
import 'package:vybe/features/auth/providers/auth_provider.dart';
import 'package:vybe/features/auth/providers/auth_state.dart';
import 'package:vybe/features/profile/models/user_profile.dart';
import 'package:vybe/features/profile/providers/profile_provider.dart';
import 'package:vybe/features/profile/repositories/profile_repository.dart';

const _authUser = AppUser(
  id: 'user-1',
  email: 'maya@example.com',
  isEmailVerified: true,
);

final _existingProfile = UserProfile(
  id: 'user-1',
  username: 'maya_n',
  displayName: 'Maya N.',
  createdAt: DateTime.utc(2026, 12, 7),
);

class _ControlledAuthNotifier extends AuthNotifier {
  _ControlledAuthNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AuthState build() => AuthState(user: _initialUser);

  void setUser(AppUser? user) => state = AuthState(user: user);
}

class _FakeProfileRepository implements ProfileRepository {
  UserProfile? existing;
  Object? failure;
  bool usernameFree = true;
  int fetchCalls = 0;
  String? uploadedFor;
  String? createdUsername;
  String? createdAvatarUrl;

  @override
  Future<UserProfile?> fetchProfile(String userId) async {
    fetchCalls++;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return existing;
  }

  @override
  Future<bool> isUsernameAvailable(String username) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    return usernameFree;
  }

  @override
  Future<UserProfile> createProfile({
    required String userId,
    required String username,
    required String displayName,
    String bio = '',
    String? avatarUrl,
  }) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    createdUsername = username;
    createdAvatarUrl = avatarUrl;
    return UserProfile(
      id: userId,
      username: username,
      displayName: displayName,
      bio: bio,
      avatarUrl: avatarUrl,
      createdAt: DateTime.utc(2026, 12, 7),
    );
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    uploadedFor = userId;
    return 'https://example.com/avatar.jpg';
  }
}

ProviderContainer _containerFor(
  _FakeProfileRepository fake, {
  AppUser? user = _authUser,
}) {
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => _ControlledAuthNotifier(user)),
      profileRepositoryProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('nothing is loaded when nobody is signed in', () async {
    final fake = _FakeProfileRepository();
    final container = _containerFor(fake, user: null);

    container.read(profileProvider);
    await pumpEventQueue();

    expect(fake.fetchCalls, 0);
    expect(container.read(profileProvider).isLoaded, isFalse);
  });

  test('a signed-in user without a profile needs setup', () async {
    final container = _containerFor(_FakeProfileRepository());

    container.read(profileProvider);
    await pumpEventQueue();

    final state = container.read(profileProvider);
    expect(state.isLoaded, isTrue);
    expect(state.needsSetup, isTrue);
    expect(state.isReady, isFalse);
    expect(state.error, isNull);
  });

  test('a signed-in user with a profile is ready', () async {
    final fake = _FakeProfileRepository()..existing = _existingProfile;
    final container = _containerFor(fake);

    container.read(profileProvider);
    await pumpEventQueue();

    final state = container.read(profileProvider);
    expect(state.isReady, isTrue);
    expect(state.needsSetup, isFalse);
    expect(state.profile, same(_existingProfile));
  });

  test('a failed load stores the error and does not claim setup is needed',
      () async {
    final fake = _FakeProfileRepository()..failure = const ApiException();
    final container = _containerFor(fake);

    container.read(profileProvider);
    await pumpEventQueue();

    final state = container.read(profileProvider);
    expect(state.error, isA<ApiException>());
    expect(state.isLoaded, isFalse);
    expect(state.needsSetup, isFalse);
  });

  test('creating a profile makes the user ready', () async {
    final fake = _FakeProfileRepository();
    final container = _containerFor(fake);
    container.read(profileProvider);
    await pumpEventQueue();

    await container.read(profileProvider.notifier).createProfile(
          username: 'maya_n',
          displayName: 'Maya N.',
        );

    final state = container.read(profileProvider);
    expect(state.isReady, isTrue);
    expect(state.needsSetup, isFalse);
    expect(state.isBusy, isFalse);
    expect(fake.uploadedFor, isNull);
  });

  test('a chosen photo is uploaded first and its link is saved', () async {
    final fake = _FakeProfileRepository();
    final container = _containerFor(fake);
    container.read(profileProvider);
    await pumpEventQueue();

    await container.read(profileProvider.notifier).createProfile(
          username: 'maya_n',
          displayName: 'Maya N.',
          photoBytes: Uint8List.fromList([1, 2, 3]),
          photoContentType: 'image/png',
        );

    expect(fake.uploadedFor, 'user-1');
    expect(fake.createdAvatarUrl, 'https://example.com/avatar.jpg');
    expect(container.read(profileProvider).profile?.avatarUrl,
        'https://example.com/avatar.jpg');
  });

  test('a taken username stores the error and keeps setup needed', () async {
    final fake = _FakeProfileRepository();
    final container = _containerFor(fake);
    container.read(profileProvider);
    await pumpEventQueue();
    fake.failure = const ProfileException(
      failure: ProfileFailure.usernameTaken,
      message: 'That username is already taken.',
    );

    await container.read(profileProvider.notifier).createProfile(
          username: 'maya_n',
          displayName: 'Maya N.',
        );

    final state = container.read(profileProvider);
    expect(state.needsSetup, isTrue);
    expect(state.isBusy, isFalse);
    expect(
      state.error,
      isA<ProfileException>().having(
        (e) => e.failure,
        'failure',
        ProfileFailure.usernameTaken,
      ),
    );
  });

  test('creating a profile with nobody signed in does nothing', () async {
    final fake = _FakeProfileRepository();
    final container = _containerFor(fake, user: null);

    await container.read(profileProvider.notifier).createProfile(
          username: 'maya_n',
          displayName: 'Maya N.',
        );

    expect(fake.createdUsername, isNull);
  });

  test('username availability follows the repository answer', () async {
    final fake = _FakeProfileRepository();
    final container = _containerFor(fake);
    final notifier = container.read(profileProvider.notifier);

    expect(await notifier.isUsernameAvailable('maya_n'), isTrue);

    fake.usernameFree = false;
    expect(await notifier.isUsernameAvailable('maya_n'), isFalse);
  });

  test('a failed availability check counts as available', () async {
    final fake = _FakeProfileRepository()..failure = const NetworkException();
    final container = _containerFor(fake);

    expect(
      await container
          .read(profileProvider.notifier)
          .isUsernameAvailable('maya_n'),
      isTrue,
    );
  });

  test('signing out resets the profile state', () async {
    final fake = _FakeProfileRepository()..existing = _existingProfile;
    final container = _containerFor(fake);
    container.read(profileProvider);
    await pumpEventQueue();
    expect(container.read(profileProvider).isReady, isTrue);

    (container.read(authProvider.notifier) as _ControlledAuthNotifier)
        .setUser(null);
    await pumpEventQueue();

    final state = container.read(profileProvider);
    expect(state.profile, isNull);
    expect(state.isLoaded, isFalse);
  });

  test('clearError removes a stored error', () async {
    final fake = _FakeProfileRepository()..failure = const ApiException();
    final container = _containerFor(fake);
    container.read(profileProvider);
    await pumpEventQueue();
    expect(container.read(profileProvider).error, isNotNull);

    container.read(profileProvider.notifier).clearError();

    expect(container.read(profileProvider).error, isNull);
  });
}