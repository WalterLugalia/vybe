import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/auth/models/app_user.dart';
import 'package:vybe/features/auth/providers/auth_provider.dart';
import 'package:vybe/features/auth/providers/auth_state.dart';
import 'package:vybe/features/discover/models/feed_item.dart';
import 'package:vybe/features/video/providers/video_reactions_provider.dart';
import 'package:vybe/features/video/repositories/reaction_repository.dart';

const _authUser = AppUser(
  id: 'user-1',
  email: 'maya@example.com',
  isEmailVerified: true,
);

FeedItem _item(
  String id, {
  bool liked = false,
  int count = 0,
  bool saved = false,
}) {
  return FeedItem(
    id: id,
    userId: 'creator-1',
    caption: 'Video $id',
    playbackId: 'play$id',
    publishedAt: DateTime.utc(2027, 1, 1, 12),
    username: 'maya_n',
    displayName: 'Maya N.',
    likeCount: count,
    likedByMe: liked,
    savedByMe: saved,
  );
}

class _ControlledAuthNotifier extends AuthNotifier {
  _ControlledAuthNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AuthState build() => AuthState(user: _initialUser);

  void setUser(AppUser? user) => state = AuthState(user: user);
}

class _FakeReactionRepository implements ReactionRepository {
  Object? failure;
  Completer<void>? gate;
  int likedAnswer = 1;
  int unlikedAnswer = 0;
  final List<(String, bool)> calls = [];

  @override
  Future<int> setLike(String videoId, {required bool liked}) async {
    calls.add((videoId, liked));
    await gate?.future;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return liked ? likedAnswer : unlikedAnswer;
  }

    Completer<void>? saveGate;
  final List<(String, bool)> saveCalls = [];

  @override
  Future<bool> setSave(String videoId, {required bool saved}) async {
    saveCalls.add((videoId, saved));
    await saveGate?.future;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return saved;
  }
}

ProviderContainer _containerFor(
  _FakeReactionRepository fake, {
  AppUser? user = _authUser,
}) {
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => _ControlledAuthNotifier(user)),
      reactionRepositoryProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('seeding stores the server values for each video', () {
    final container = _containerFor(_FakeReactionRepository());

    container.read(videoReactionsProvider.notifier).seed([
      _item('a', liked: true, count: 5),
      _item('b'),
    ]);

    final reactions = container.read(videoReactionsProvider).reactions;
    expect(reactions['a']?.liked, isTrue);
    expect(reactions['a']?.likeCount, 5);
    expect(reactions['b']?.liked, isFalse);
    expect(reactions['b']?.likeCount, 0);
  });

  test('liking shows the heart at once and then takes the server count',
      () async {
    final fake = _FakeReactionRepository()
      ..gate = Completer<void>()
      ..likedAnswer = 9;
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a', count: 4)]);

    final running = notifier.toggleLike('a');
    await pumpEventQueue();

    var reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.liked, isTrue);
    expect(reaction.likeCount, 5);
    expect(reaction.isLikeBusy, isTrue);

    fake.gate!.complete();
    await running;

    reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.liked, isTrue);
    expect(reaction.likeCount, 9);
    expect(reaction.isLikeBusy, isFalse);
    expect(fake.calls, [('a', true)]);
  });

  test('unliking takes one away and never goes below zero', () async {
    final fake = _FakeReactionRepository();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a', liked: true, count: 3), _item('b', liked: true)]);

    await notifier.toggleLike('a');
    await notifier.toggleLike('b');

    final reactions = container.read(videoReactionsProvider).reactions;
    expect(reactions['a']?.liked, isFalse);
    expect(reactions['b']?.liked, isFalse);
    expect(reactions['b']?.likeCount, 0);
    expect(fake.calls, [('a', false), ('b', false)]);
  });

  test('a failed like puts the heart back and stores the error', () async {
    final fake = _FakeReactionRepository()..failure = const NetworkException();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a', count: 4)]);

    await notifier.toggleLike('a');

    final state = container.read(videoReactionsProvider);
    expect(state.reactions['a']?.liked, isFalse);
    expect(state.reactions['a']?.likeCount, 4);
    expect(state.reactions['a']?.isLikeBusy, isFalse);
    expect(state.error, isA<NetworkException>());
  });

  test('a second tap is ignored while a like is running', () async {
    final fake = _FakeReactionRepository()..gate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    final first = notifier.toggleLike('a');
    await pumpEventQueue();
    final second = notifier.toggleLike('a');
    fake.gate!.complete();
    await first;
    await second;

    expect(fake.calls, hasLength(1));
  });

  test('a page that arrives mid-tap does not undo the pending like', () async {
    final fake = _FakeReactionRepository()..gate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a', count: 4)]);

    final running = notifier.toggleLike('a');
    await pumpEventQueue();
    notifier.seed([_item('a', count: 4)]);

    final reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.liked, isTrue);
    expect(reaction.isLikeBusy, isTrue);

    fake.gate!.complete();
    await running;
  });

  test('toggling a video that was never shown does nothing', () async {
    final fake = _FakeReactionRepository();
    final container = _containerFor(fake);

    await container.read(videoReactionsProvider.notifier).toggleLike('ghost');

    expect(fake.calls, isEmpty);
  });

  test('nothing happens when nobody is signed in', () async {
    final fake = _FakeReactionRepository();
    final container = _containerFor(fake, user: null);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    await notifier.toggleLike('a');

    expect(fake.calls, isEmpty);
    expect(container.read(videoReactionsProvider).reactions['a']?.liked, isFalse);
  });

  test('signing out forgets every reaction', () async {
    final container = _containerFor(_FakeReactionRepository());
    container.read(videoReactionsProvider.notifier).seed([_item('a')]);
    expect(container.read(videoReactionsProvider).reactions, isNotEmpty);

    (container.read(authProvider.notifier) as _ControlledAuthNotifier)
        .setUser(null);
    await pumpEventQueue();

    expect(container.read(videoReactionsProvider).reactions, isEmpty);
  });

  test('an answer that arrives after signing out is ignored', () async {
    final fake = _FakeReactionRepository()..gate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    final running = notifier.toggleLike('a');
    await pumpEventQueue();
    (container.read(authProvider.notifier) as _ControlledAuthNotifier)
        .setUser(null);
    await pumpEventQueue();
    fake.gate!.complete();
    await running;

    expect(container.read(videoReactionsProvider).reactions, isEmpty);
  });

  test('clearError removes a stored error', () async {
    final fake = _FakeReactionRepository()..failure = const ApiException();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);
    await notifier.toggleLike('a');
    expect(container.read(videoReactionsProvider).error, isNotNull);

    notifier.clearError();

    expect(container.read(videoReactionsProvider).error, isNull);
  });

    test('seeding stores whether the viewer saved each video', () {
    final container = _containerFor(_FakeReactionRepository());

    container.read(videoReactionsProvider.notifier).seed([
      _item('a', saved: true),
      _item('b'),
    ]);

    final reactions = container.read(videoReactionsProvider).reactions;
    expect(reactions['a']?.saved, isTrue);
    expect(reactions['b']?.saved, isFalse);
  });

  test('saving shows the bookmark at once and then takes the server answer',
      () async {
    final fake = _FakeReactionRepository()..saveGate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    final running = notifier.toggleSave('a');
    await pumpEventQueue();

    var reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.saved, isTrue);
    expect(reaction.isSaveBusy, isTrue);

    fake.saveGate!.complete();
    await running;

    reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.saved, isTrue);
    expect(reaction.isSaveBusy, isFalse);
    expect(fake.saveCalls, [('a', true)]);
  });

  test('unsaving removes the bookmark', () async {
    final fake = _FakeReactionRepository();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a', saved: true)]);

    await notifier.toggleSave('a');

    expect(container.read(videoReactionsProvider).reactions['a']?.saved, isFalse);
    expect(fake.saveCalls, [('a', false)]);
  });

  test('a failed save puts the bookmark back and stores the error', () async {
    final fake = _FakeReactionRepository()..failure = const NetworkException();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    await notifier.toggleSave('a');

    final state = container.read(videoReactionsProvider);
    expect(state.reactions['a']?.saved, isFalse);
    expect(state.reactions['a']?.isSaveBusy, isFalse);
    expect(state.error, isA<NetworkException>());
  });

  test('a second tap is ignored while a save is running', () async {
    final fake = _FakeReactionRepository()..saveGate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    final first = notifier.toggleSave('a');
    await pumpEventQueue();
    final second = notifier.toggleSave('a');
    fake.saveGate!.complete();
    await first;
    await second;

    expect(fake.saveCalls, hasLength(1));
  });

  test('a page that arrives mid-save does not undo the pending save',
      () async {
    final fake = _FakeReactionRepository()..saveGate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a')]);

    final running = notifier.toggleSave('a');
    await pumpEventQueue();
    notifier.seed([_item('a')]);

    final reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.saved, isTrue);
    expect(reaction.isSaveBusy, isTrue);

    fake.saveGate!.complete();
    await running;
  });

  test('likes and saves do not affect each other', () async {
    final fake = _FakeReactionRepository();
    final container = _containerFor(fake);
    final notifier = container.read(videoReactionsProvider.notifier)
      ..seed([_item('a', count: 2)]);

    await notifier.toggleSave('a');
    fake.failure = const ApiException();
    await notifier.toggleLike('a');

    final reaction = container.read(videoReactionsProvider).reactions['a']!;
    expect(reaction.saved, isTrue);
    expect(reaction.liked, isFalse);
    expect(reaction.likeCount, 2);
  });
}