import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/discover/models/feed_item.dart';
import 'package:vybe/features/discover/providers/discover_feed_state.dart';

FeedItem _item(int n) {
  return FeedItem(
    id: 'video-$n',
    userId: 'creator-1',
    caption: 'Video $n',
    playbackId: 'play$n',
    publishedAt: DateTime.utc(2026, 12, 24),
    username: 'maya_n',
    displayName: 'Maya N.',
  );
}

void main() {
  group('DiscoverFeedState.tail', () {
    test('shows loading while a page is being fetched', () {
      final state = DiscoverFeedState(
        items: [_item(1)],
        isLoadingMore: true,
        hasMore: false,
        error: const NetworkException(),
      );

      expect(state.tail, FeedTail.loading);
    });

    test('shows an error when something failed but videos exist', () {
      final state = DiscoverFeedState(
        items: [_item(1)],
        error: const NetworkException(),
      );

      expect(state.tail, FeedTail.error);
    });

    test('a failed refresh at the end of the feed still shows the error', () {
      final state = DiscoverFeedState(
        items: [_item(1)],
        hasMore: false,
        error: const ApiException(),
      );

      expect(state.tail, FeedTail.error);
    });

    test('shows the end when there are no more pages', () {
      final state = DiscoverFeedState(items: [_item(1)], hasMore: false);

      expect(state.tail, FeedTail.end);
    });

    test('shows loading when more pages may exist and nothing is running',
        () {
      final state = DiscoverFeedState(items: [_item(1)]);

      expect(state.tail, FeedTail.loading);
    });
  });

  group('shouldLoadMore', () {
    test('asks when the user is within the last three videos', () {
      expect(shouldLoadMore(index: 6, itemCount: 10), isFalse);
      expect(shouldLoadMore(index: 7, itemCount: 10), isTrue);
      expect(shouldLoadMore(index: 9, itemCount: 10), isTrue);
    });

    test('asks at once for a short feed', () {
      expect(shouldLoadMore(index: 0, itemCount: 2), isTrue);
    });

    test('never asks for an empty feed', () {
      expect(shouldLoadMore(index: 0, itemCount: 0), isFalse);
    });

    test('a custom threshold is respected', () {
      expect(shouldLoadMore(index: 8, itemCount: 10, threshold: 1), isFalse);
      expect(shouldLoadMore(index: 9, itemCount: 10, threshold: 1), isTrue);
    });
  });
}