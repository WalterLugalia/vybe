import '../../../core/errors/app_exception.dart';
import '../models/user_profile.dart';

class ProfileState {
  const ProfileState({
    this.profile,
    this.isLoaded = false,
    this.isBusy = false,
    this.error,
  });

  final UserProfile? profile;
  final bool isLoaded;
  final bool isBusy;
  final AppException? error;

  bool get needsSetup => isLoaded && profile == null;

  bool get isReady => profile != null;
}