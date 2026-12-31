import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlaybackCoordinator extends Notifier<Object?> {
  @override
  Object? build() => null;

  void claim(Object owner) => state = owner;
}

final playbackCoordinatorProvider =
    NotifierProvider<PlaybackCoordinator, Object?>(PlaybackCoordinator.new);