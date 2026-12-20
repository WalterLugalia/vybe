import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../providers/video_providers.dart';

class VideoPlayerWidget extends ConsumerWidget {
  const VideoPlayerWidget({
    super.key,
    required this.playbackId,
    this.autoPlay = false,
  });

  final String playbackId;
  final bool autoPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(videoPlayerProvider(playbackId));

    return player.when(
      loading: () => const _PlayerBox(
        child: Center(
          child: CircularProgressIndicator(semanticsLabel: 'Loading video'),
        ),
      ),
      error: (error, stackTrace) => _PlayerBox(
        child: _PlayerError(
          message: error is AppException
              ? error.message
              : 'We couldn’t play this video.',
          onRetry: () => ref.invalidate(videoPlayerProvider(playbackId)),
        ),
      ),
      data: (controller) => _PlayerSurface(
        key: ValueKey(controller),
        controller: controller,
        autoPlay: autoPlay,
        onRetry: () => ref.invalidate(videoPlayerProvider(playbackId)),
      ),
    );
  }
}

class _PlayerBox extends StatelessWidget {
  const _PlayerBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(color: AppColors.surface, child: child),
    );
  }
}

class _PlayerError extends StatelessWidget {
  const _PlayerError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(color: AppColors.coral),
            ),
          ),
          const SizedBox(height: 8),
          AppTextButton(label: 'Try again', onPressed: onRetry),
        ],
      ),
    );
  }
}

class _PlayerSurface extends StatefulWidget {
  const _PlayerSurface({
    super.key,
    required this.controller,
    required this.autoPlay,
    required this.onRetry,
  });

  final VideoPlayerController controller;
  final bool autoPlay;
  final VoidCallback onRetry;

  @override
  State<_PlayerSurface> createState() => _PlayerSurfaceState();
}

class _PlayerSurfaceState extends State<_PlayerSurface> {
  @override
  void initState() {
    super.initState();
    if (widget.autoPlay) {
      widget.controller.play();
    }
  }

  void _togglePlayback() {
    final controller = widget.controller;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        if (value.hasError) {
          return _PlayerBox(
            child: _PlayerError(
              message: 'We couldn’t play this video.',
              onRetry: widget.onRetry,
            ),
          );
        }

        final aspectRatio = value.aspectRatio > 0 ? value.aspectRatio : 16 / 9;

        return AspectRatio(
          aspectRatio: aspectRatio,
          child: Semantics(
            button: true,
            label: value.isPlaying ? 'Pause video' : 'Play video',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _togglePlayback,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VideoPlayer(controller),
                  if (value.isBuffering)
                    const CircularProgressIndicator(
                      semanticsLabel: 'Buffering',
                    )
                  else if (!value.isPlaying)
                    const Icon(
                      Icons.play_arrow_rounded,
                      size: 72,
                      color: AppColors.textPrimary,
                    ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: VideoProgressIndicator(
                      controller,
                      allowScrubbing: true,
                      padding: const EdgeInsets.only(top: 8),
                      colors: const VideoProgressColors(
                        playedColor: AppColors.primary,
                        bufferedColor: AppColors.textSecondary,
                        backgroundColor: AppColors.surfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}