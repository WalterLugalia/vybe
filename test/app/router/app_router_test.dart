import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/app/router/app_router.dart';
import 'package:vybe/app/router/route_paths.dart';
import 'package:vybe/features/auth/providers/auth_provider.dart';
import 'package:vybe/features/auth/providers/auth_state.dart';

class _SignedOutNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState();
}

void main() {
  testWidgets('router starts on the splash route', (tester) async {
    final container = ProviderContainer(
      overrides: [authProvider.overrideWith(_SignedOutNotifier.new)],
    );
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);

    expect(
      router.routeInformationProvider.value.uri.path,
      RoutePaths.splash,
    );
  });
}