import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/media/playback_urls.dart';
import '../../media/widgets/video_player_widget.dart';
import '../models/feed_item.dart';

class FeedVideoPage extends StatelessWidget {
  const FeedVideoPage({
    super.key,
    required this.item,
    required this.isActive,
  });

  final FeedItem item;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: isActive
              ? VideoPlayerWidget(
                  key: ValueKey(item.id),
                  playbackId: item.playbackId,
                  autoPlay: true,
                )
              : _FeedThumbnail(
                  playbackId: item.playbackId,
                  aspectRatio: item.aspectRatioValue,
                ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(child: _FeedInfo(item: item)),
        ),
      ],
    );
  }
}

class _FeedThumbnail extends StatelessWidget {
  const _FeedThumbnail({required this.playbackId, required this.aspectRatio});

  final String playbackId;
  final double? aspectRatio;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio ?? 9 / 16,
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

class _FeedInfo extends StatelessWidget {
  const _FeedInfo({required this.item});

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
        padding: const EdgeInsets.fromLTRB(16, 48, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '@${item.username}',
              style: AppTextStyles.button.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            if (item.caption.isNotEmpty) ...[
              const SizedBox(height: 4),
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