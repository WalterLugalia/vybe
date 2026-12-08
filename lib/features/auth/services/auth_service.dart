import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../../../core/constants/auth_constants.dart';

import '../models/app_user.dart';
import 'auth_error_mapper.dart';

class AuthService {
  supabase.GoTrueClient get _auth => supabase.Supabase.instance.client.auth;

  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  Stream<AppUser?> get userChanges {
    return _auth.onAuthStateChange.map((state) {
      return _toAppUser(state.session?.user);
    });
  }

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) {
    return _run(() async {
      final response = await _auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName, 'username': username},
      );
      return _requireUser(response.user);
    });
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) {
    return _run(() async {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      return _requireUser(response.user);
    });
  }

    Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
  }) {
    return _run(() async {
      final response = await _auth.verifyOTP(
        type: supabase.OtpType.signup,
        email: email,
        token: code,
      );
      return _requireUser(response.user);
    });
  }

  Future<void> resendVerificationCode({required String email}) {
    return _run(() async {
      await _auth.resend(type: supabase.OtpType.signup, email: email);
    });
  }


  Future<void> requestPasswordReset({required String email}){
    return _run(() async {
      await _auth.resetPasswordForEmail(
        email,
        redirectTo: AuthConstants.passwordResetRedirect,
      );
    });
  }

  Stream<void> get passwordRecoveryEvents{
    return _auth.onAuthStateChange
    .where(
      (state) => state.event == supabase.AuthChangeEvent.passwordRecovery,
    )
    .map<void>((_) {});
  }

  Future<void> updatePassword({required String newPassword}) {
    return _run(()async {
      await _auth.updateUser(supabase.UserAttributes(password : newPassword));
    });
  }

  Future<void> signOut() {
    return _run(() => _auth.signOut());
  }

    AppUser? _toAppUser(supabase.User? user) {
    if (user == null) {
      return null;
    }
    final metadata = user.userMetadata;
    return AppUser(
      id: user.id,
      email: user.email ?? '',
      isEmailVerified: user.emailConfirmedAt != null,
      fullName: metadata?['full_name'] as String?,
      username: metadata?['username'] as String?,
    );
  }

  AppUser _requireUser(supabase.User? user) {
    final appUser = _toAppUser(user);
    if (appUser == null) {
      throw StateError('Supabase returned no user.');
    }
    return appUser;
  }

  Future<R> _run<R>(Future<R> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw mapAuthError(error);
    }
  }
}