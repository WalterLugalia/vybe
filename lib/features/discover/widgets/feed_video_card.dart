import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/media/playback_urls.dart';
import '../../media/widgets/video_player_widget.dart';
import '../models/feed_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/count_format.dart';
import '../../video/models/video_reaction.dart';
import '../../video/providers/video_reactions_provider.dart';

class FeedVideoCard extends StatelessWidget {
  const FeedVideoCard({
    super.key,
    required this.item,
    required this.isActive,
  });

  final FeedItem item;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.feedCardRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isActive)
            VideoPlayerWidget(
              key: ValueKey(item.id),
              playbackId: item.playbackId,
              autoPlay: true,
              fillParent: true,
              showProgress: false,
            )
          else
            _CardThumbnail(playbackId: item.playbackId),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(child: _CardInfo(item: item)),
          ),
          Align(
            alignment: const Alignment(1, -0.16),
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: _ActionRail(item: item),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardThumbnail extends StatelessWidget {
  const _CardThumbnail({required this.playbackId});

  final String playbackId;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: CachedNetworkImage(
        imageUrl: PlaybackUrls.thumbnail(playbackId).toString(),
        fit: BoxFit.cover,
        placeholder: (context, url) => const ColoredBox(
          color: AppColors.surface,
        ),
        errorWidget: (context, url, error) => const ColoredBox(
          color: AppColors.surface,
        ),
      ),
    );
  }
}

class _CardInfo extends StatelessWidget {
  const _CardInfo({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xB3000000)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 72, 70, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '@${item.username}',
              style: AppTextStyles.button.copyWith(
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
            if (item.caption.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionRail extends ConsumerWidget {
  const _ActionRail({required this.item});

  final FeedItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reaction = ref.watch(
          videoReactionsProvider.select((state) => state.reactions[item.id]),
        ) ??
        // VideoReaction(liked: item.likedByMe, likeCount: item.likeCount);
        VideoReaction(
          liked: item.likedByMe,
          likeCount: item.likeCount,
          saved: item.savedByMe,
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LikeButton(
          reaction: reaction,
          onTap: () =>
              ref.read(videoReactionsProvider.notifier).toggleLike(item.id),
        ),
        const SizedBox(height: 12),
        const _InactiveRailIcon(Icons.chat_bubble_outline_rounded),
        const SizedBox(height: 12),
        // const _InactiveRailIcon(Icons.bookmark_border_rounded),
         _SaveButton(
          saved: reaction.saved,
          onTap: () =>
              ref.read(videoReactionsProvider.notifier).toggleSave(item.id),
        ),
        const SizedBox(height: 12),
        const _InactiveRailIcon(Icons.north_east_rounded),
      ],
    );
  }
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.reaction, required this.onTap});

  final VideoReaction reaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final liked = reaction.liked;
    final count = reaction.likeCount;

    return Semantics(
      button: true,
      toggled: liked,
      label: liked ? 'Unlike this video' : 'Like this video',
      value: count > 0 ? '$count likes' : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 44,
                child: Icon(
                  liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 28,
                  color: liked ? AppColors.coral : AppColors.textPrimary,
                ),
              ),
              if (count > 0)
                Text(
                  formatCount(count),
                  maxLines: 1,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InactiveRailIcon extends StatelessWidget {
  const _InactiveRailIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 28, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}


class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.saved, required this.onTap});

  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: saved,
      label: saved ? 'Remove from saved videos' : 'Save this video',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            size: 28,
            color: saved ? AppColors.navActive : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}