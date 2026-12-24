import '../../../core/errors/app_exception.dart';
import '../models/feed_item.dart';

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