import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../models/video.dart';
import '../providers/video_providers.dart';
import '../widgets/video_player_widget.dart';

class PlaybackTestScreen extends ConsumerWidget {
  const PlaybackTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(latestPlayableVideosProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 64),
              Text(
                'Playback test',
                style: AppTextStyles.headline.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Temporary screen. It is removed when the Discover feed is '
                'built.',
                style: AppTextStyles.tagline.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              latest.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading your latest videos',
                  ),
                ),
                error: (error, stackTrace) => Text(
                  error is AppException
                      ? error.message
                      : 'Could not load your videos.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.coral,
                  ),
                ),
                data: (videos) {
                  if (videos.isEmpty) {
                    return Text(
                      'No ready video yet. Upload one first and wait until it '
                      'is ready.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < videos.length; i++)
                        _VideoCard(video: videos[i], autoPlay: i == 0),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Reload my latest videos',
                onPressed: () => ref.invalidate(latestPlayableVideosProvider),
              ),
              Center(
                child: AppTextButton(
                  label: 'Open the upload test',
                  onPressed: () => context.pushNamed(RouteNames.uploadTest),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.video, required this.autoPlay});

  final Video video;
  final bool autoPlay;

  @override
  Widget build(BuildContext context) {
    final playbackId = video.muxPlaybackId;
    if (playbackId == null) {
      return const SizedBox.shrink();
    }

    final shape = video.aspectRatio == null ? '' : ' · ${video.aspectRatio}';
    final length = video.durationSeconds == null
        ? ''
        : ' · ${video.durationSeconds!.toStringAsFixed(1)} s';

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status: ${video.status.name}$shape$length',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
              child: VideoPlayerWidget(
                playbackId: playbackId,
                autoPlay: autoPlay,
              ),
            ),
          ),
        ],
      ),
    );
  }
}