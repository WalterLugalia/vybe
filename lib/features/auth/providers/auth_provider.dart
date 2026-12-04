import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../repositories/auth_repository.dart';
import '../services/auth_service.dart';
import 'auth_state.dart';
import 'pending_verification_provider.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(authServiceProvider));
});

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    final repository = ref.watch(authRepositoryProvider);

    final subscription = repository.userChanges.listen(
      (user) {
        state = AuthState(user: user, isBusy: state.isBusy);
      },
      onError: (Object error) {
        state = AuthState(
          user: state.user,
          error: UnknownException(cause: error),
        );
      },
    );
    ref.onDispose(subscription.cancel);

    return AuthState(user: repository.currentUser);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) {
    return _run(() async {
      final user = await _repository.signUp(
        email: email,
        password: password,
        fullName: fullName,
        username: username,
      );
      if (!user.isEmailVerified) {
        ref.read(pendingVerificationProvider.notifier).begin(email);
      }
    });
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _run(() => _repository.signIn(email: email, password: password));

    final error = state.error;
    if (error is AuthException &&
        error.failure == AuthFailure.emailNotConfirmed) {
      ref.read(pendingVerificationProvider.notifier).begin(email);
    }
  }

  Future<void> verifyEmail(String code) async {
    final email = ref.read(pendingVerificationProvider);
    if (email == null) {
      return;
    }

    await _run(() => _repository.verifyEmailCode(email: email, code: code));

    if (state.error == null) {
      ref.read(pendingVerificationProvider.notifier).clear();
    }
  }

  Future<void> resendVerificationCode() async {
    final email = ref.read(pendingVerificationProvider);
    if (email == null) {
      return;
    }

    await _run(() => _repository.resendVerificationCode(email: email));
  }

  Future<void> requestPasswordReset(String email) {
    return _run(() => _repository.requestPasswordReset(email: email));
  }

    Future<void> completePasswordReset(String newPassword) {
    return _run(() async {
      await _repository.updatePassword(newPassword: newPassword);
      await _repository.signOut();
    });
  }

  Future<void> signOut() {
    return _run(_repository.signOut);
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = AuthState(user: state.user, isBusy: state.isBusy);
  }

  Future<void> _run(Future<void> Function() action) async {
    state = AuthState(user: state.user, isBusy: true);
    try {
      await action();
      state = AuthState(user: _repository.currentUser);
    } on AppException catch (error) {
      state = AuthState(user: state.user, error: error);
    }
  }
}