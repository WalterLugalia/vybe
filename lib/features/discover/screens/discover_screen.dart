import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../providers/discover_feed_provider.dart';
import '../providers/discover_feed_state.dart';
import '../widgets/feed_header.dart';
import '../widgets/feed_section_tabs.dart';
import '../widgets/feed_video_card.dart';
import '../../../core/errors/app_exception.dart';
import '../../video/providers/video_reactions_provider.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  static const double _refreshPullDistance = 80;

  final PageController _controller = PageController();
  int _page = 0;
  double _pull = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _page = index);

    final feed = ref.read(discoverFeedProvider);
    if (shouldLoadMore(index: index, itemCount: feed.items.length)) {
      ref.read(discoverFeedProvider.notifier).loadMore();
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (_page != 0) {
      return false;
    }

    final bouncedPast = notification is ScrollUpdateNotification &&
        notification.metrics.pixels < -_refreshPullDistance;
    if (bouncedPast) {
      _triggerRefresh();
    } else if (notification is OverscrollNotification &&
        notification.overscroll < 0 &&
        notification.dragDetails != null) {
      _pull += -notification.overscroll;
      if (_pull > _refreshPullDistance) {
        _triggerRefresh();
      }
    } else if (notification is ScrollEndNotification) {
      _pull = 0;
    }
    return false;
  }

  void _triggerRefresh() {
    _pull = 0;
    ref.read(discoverFeedProvider.notifier).refresh();
  }

  Widget _cardArea(DiscoverFeedState feed, DiscoverFeedNotifier notifier) {
    if (feed.isLoading && feed.items.isEmpty) {
      return const _CardSurface(
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Loading videos'),
        ),
      );
    }
    if (feed.hasFailed) {
      return _CardSurface(
        child: _CardMessage(
          message: feed.error!.message,
          actionLabel: 'Try again',
          onAction: notifier.load,
          isError: true,
        ),
      );
    }
    if (feed.isEmpty) {
      return _CardSurface(
        child: _CardMessage(
          message: 'No videos yet. Check back soon.',
          actionLabel: 'Refresh',
          onAction: notifier.refresh,
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: PageView.builder(
        controller: _controller,
        scrollDirection: Axis.vertical,
        onPageChanged: _onPageChanged,
        itemCount: feed.items.length + 1,
        itemBuilder: (context, index) {
          if (index == feed.items.length) {
            return _CardSurface(
              child: _TailContent(
                tail: feed.tail,
                message: feed.error?.message,
                onRetry: notifier.retry,
                onRefresh: notifier.refresh,
              ),
            );
          }
          return FeedVideoCard(
            item: feed.items[index],
            isActive: index == _page,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DiscoverFeedState>(discoverFeedProvider, (previous, next) {
      final finishedRefreshing =
          previous?.isRefreshing == true &&
          !next.isRefreshing &&
          next.error == null;
      if (finishedRefreshing) {
        if (_controller.hasClients) {
          _controller.jumpToPage(0);
        }
        setState(() => _page = 0);
      }
    });

        ref.listen<AppException?>(
      videoReactionsProvider.select((state) => state.error),
      (previous, next) {
        if (next == null) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.message)),
        );
        ref.read(videoReactionsProvider.notifier).clearError();
      },
    );

    final feed = ref.watch(discoverFeedProvider);
    final notifier = ref.read(discoverFeedProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const FeedHeader(
              title: 'For You',
              subtitle:
                  'A personalized mix of entertainment, discovery and '
                  'participation.',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.feedCardMargin,
                  14,
                  AppSpacing.feedCardMargin,
                  22,
                ),
                child: Stack(
                  children: [
                    Positioned.fill(child: _cardArea(feed, notifier)),
                    if (feed.isRefreshing)
                      const Positioned(
                        top: 0,
                        left: 24,
                        right: 24,
                        child: LinearProgressIndicator(
                          semanticsLabel: 'Refreshing videos',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const FeedSectionTabs(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _CardSurface extends StatelessWidget {
  const _CardSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.feedCardRadius),
      ),
      child: child,
    );
  }
}

class _CardMessage extends StatelessWidget {
  const _CardMessage({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.isError = false,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: isError ? AppColors.coral : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            AppTextButton(label: actionLabel, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}

class _TailContent extends StatelessWidget {
  const _TailContent({
    required this.tail,
    required this.message,
    required this.onRetry,
    required this.onRefresh,
  });

  final FeedTail tail;
  final String? message;
  final VoidCallback onRetry;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return switch (tail) {
      FeedTail.loading => const Center(
          child: CircularProgressIndicator(semanticsLabel: 'Loading more'),
        ),
      FeedTail.error => _CardMessage(
          message: message ?? 'Could not load more videos.',
          actionLabel: 'Try again',
          onAction: onRetry,
          isError: true,
        ),
      FeedTail.end => _CardMessage(
          message: 'You’re all caught up.',
          actionLabel: 'Refresh',
          onAction: onRefresh,
        ),
    };
  }
}