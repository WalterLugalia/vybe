import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

class PasswordRecoveryNotifier extends Notifier<bool> {
  @override
  bool build() {
    final repository = ref.watch(authRepositoryProvider);

    final subscription = repository.passwordRecoveryEvents.listen(
      (_) => state = true,
      onError: (Object _) {},
    );
    ref.onDispose(subscription.cancel);

    return false;
  }

  void finish() => state = false;
}

final passwordRecoveryProvider =
    NotifierProvider<PasswordRecoveryNotifier, bool>(
  PasswordRecoveryNotifier.new,
);