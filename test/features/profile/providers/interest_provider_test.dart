import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/profile/models/interest.dart';
import 'package:vybe/features/profile/providers/interest_provider.dart';
import 'package:vybe/features/profile/providers/profile_provider.dart';
import 'package:vybe/features/profile/providers/profile_state.dart';
import 'package:vybe/features/profile/repositories/interest_repository.dart';

const _interests = [
  Interest(id: 1, slug: 'fashion', name: 'Fashion'),
  Interest(id: 2, slug: 'food', name: 'Food'),
  Interest(id: 3, slug: 'travel', name: 'Travel'),
];

class _FakeInterestRepository implements InterestRepository {
  Object? loadFailure;
  Object? saveFailure;
  List<int>? savedIds;

  @override
  Future<List<Interest>> fetchInterests() async {
    final error = loadFailure;
    if (error != null) {
      throw error;
    }
    return _interests;
  }

  @override
  Future<void> saveMyInterests(List<int> interestIds) async {
    final error = saveFailure;
    if (error != null) {
      throw error;
    }
    savedIds = interestIds;
  }
}

class _RecordingProfileNotifier extends ProfileNotifier {
  int loads = 0;

  @override
  ProfileState build() => const ProfileState();

  @override
  Future<void> load() async {
    loads++;
  }
}

ProviderContainer _containerFor(_FakeInterestRepository fake) {
  final container = ProviderContainer(
    overrides: [
      interestRepositoryProvider.overrideWithValue(fake),
      profileProvider.overrideWith(_RecordingProfileNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('the interest list loads when first read', () async {
    final container = _containerFor(_FakeInterestRepository());

    expect(container.read(interestProvider).isLoading, isTrue);
    await pumpEventQueue();

    final state = container.read(interestProvider);
    expect(state.isLoading, isFalse);
    expect(state.interests, _interests);
    expect(state.error, isNull);
  });

  test('a failed load stores the error', () async {
    final fake = _FakeInterestRepository()..loadFailure = const NetworkException();
    final container = _containerFor(fake);

    container.read(interestProvider);
    await pumpEventQueue();

    final state = container.read(interestProvider);
    expect(state.isLoading, isFalse);
    expect(state.interests, isEmpty);
    expect(state.error, isA<NetworkException>());
  });

  test('toggling selects an interest and toggling again deselects it',
      () async {
    final container = _containerFor(_FakeInterestRepository());
    container.read(interestProvider);
    await pumpEventQueue();
    final notifier = container.read(interestProvider.notifier);

    notifier.toggle(1);
    notifier.toggle(3);
    expect(container.read(interestProvider).selectedIds, {1, 3});

    notifier.toggle(1);
    expect(container.read(interestProvider).selectedIds, {3});
  });

  test('saving sends the chosen ids and reloads the profile', () async {
    final fake = _FakeInterestRepository();
    final container = _containerFor(fake);
    container.read(interestProvider);
    await pumpEventQueue();
    final notifier = container.read(interestProvider.notifier);
    notifier.toggle(2);
    notifier.toggle(3);

    await notifier.save();

    final profileNotifier = container.read(profileProvider.notifier)
        as _RecordingProfileNotifier;
    expect(fake.savedIds, [2, 3]);
    expect(profileNotifier.loads, 1);
    expect(container.read(interestProvider).isSaving, isFalse);
    expect(container.read(interestProvider).error, isNull);
  });

  test('saving with nothing chosen counts as skipping and still completes',
      () async {
    final fake = _FakeInterestRepository();
    final container = _containerFor(fake);
    container.read(interestProvider);
    await pumpEventQueue();

    await container.read(interestProvider.notifier).save();

    final profileNotifier = container.read(profileProvider.notifier)
        as _RecordingProfileNotifier;
    expect(fake.savedIds, isEmpty);
    expect(profileNotifier.loads, 1);
  });

  test('a failed save stores the error, keeps the choice and does not reload',
      () async {
    final fake = _FakeInterestRepository();
    final container = _containerFor(fake);
    container.read(interestProvider);
    await pumpEventQueue();
    final notifier = container.read(interestProvider.notifier);
    notifier.toggle(1);
    fake.saveFailure = const ApiException();

    await notifier.save();

    final profileNotifier = container.read(profileProvider.notifier)
        as _RecordingProfileNotifier;
    final state = container.read(interestProvider);
    expect(state.error, isA<ApiException>());
    expect(state.selectedIds, {1});
    expect(state.isSaving, isFalse);
    expect(profileNotifier.loads, 0);
  });

  test('clearError removes a stored error', () async {
    final fake = _FakeInterestRepository()..loadFailure = const ApiException();
    final container = _containerFor(fake);
    container.read(interestProvider);
    await pumpEventQueue();
    expect(container.read(interestProvider).error, isNotNull);

    container.read(interestProvider.notifier).clearError();

    expect(container.read(interestProvider).error, isNull);
  });
}