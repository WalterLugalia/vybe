import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/constants/pagination_constants.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/auth/models/app_user.dart';
import 'package:vybe/features/auth/providers/auth_provider.dart';
import 'package:vybe/features/auth/providers/auth_state.dart';
import 'package:vybe/features/discover/models/feed_item.dart';
import 'package:vybe/features/discover/providers/discover_feed_provider.dart';
import 'package:vybe/features/discover/repositories/discover_repository.dart';
import 'package:vybe/features/video/providers/video_reactions_provider.dart';

const _authUser = AppUser(
  id: 'user-1',
  email: 'maya@example.com',
  isEmailVerified: true,
);

final int _pageSize = PaginationConstants.feedPageSize;

FeedItem _item(int n) {
  return FeedItem(
    id: 'video-$n',
    userId: 'creator-1',
    caption: 'Video $n',
    playbackId: 'play$n',
    publishedAt: DateTime.utc(2026, 12, 23, 12).subtract(Duration(minutes: n)),
    username: 'maya_n',
    displayName: 'Maya N.',
  );
}

List<FeedItem> _items(int count, {int from = 0}) {
  return List.generate(count, (index) => _item(from + index));
}

class _ControlledAuthNotifier extends AuthNotifier {
  _ControlledAuthNotifier(this._initialUser);

  final AppUser? _initialUser;

  @override
  AuthState build() => AuthState(user: _initialUser);

  void setUser(AppUser? user) => state = AuthState(user: user);
}

class _FakeDiscoverRepository implements DiscoverRepository {
  final List<List<FeedItem>> pages = [];
  final List<FeedCursor?> cursors = [];
  Object? failure;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<List<FeedItem>> fetchPage({
    required int pageSize,
    FeedCursor? cursor,
  }) async {
    calls++;
    cursors.add(cursor);
    await gate?.future;
    final error = failure;
    if (error != null) {
      throw error;
    }
    return pages.isEmpty ? const [] : pages.removeAt(0);
  }
}

ProviderContainer _containerFor(
  _FakeDiscoverRepository fake, {
  AppUser? user = _authUser,
}) {
  final container = ProviderContainer(
    overrides: [
      authProvider.overrideWith(() => _ControlledAuthNotifier(user)),
      discoverRepositoryProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<ProviderContainer> _loaded(_FakeDiscoverRepository fake) async {
  final container = _containerFor(fake);
  container.read(discoverFeedProvider);
  await pumpEventQueue();
  return container;
}

void main() {
  test('nothing is loaded when nobody is signed in', () async {
    final fake = _FakeDiscoverRepository();
    final container = _containerFor(fake, user: null);

    container.read(discoverFeedProvider);
    await pumpEventQueue();

    expect(fake.calls, 0);
    expect(container.read(discoverFeedProvider).items, isEmpty);
  });

  test('the first page loads and a full page means there is more', () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(_pageSize));
    final container = _containerFor(fake);

    expect(container.read(discoverFeedProvider).isLoading, isTrue);
    await pumpEventQueue();

    final state = container.read(discoverFeedProvider);
    expect(state.isLoading, isFalse);
    expect(state.items, hasLength(_pageSize));
    expect(state.hasMore, isTrue);
    expect(fake.cursors.single, isNull);
  });

  test('a short first page means the feed has no more pages', () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(3));

    final container = await _loaded(fake);

    final state = container.read(discoverFeedProvider);
    expect(state.items, hasLength(3));
    expect(state.hasMore, isFalse);
  });

  test('a feed with no published videos is empty', () async {
    final container = await _loaded(_FakeDiscoverRepository());

    final state = container.read(discoverFeedProvider);
    expect(state.isEmpty, isTrue);
    expect(state.hasFailed, isFalse);
  });

  test('a failed first load reports failure and can be retried', () async {
    final fake = _FakeDiscoverRepository()..failure = const NetworkException();
    final container = await _loaded(fake);

    var state = container.read(discoverFeedProvider);
    expect(state.hasFailed, isTrue);
    expect(state.isEmpty, isFalse);
    expect(state.error, isA<NetworkException>());

    fake
      ..failure = null
      ..pages.add(_items(2));
    await container.read(discoverFeedProvider.notifier).load();

    state = container.read(discoverFeedProvider);
    expect(state.hasFailed, isFalse);
    expect(state.items, hasLength(2));
    expect(state.error, isNull);
  });

  test('loading more appends the next page using the last video as bookmark',
      () async {
    final fake = _FakeDiscoverRepository()
      ..pages.add(_items(_pageSize))
      ..pages.add(_items(4, from: _pageSize));
    final container = await _loaded(fake);

    await container.read(discoverFeedProvider.notifier).loadMore();

    final state = container.read(discoverFeedProvider);
    expect(state.items, hasLength(_pageSize + 4));
    expect(state.items.last.id, 'video-${_pageSize + 3}');
    expect(fake.cursors.last?.id, 'video-${_pageSize - 1}');
    expect(state.hasMore, isFalse);
  });

  test('nothing more is requested once the feed has ended', () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(2));
    final container = await _loaded(fake);

    await container.read(discoverFeedProvider.notifier).loadMore();
    await container.read(discoverFeedProvider.notifier).loadMore();

    expect(fake.calls, 1);
  });

  test('a video that arrives twice is added only once', () async {
    final fake = _FakeDiscoverRepository()
      ..pages.add(_items(_pageSize))
      ..pages.add([_item(_pageSize - 1), _item(_pageSize)]);
    final container = await _loaded(fake);

    await container.read(discoverFeedProvider.notifier).loadMore();

    final ids = container.read(discoverFeedProvider).items.map((i) => i.id);
    expect(ids.toSet().length, ids.length);
    expect(ids.length, _pageSize + 1);
  });

  test('a second load more is ignored while one is running', () async {
    final fake = _FakeDiscoverRepository()
      ..pages.add(_items(_pageSize))
      ..pages.add(_items(_pageSize, from: _pageSize));
    final container = await _loaded(fake);
    fake.gate = Completer<void>();
    final notifier = container.read(discoverFeedProvider.notifier);

    final first = notifier.loadMore();
    await pumpEventQueue();
    expect(container.read(discoverFeedProvider).isLoadingMore, isTrue);
    final second = notifier.loadMore();
    fake.gate!.complete();
    await first;
    await second;

    expect(fake.calls, 2);
  });

  test('a failed load more keeps the videos and stores the error', () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(_pageSize));
    final container = await _loaded(fake);
    fake.failure = const ApiException();

    await container.read(discoverFeedProvider.notifier).loadMore();

    final state = container.read(discoverFeedProvider);
    expect(state.items, hasLength(_pageSize));
    expect(state.error, isA<ApiException>());
    expect(state.isLoadingMore, isFalse);
    expect(state.hasFailed, isFalse);
    expect(state.hasMore, isTrue);
  });

  test('refreshing replaces the videos with the newest page', () async {
    final fake = _FakeDiscoverRepository()
      ..pages.add(_items(_pageSize))
      ..pages.add(_items(3, from: 100));
    final container = await _loaded(fake);

    await container.read(discoverFeedProvider.notifier).refresh();

    final state = container.read(discoverFeedProvider);
    expect(state.items.map((i) => i.id), ['video-100', 'video-101', 'video-102']);
    expect(state.isRefreshing, isFalse);
    expect(state.hasMore, isFalse);
  });

  test('the old videos stay visible while refreshing and after a failure',
      () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(_pageSize));
    final container = await _loaded(fake);
    fake.gate = Completer<void>();
    final notifier = container.read(discoverFeedProvider.notifier);

    final refreshing = notifier.refresh();
    await pumpEventQueue();
    expect(container.read(discoverFeedProvider).isRefreshing, isTrue);
    expect(container.read(discoverFeedProvider).items, hasLength(_pageSize));

    fake.failure = const NetworkException();
    fake.gate!.complete();
    await refreshing;

    final state = container.read(discoverFeedProvider);
    expect(state.items, hasLength(_pageSize));
    expect(state.error, isA<NetworkException>());
    expect(state.isRefreshing, isFalse);
  });

  test('signing out resets the feed', () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(3));
    final container = await _loaded(fake);
    expect(container.read(discoverFeedProvider).items, hasLength(3));

    (container.read(authProvider.notifier) as _ControlledAuthNotifier)
        .setUser(null);
    await pumpEventQueue();

    final state = container.read(discoverFeedProvider);
    expect(state.items, isEmpty);
    expect(state.isLoading, isFalse);
  });

    test('retry fetches the next page when more pages may exist', () async {
    final fake = _FakeDiscoverRepository()
      ..pages.add(_items(_pageSize))
      ..pages.add(_items(2, from: _pageSize));
    final container = await _loaded(fake);
    final notifier = container.read(discoverFeedProvider.notifier);
    fake.failure = const NetworkException();
    await notifier.loadMore();
    expect(container.read(discoverFeedProvider).error, isNotNull);

    fake.failure = null;
    await notifier.retry();

    final state = container.read(discoverFeedProvider);
    expect(state.items, hasLength(_pageSize + 2));
    expect(state.error, isNull);
  });

  test('retry refreshes when the feed had already ended', () async {
    final fake = _FakeDiscoverRepository()..pages.add(_items(3));
    final container = await _loaded(fake);
    final notifier = container.read(discoverFeedProvider.notifier);
    fake.failure = const ApiException();
    await notifier.refresh();
    expect(container.read(discoverFeedProvider).error, isNotNull);

    fake
      ..failure = null
      ..pages.add(_items(2, from: 50));
    await notifier.retry();

    final state = container.read(discoverFeedProvider);
    expect(state.items.map((i) => i.id), ['video-50', 'video-51']);
    expect(state.error, isNull);
  });

    test('loaded pages seed the reactions with the server values', () async {
    final fake = _FakeDiscoverRepository()
      ..pages.add([
        FeedItem(
          id: 'liked-video',
          userId: 'creator-1',
          caption: 'Liked',
          playbackId: 'playA',
          publishedAt: DateTime.utc(2026, 12, 31, 12),
          username: 'maya_n',
          displayName: 'Maya N.',
          likeCount: 7,
          likedByMe: true,
        ),
        _item(2),
      ]);
    final container = await _loaded(fake);

    final reactions = container.read(videoReactionsProvider).reactions;

    expect(reactions['liked-video']?.liked, isTrue);
    expect(reactions['liked-video']?.likeCount, 7);
    expect(reactions['video-2']?.liked, isFalse);
    expect(reactions['video-2']?.likeCount, 0);
  });
}