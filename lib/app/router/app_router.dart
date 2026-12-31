import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/sign_in_screen.dart';
import '../../features/auth/screens/sign_up_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/screens/verify_email_screen.dart';
import '../../features/auth/screens/welcome_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/profile/providers/profile_provider.dart';
import '../../features/profile/screens/interest_selection_screen.dart';
import '../../features/profile/screens/profile_setup_screen.dart';
import '../../features/discover/screens/discover_screen.dart';
import '../../features/media/screens/upload_test_screen.dart';
// import '../../features/media/screens/playback_test_screen.dart';
import 'route_guards.dart';
import 'route_names.dart';
import 'route_paths.dart';
import 'splash_finished_provider.dart';
import 'main_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  void notifyRouter(Object? previous, Object? next) => refresh.value++;

  ref.listen(authProvider.select((state) => state.isAuthenticated), notifyRouter);
  ref.listen(
    profileProvider.select((state) => setupStageOf(state)),
    notifyRouter,
  );
  ref.listen(splashFinishedProvider, notifyRouter);

  final router = GoRouter(
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: kDebugMode,
    refreshListenable: refresh,
    redirect: (context, state) {
      return redirectFor(
        location: state.uri.path,
        isAuthenticated: ref.read(authProvider).isAuthenticated,
        stage: setupStageOf(ref.read(profileProvider)),
        splashFinished: ref.read(splashFinishedProvider),
      );
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        name: RouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.welcome,
        name: RouteNames.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.signIn,
        name: RouteNames.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: RoutePaths.signUp,
        name: RouteNames.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: RoutePaths.verifyEmail,
        name: RouteNames.verifyEmail,
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        name: RouteNames.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.profileSetup,
        name: RouteNames.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: RoutePaths.interests,
        name: RouteNames.interests,
        builder: (context, state) => const InterestSelectionScreen(),
      ),
      GoRoute(
        path: RoutePaths.uploadTest,
        name: RouteNames.uploadTest,
        builder: (context, state) => const UploadTestScreen(),
      ),
      // GoRoute(
      //   path: RoutePaths.playbackTest,
      //   name: RouteNames.playbackTest,
      //   builder: (context, state) => const PlaybackTestScreen(),
      // ),
      // GoRoute(
      //   path: RoutePaths.discover,
      //   name: RouteNames.discover,
      //   builder: (context, state) => const DiscoverScreen(),
      // ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.discover,
                name: RouteNames.discover,
                builder: (context, state) => const DiscoverScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});