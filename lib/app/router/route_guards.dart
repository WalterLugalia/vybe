import '../../features/profile/providers/profile_state.dart';
import 'route_paths.dart';

enum SetupStage { unknown, needsProfile, needsInterests, complete }

SetupStage setupStageOf(ProfileState state) {
  final profile = state.profile;
  if (profile != null) {
    return profile.hasCompletedInterests
        ? SetupStage.complete
        : SetupStage.needsInterests;
  }
  return state.isLoaded ? SetupStage.needsProfile : SetupStage.unknown;
}

const String homePath = RoutePaths.discover;

const Set<String> _protectedPaths = {
  RoutePaths.profileSetup,
  RoutePaths.interests,
  RoutePaths.discover,
};

const Set<String> _beforeAppPaths = {
  RoutePaths.onboarding,
  RoutePaths.welcome,
  RoutePaths.signIn,
  RoutePaths.signUp,
  RoutePaths.verifyEmail,
  RoutePaths.forgotPassword,
  RoutePaths.profileSetup,
  RoutePaths.interests,
};

String? redirectFor({
  required String location,
  required bool isAuthenticated,
  required SetupStage stage,
  required bool splashFinished,
}) {
  if (location == RoutePaths.resetPassword) {
    return null;
  }

  if (location == RoutePaths.splash) {
    if (!splashFinished || !isAuthenticated) {
      return null;
    }
    return _destinationFor(stage);
  }

  if (!isAuthenticated) {
    return _protectedPaths.contains(location) ? RoutePaths.welcome : null;
  }

  return switch (stage) {
    SetupStage.unknown => null,
    SetupStage.needsProfile =>
      location == RoutePaths.profileSetup ? null : RoutePaths.profileSetup,
    SetupStage.needsInterests =>
      location == RoutePaths.interests ? null : RoutePaths.interests,
    SetupStage.complete => _beforeAppPaths.contains(location) ? homePath : null,
  };
}

String? _destinationFor(SetupStage stage) {
  return switch (stage) {
    SetupStage.needsProfile => RoutePaths.profileSetup,
    SetupStage.needsInterests => RoutePaths.interests,
    SetupStage.complete => homePath,
    SetupStage.unknown => null,
  };
}