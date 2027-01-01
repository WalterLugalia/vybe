import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vybe/features/discover/models/feed_item.dart';
import 'package:vybe/features/video/providers/video_reactions_provider.dart';

import '../../../core/constants/pagination_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../repositories/discover_repository.dart';
import '../services/discover_service.dart';
import 'discover_feed_state.dart';


final discoverServiceProvider = Provider<DiscoverService>(
  (ref) => DiscoverService(),
);

final discoverRepositoryProvider = Provider<DiscoverRepository>((ref) {
  return DiscoverRepository(ref.watch(discoverServiceProvider));
});

final discoverFeedProvider =
    NotifierProvider<DiscoverFeedNotifier, DiscoverFeedState>(
  DiscoverFeedNotifier.new,
);

class DiscoverFeedNotifier extends Notifier<DiscoverFeedState> {
  DiscoverRepository get _repository => ref.read(discoverRepositoryProvider);

  @override
  DiscoverFeedState build() {
    final userId = ref.watch(authProvider.select((state) => state.user?.id));
    if (userId == null) {
      return const DiscoverFeedState();
    }
    Future.microtask(load);
    return const DiscoverFeedState(isLoading: true);
  }

  bool _isStillSignedIn(String userId) {
    return ref.read(authProvider).user?.id == userId;
  }

    void _seedReactions(List<FeedItem> page) {
    ref.read(videoReactionsProvider.notifier).seed(page);
  }

  Future<void> load() async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) {
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final page = await _repository.fetchPage(
        pageSize: PaginationConstants.feedPageSize,
      );
      if (!_isStillSignedIn(userId)) {
        return;
      }
      _seedReactions(page);
      state = DiscoverFeedState(
        items: page,
        hasMore: page.length >= PaginationConstants.feedPageSize,
      );
    } on AppException catch (error) {
      if (!_isStillSignedIn(userId)) {
        return;
      }
      state = state.copyWith(isLoading: false, error: error);
    }
  }

  Future<void> refresh() async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null || state.isLoading || state.isRefreshing) {
      return;
    }

    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final page = await _repository.fetchPage(
        pageSize: PaginationConstants.feedPageSize,
      );
      if (!_isStillSignedIn(userId)) {
        return;
      }
      _seedReactions(page);
      state = DiscoverFeedState(
        items: page,
        hasMore: page.length >= PaginationConstants.feedPageSize,
      );
    } on AppException catch (error) {
      if (!_isStillSignedIn(userId)) {
        return;
      }
      state = state.copyWith(isRefreshing: false, error: error);
    }
  }

  Future<void> loadMore() async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null ||
        !state.hasMore ||
        state.items.isEmpty ||
        state.isLoading ||
        state.isRefreshing ||
        state.isLoadingMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final page = await _repository.fetchPage(
        pageSize: PaginationConstants.feedPageSize,
        cursor: state.items.last.cursor,
      );
      if (!_isStillSignedIn(userId)) {
        return;
      }
      _seedReactions(page);

      final known = state.items.map((item) => item.id).toSet();
      final fresh = page.where((item) => !known.contains(item.id)).toList();
      state = state.copyWith(
        items: [...state.items, ...fresh],
        isLoadingMore: false,
        hasMore: page.length >= PaginationConstants.feedPageSize,
      );
    } on AppException catch (error) {
      if (!_isStillSignedIn(userId)) {
        return;
      }
      state = state.copyWith(isLoadingMore: false, error: error);
    }
  }

    Future<void> retry() {
    return state.hasMore ? loadMore() : refresh();
  }
}