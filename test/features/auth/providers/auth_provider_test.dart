import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/auth/models/app_user.dart';
import 'package:vybe/features/auth/providers/auth_provider.dart';
import 'package:vybe/features/auth/providers/pending_verification_provider.dart';
import 'package:vybe/features/auth/repositories/auth_repository.dart';
import 'package:vybe/features/auth/providers/password_recovery_provider.dart';

const _user = AppUser(
  id: 'user-1',
  email: 'maya@example.com',
  isEmailVerified: true,
);

const _unverifiedUser = AppUser(
  id: 'user-2',
  email: 'new@example.com',
  isEmailVerified: false,
);

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.user});

  AppUser? user;
  Object? failure;
  Completer<void>? gate;
  bool requiresVerification = false;
  String? lastCodeChecked;
  String? lastCodeSentTo;
  String? lastResetEmail;
  final StreamController<AppUser?> controller =
      StreamController<AppUser?>.broadcast();
    String? lastNewPassword;
  final StreamController<void> recoveryController =
      StreamController<void>.broadcast();

  @override
  AppUser? get currentUser => user;

  @override
  Stream<AppUser?> get userChanges => controller.stream;

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    await gate?.future;
    final error = failure;
    if (error != null) {
      throw error;
    }
    if (requiresVerification) {
      return _unverifiedUser;
    }
    user = _user;
    return _user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await gate?.future;
    final error = failure;
    if (error != null) {
      throw error;
    }
    user = _user;
    return _user;
  }

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    lastCodeChecked = code;
    user = _user;
    return _user;
  }

  @override
  Future<void> resendVerificationCode({required String email}) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    lastCodeSentTo = email;
  }

    @override
  Future<void> requestPasswordReset({required String email}) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    lastResetEmail = email;
  }

    @override
  Stream<void> get passwordRecoveryEvents => recoveryController.stream;

  @override
  Future<void> updatePassword({required String newPassword}) async {
    final error = failure;
    if (error != null) {
      throw error;
    }
    lastNewPassword = newPassword;
  }

  @override
  Future<void> signOut() async {
    user = null;
  }
}

ProviderContainer _containerFor(_FakeAuthRepository fake) {
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(fake)],
  );
  addTearDown(container.dispose);
  addTearDown(fake.controller.close);
  return container;
}

void main() {
  test('starts signed out when there is no saved user', () {
    final container = _containerFor(_FakeAuthRepository());

    final state = container.read(authProvider);

    expect(state.isAuthenticated, isFalse);
    expect(state.isBusy, isFalse);
    expect(state.error, isNull);
  });

  test('starts signed in when a session was restored', () {
    final container = _containerFor(_FakeAuthRepository(user: _user));

    expect(container.read(authProvider).user, same(_user));
  });

  test('signing in makes the user authenticated', () async {
    final container = _containerFor(_FakeAuthRepository());

    await container
        .read(authProvider.notifier)
        .signIn(email: 'maya@example.com', password: 'password123');

    final state = container.read(authProvider);
    expect(state.isAuthenticated, isTrue);
    expect(state.isBusy, isFalse);
    expect(state.error, isNull);
  });

  test('the state is busy while an action is running', () async {
    final fake = _FakeAuthRepository()..gate = Completer<void>();
    final container = _containerFor(fake);

    final pending = container
        .read(authProvider.notifier)
        .signIn(email: 'maya@example.com', password: 'password123');

    expect(container.read(authProvider).isBusy, isTrue);

    fake.gate!.complete();
    await pending;

    expect(container.read(authProvider).isBusy, isFalse);
  });

  test('a failed sign in keeps the user signed out and stores the error',
      () async {
    final fake = _FakeAuthRepository()
      ..failure = const AuthException(
        failure: AuthFailure.invalidCredentials,
        message: 'Incorrect email or password.',
      );
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .signIn(email: 'maya@example.com', password: 'wrong');

    final state = container.read(authProvider);
    expect(state.isAuthenticated, isFalse);
    expect(state.isBusy, isFalse);
    expect(
      state.error,
      isA<AuthException>().having(
        (e) => e.failure,
        'failure',
        AuthFailure.invalidCredentials,
      ),
    );
  });

  test('signing out makes the user unauthenticated', () async {
    final container = _containerFor(_FakeAuthRepository(user: _user));
    container.read(authProvider);

    await container.read(authProvider.notifier).signOut();

    expect(container.read(authProvider).isAuthenticated, isFalse);
  });

  test('a user change from the stream updates the state', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);
    container.read(authProvider);

    fake.controller.add(_user);
    await pumpEventQueue();

    expect(container.read(authProvider).user, same(_user));
  });

  test('a stream error is stored as an UnknownException', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);
    container.read(authProvider);

    fake.controller.addError(StateError('stream broke'));
    await pumpEventQueue();

    expect(container.read(authProvider).error, isA<UnknownException>());
  });

  test('clearError removes a stored error', () async {
    final fake = _FakeAuthRepository()
      ..failure = const AuthException(
        failure: AuthFailure.invalidCredentials,
        message: 'Incorrect email or password.',
      );
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .signIn(email: 'maya@example.com', password: 'wrong');
    expect(container.read(authProvider).error, isNotNull);

    container.read(authProvider.notifier).clearError();

    final state = container.read(authProvider);
    expect(state.error, isNull);
    expect(state.isBusy, isFalse);
  });

  test('clearError does nothing when there is no error', () {
    final container = _containerFor(_FakeAuthRepository());
    final before = container.read(authProvider);

    container.read(authProvider.notifier).clearError();

    expect(container.read(authProvider), same(before));
  });

  test('a sign-out event from the stream clears the user', () async {
    final fake = _FakeAuthRepository(user: _user);
    final container = _containerFor(fake);
    container.read(authProvider);
    expect(container.read(authProvider).user, same(_user));

    fake.controller.add(null);
    await pumpEventQueue();

    expect(container.read(authProvider).isAuthenticated, isFalse);
  });

  test('a sign up that needs verification records the waiting email',
      () async {
    final fake = _FakeAuthRepository()..requiresVerification = true;
    final container = _containerFor(fake);

    await container.read(authProvider.notifier).signUp(
          email: 'new@example.com',
          password: 'password123',
          fullName: 'New User',
          username: 'new_user',
        );

    expect(container.read(pendingVerificationProvider), 'new@example.com');
    expect(container.read(authProvider).isAuthenticated, isFalse);
    expect(container.read(authProvider).error, isNull);
  });

  test('a sign up that needs no verification records no waiting email',
      () async {
    final container = _containerFor(_FakeAuthRepository());

    await container.read(authProvider.notifier).signUp(
          email: 'new@example.com',
          password: 'password123',
          fullName: 'New User',
          username: 'new_user',
        );

    expect(container.read(pendingVerificationProvider), isNull);
    expect(container.read(authProvider).isAuthenticated, isTrue);
  });

  test('signing in to an unverified account records the waiting email',
      () async {
    final fake = _FakeAuthRepository()
      ..failure = const AuthException(
        failure: AuthFailure.emailNotConfirmed,
        message: 'Please verify your email before signing in.',
      );
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .signIn(email: 'new@example.com', password: 'password123');

    expect(container.read(pendingVerificationProvider), 'new@example.com');
  });

  test('a correct code signs the user in and clears the waiting email',
      () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);
    container.read(pendingVerificationProvider.notifier).begin('new@example.com');

    await container.read(authProvider.notifier).verifyEmail('123456');

    expect(fake.lastCodeChecked, '123456');
    expect(container.read(authProvider).isAuthenticated, isTrue);
    expect(container.read(pendingVerificationProvider), isNull);
  });

  test('a wrong code keeps the waiting email and stores the error', () async {
    final fake = _FakeAuthRepository()
      ..failure = const AuthException(
        failure: AuthFailure.invalidCode,
        message: 'That code is wrong or has expired. Request a new one.',
      );
    final container = _containerFor(fake);
    container.read(pendingVerificationProvider.notifier).begin('new@example.com');

    await container.read(authProvider.notifier).verifyEmail('000000');

    expect(container.read(pendingVerificationProvider), 'new@example.com');
    expect(
      container.read(authProvider).error,
      isA<AuthException>().having(
        (e) => e.failure,
        'failure',
        AuthFailure.invalidCode,
      ),
    );
  });

  test('verifying with no waiting email does nothing', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);

    await container.read(authProvider.notifier).verifyEmail('123456');

    expect(fake.lastCodeChecked, isNull);
  });

  test('resending sends a new code to the waiting email', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);
    container.read(pendingVerificationProvider.notifier).begin('new@example.com');

    await container.read(authProvider.notifier).resendVerificationCode();

    expect(fake.lastCodeSentTo, 'new@example.com');
  });

  test('resending with no waiting email does nothing', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);

    await container.read(authProvider.notifier).resendVerificationCode();

    expect(fake.lastCodeSentTo, isNull);
  });

    test('requesting a reset sends it to the given email', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .requestPasswordReset('maya@example.com');

    expect(fake.lastResetEmail, 'maya@example.com');
    expect(container.read(authProvider).error, isNull);
  });

  test('a failed reset request stores the error', () async {
    final fake = _FakeAuthRepository()
      ..failure = const AuthException(
        failure: AuthFailure.tooManyRequests,
        message: 'Too many attempts. Please wait a moment and try again.',
      );
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .requestPasswordReset('maya@example.com');

    expect(
      container.read(authProvider).error,
      isA<AuthException>().having(
        (e) => e.failure,
        'failure',
        AuthFailure.tooManyRequests,
      ),
    );
  });


    test('a password recovery event raises the recovery flag', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);
    expect(container.read(passwordRecoveryProvider), isFalse);

    fake.recoveryController.add(null);
    await pumpEventQueue();

    expect(container.read(passwordRecoveryProvider), isTrue);
  });

  test('finishing a reset lowers the recovery flag', () async {
    final fake = _FakeAuthRepository();
    final container = _containerFor(fake);
    container.read(passwordRecoveryProvider);
    fake.recoveryController.add(null);
    await pumpEventQueue();

    container.read(passwordRecoveryProvider.notifier).finish();

    expect(container.read(passwordRecoveryProvider), isFalse);
  });

  test('completing a reset saves the password and signs out', () async {
    final fake = _FakeAuthRepository(user: _user);
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .completePasswordReset('newpassword1');

    expect(fake.lastNewPassword, 'newpassword1');
    expect(container.read(authProvider).isAuthenticated, isFalse);
    expect(container.read(authProvider).error, isNull);
  });

  test('a failed reset keeps the user and stores the error', () async {
    final fake = _FakeAuthRepository(user: _user)
      ..failure = const AuthException(
        failure: AuthFailure.linkExpired,
        message: 'This link has expired. Request a new one.',
      );
    final container = _containerFor(fake);

    await container
        .read(authProvider.notifier)
        .completePasswordReset('newpassword1');

    expect(container.read(authProvider).isAuthenticated, isTrue);
    expect(
      container.read(authProvider).error,
      isA<AuthException>().having(
        (e) => e.failure,
        'failure',
        AuthFailure.linkExpired,
      ),
    );
  });

  
}