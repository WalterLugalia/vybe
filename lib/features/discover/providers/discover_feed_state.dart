import '../../../core/errors/app_exception.dart';
import '../models/feed_item.dart';

enum FeedTail { loading, error, end }

bool shouldLoadMore({
  required int index,
  required int itemCount,
  int threshold = 3,
}) {
  return itemCount > 0 && index >= itemCount - threshold;
}

class DiscoverFeedState {
  const DiscoverFeedState({
    this.items = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
  });

  final List<FeedItem> items;
  final bool isLoading;
  final bool isRefreshing;
  final bool isLoadingMore;
  final bool hasMore;
  final AppException? error;

  bool get isEmpty => !isLoading && items.isEmpty && error == null;

  bool get hasFailed => !isLoading && items.isEmpty && error != null;

  FeedTail get tail {
    if (isLoadingMore) {
      return FeedTail.loading;
    }
    if (error != null && items.isNotEmpty) {
      return FeedTail.error;
    }
    if (!hasMore) {
      return FeedTail.end;
    }
    return FeedTail.loading;
  }

  DiscoverFeedState copyWith({
    List<FeedItem>? items,
    bool? isLoading,
    bool? isRefreshing,
    bool? isLoadingMore,
    bool? hasMore,
    AppException? error,
    bool clearError = false,
  }) {
    return DiscoverFeedState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}