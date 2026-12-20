import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/app_button.dart';
import '../providers/video_providers.dart';
import '../widgets/video_player_widget.dart';

class PlaybackTestScreen extends ConsumerWidget {
  const PlaybackTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(latestPlayableVideoProvider);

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
                    semanticsLabel: 'Loading your latest video',
                  ),
                ),
                error: (error, stackTrace) => Text(
                  error is AppException
                      ? error.message
                      : 'Could not load your video.',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.coral,
                  ),
                ),
                data: (video) {
                  final playbackId = video?.muxPlaybackId;
                  if (video == null || playbackId == null) {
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
                      Text(
                        'Status: ${video.status.name}'
                        '${video.aspectRatio == null ? '' : ' · ${video.aspectRatio}'}'
                        '${video.durationSeconds == null ? '' : ' · ${video.durationSeconds!.toStringAsFixed(1)} s'}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.sizeOf(context).height * 0.6,
                          ),
                          child: VideoPlayerWidget(
                            playbackId: playbackId,
                            autoPlay: true,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
              AppButton(
                label: 'Reload my latest video',
                onPressed: () => ref.invalidate(latestPlayableVideoProvider),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}