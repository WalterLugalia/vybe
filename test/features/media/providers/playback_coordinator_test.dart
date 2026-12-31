import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/features/media/providers/playback_coordinator.dart';

void main() {
  test('nobody is playing at the start', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(playbackCoordinatorProvider), isNull);
  });

  test('claiming makes the claimant the current player', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final first = Object();

    container.read(playbackCoordinatorProvider.notifier).claim(first);

    expect(container.read(playbackCoordinatorProvider), same(first));
  });

  test('a new claim replaces the previous player and tells listeners', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final first = Object();
    final second = Object();
    final seen = <Object?>[];
    container.listen(
      playbackCoordinatorProvider,
      (previous, next) => seen.add(next),
    );

    final notifier = container.read(playbackCoordinatorProvider.notifier);
    notifier.claim(first);
    notifier.claim(second);

    expect(seen, [first, second]);
    expect(container.read(playbackCoordinatorProvider), same(second));
  });
}