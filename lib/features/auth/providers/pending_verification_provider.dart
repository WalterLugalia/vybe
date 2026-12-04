import 'package:flutter_riverpod/flutter_riverpod.dart';

class PendingVerificationNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void begin(String email) => state = email;

  void clear() => state = null;
}

final pendingVerificationProvider =
    NotifierProvider<PendingVerificationNotifier, String?>(
  PendingVerificationNotifier.new,
);