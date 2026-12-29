import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/app/router/route_guards.dart';
import 'package:vybe/app/router/route_paths.dart';
import 'package:vybe/features/profile/models/user_profile.dart';
import 'package:vybe/features/profile/providers/profile_state.dart';

String? _redirect(
  String location, {
  bool authenticated = true,
  SetupStage stage = SetupStage.unknown,
  bool splashFinished = true,
}) {
  return redirectFor(
    location: location,
    isAuthenticated: authenticated,
    stage: stage,
    splashFinished: splashFinished,
  );
}

UserProfile _profile({required bool interestsDone}) {
  return UserProfile(
    id: 'user-1',
    username: 'maya_n',
    displayName: 'Maya N.',
    createdAt: DateTime.utc(2026, 12, 11),
    hasCompletedInterests: interestsDone,
  );
}

void main() {
  group('setupStageOf', () {
    test('is unknown before the profile has been loaded', () {
      expect(setupStageOf(const ProfileState()), SetupStage.unknown);
    });

    test('is unknown after a failed load', () {
      expect(
        setupStageOf(const ProfileState(isLoaded: false)),
        SetupStage.unknown,
      );
    });

    test('needs a profile when loaded and none exists', () {
      expect(
        setupStageOf(const ProfileState(isLoaded: true)),
        SetupStage.needsProfile,
      );
    });

    test('needs interests when a profile exists but interests are not done',
        () {
      final state = ProfileState(
        profile: _profile(interestsDone: false),
        isLoaded: true,
      );

      expect(setupStageOf(state), SetupStage.needsInterests);
    });

    test('is complete when the profile and interests are done', () {
      final state = ProfileState(
        profile: _profile(interestsDone: true),
        isLoaded: true,
      );

      expect(setupStageOf(state), SetupStage.complete);
    });
  });

  group('redirectFor', () {
    test('never redirects the reset password screen', () {
      for (final stage in SetupStage.values) {
        expect(_redirect(RoutePaths.resetPassword, stage: stage), isNull);
        expect(
          _redirect(
            RoutePaths.resetPassword,
            authenticated: false,
            stage: stage,
          ),
          isNull,
        );
      }
    });

    test('keeps a signed-in user on the splash until it has finished', () {
      expect(
        _redirect(
          RoutePaths.splash,
          stage: SetupStage.needsProfile,
          splashFinished: false,
        ),
        isNull,
      );
    });

    test('leaves a signed-out user on the splash to navigate itself', () {
      expect(_redirect(RoutePaths.splash, authenticated: false), isNull);
    });

        test('sends a signed-in user from the splash to where they belong', () {
      expect(
        _redirect(RoutePaths.splash, stage: SetupStage.needsProfile),
        RoutePaths.profileSetup,
      );
      expect(
        _redirect(RoutePaths.splash, stage: SetupStage.needsInterests),
        RoutePaths.interests,
      );
      expect(
        _redirect(RoutePaths.splash, stage: SetupStage.complete),
        homePath,
      );
      expect(_redirect(RoutePaths.splash, stage: SetupStage.unknown), isNull);
    });

    test('protects the setup screens from signed-out users', () {
      expect(
        _redirect(RoutePaths.profileSetup, authenticated: false),
        RoutePaths.welcome,
      );
      expect(
        _redirect(RoutePaths.interests, authenticated: false),
        RoutePaths.welcome,
      );
    });

    test('leaves the account screens open to signed-out users', () {
      for (final path in [
        RoutePaths.onboarding,
        RoutePaths.welcome,
        RoutePaths.signIn,
        RoutePaths.signUp,
        RoutePaths.verifyEmail,
        RoutePaths.forgotPassword,
      ]) {
        expect(_redirect(path, authenticated: false), isNull);
      }
    });

    test('sends a user without a profile to profile setup from anywhere', () {
      expect(
        _redirect(RoutePaths.signIn, stage: SetupStage.needsProfile),
        RoutePaths.profileSetup,
      );
      expect(
        _redirect(RoutePaths.interests, stage: SetupStage.needsProfile),
        RoutePaths.profileSetup,
      );
      expect(
        _redirect(RoutePaths.profileSetup, stage: SetupStage.needsProfile),
        isNull,
      );
    });

    test('sends a user who has not chosen interests to interest selection',
        () {
      expect(
        _redirect(RoutePaths.profileSetup, stage: SetupStage.needsInterests),
        RoutePaths.interests,
      );
      expect(
        _redirect(RoutePaths.welcome, stage: SetupStage.needsInterests),
        RoutePaths.interests,
      );
      expect(
        _redirect(RoutePaths.interests, stage: SetupStage.needsInterests),
        isNull,
      );
    });

    test('pulls a finished user away from the account and setup screens', () {
      for (final path in [
        RoutePaths.onboarding,
        RoutePaths.welcome,
        RoutePaths.signIn,
        RoutePaths.signUp,
        RoutePaths.verifyEmail,
        RoutePaths.forgotPassword,
        RoutePaths.profileSetup,
        RoutePaths.interests,
      ]) {
        expect(_redirect(path, stage: SetupStage.complete), homePath);
      }
    });

    test('does nothing while the setup stage is unknown', () {
      for (final path in [
        RoutePaths.signIn,
        RoutePaths.profileSetup,
        RoutePaths.interests,
        RoutePaths.welcome,
      ]) {
        expect(_redirect(path, stage: SetupStage.unknown), isNull);
      }
    });

        test('protects discover from signed-out users', () {
      expect(
        _redirect(RoutePaths.discover, authenticated: false),
        RoutePaths.welcome,
      );
    });

    test('lets a finished user stay on discover', () {
      expect(
        _redirect(RoutePaths.discover, stage: SetupStage.complete),
        isNull,
      );
    });
  });
}