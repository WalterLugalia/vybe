import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/media/playback_urls.dart';
import '../../media/widgets/video_player_widget.dart';
import '../models/feed_item.dart';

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
          const Align(
            alignment: Alignment(1, -0.16),
            child: Padding(
              padding: EdgeInsets.only(right: 10),
              child: IgnorePointer(
                child: ExcludeSemantics(child: _ActionRail()),
              ),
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

class _ActionRail extends StatelessWidget {
  const _ActionRail();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RailIcon(Icons.favorite_border_rounded),
        SizedBox(height: 12),
        _RailIcon(Icons.chat_bubble_outline_rounded),
        SizedBox(height: 12),
        _RailIcon(Icons.north_east_rounded),
      ],
    );
  }
}

class _RailIcon extends StatelessWidget {
  const _RailIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Icon(icon, size: 28, color: AppColors.textPrimary),
    );
  }
}