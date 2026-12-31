import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/app_text_button.dart';
import '../providers/playback_coordinator.dart';
import '../providers/video_providers.dart';

class VideoPlayerWidget extends ConsumerWidget {
  const VideoPlayerWidget({
    super.key,
    required this.playbackId,
    this.autoPlay = false,
    this.fillParent = false,
    this.showProgress = true,
  });

  final String playbackId;
  final bool autoPlay;
  final bool fillParent;
  final bool showProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(videoPlayerProvider(playbackId));

    return player.when(
      loading: () => _PlayerBox(
        fill: fillParent,
        child: const Center(
          child: CircularProgressIndicator(semanticsLabel: 'Loading video'),
        ),
      ),
      error: (error, stackTrace) => _PlayerBox(
        fill: fillParent,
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
        fillParent: fillParent,
        showProgress: showProgress,
        onRetry: () => ref.invalidate(videoPlayerProvider(playbackId)),
      ),
    );
  }
}

class _PlayerBox extends StatelessWidget {
  const _PlayerBox({required this.child, this.fill = false});

  final Widget child;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final box = ColoredBox(color: AppColors.surface, child: child);
    if (fill) {
      return SizedBox.expand(child: box);
    }
    return AspectRatio(aspectRatio: 16 / 9, child: box);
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

class _PlayCircle extends StatelessWidget {
  const _PlayCircle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.2),
      ),
      child: const Icon(
        Icons.play_arrow_rounded,
        size: 56,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _PlayerSurface extends ConsumerStatefulWidget {
  const _PlayerSurface({
    super.key,
    required this.controller,
    required this.autoPlay,
    required this.fillParent,
    required this.showProgress,
    required this.onRetry,
  });

  final VideoPlayerController controller;
  final bool autoPlay;
  final bool fillParent;
  final bool showProgress;
  final VoidCallback onRetry;

  @override
  ConsumerState<_PlayerSurface> createState() => _PlayerSurfaceState();
}

class _PlayerSurfaceState extends ConsumerState<_PlayerSurface>
    with WidgetsBindingObserver {
  final Object _owner = Object();
  ValueListenable<bool>? _tickerMode;
  bool _appActive = true;
  bool _routeVisible = true;
  bool _resumeAfterInterruption = false;

  bool get _canPlay => _appActive && _routeVisible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoPlay) {
      Future.microtask(() {
        if (mounted && _canPlay) {
          _play();
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = TickerMode.getNotifier(context);
    if (identical(next, _tickerMode)) {
      return;
    }
    _tickerMode?.removeListener(_onVisibilityChanged);
    _tickerMode = next..addListener(_onVisibilityChanged);
    _routeVisible = next.value;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tickerMode?.removeListener(_onVisibilityChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _reactToVisibility();
  }

  void _onVisibilityChanged() {
    _routeVisible = _tickerMode?.value ?? true;
    _reactToVisibility();
  }

  void _reactToVisibility() {
    if (_canPlay) {
      if (_resumeAfterInterruption) {
        _resumeAfterInterruption = false;
        _play();
      }
      return;
    }
    if (widget.controller.value.isPlaying) {
      _resumeAfterInterruption = true;
      widget.controller.pause();
    }
  }

  void _play() {
    ref.read(playbackCoordinatorProvider.notifier).claim(_owner);
    widget.controller.play();
  }

  void _togglePlayback() {
    _resumeAfterInterruption = false;
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
    } else {
      _play();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Object?>(playbackCoordinatorProvider, (previous, next) {
      if (next != null &&
          !identical(next, _owner) &&
          widget.controller.value.isPlaying) {
        _resumeAfterInterruption = false;
        widget.controller.pause();
      }
    });

    final controller = widget.controller;

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        if (value.hasError) {
          return _PlayerBox(
            fill: widget.fillParent,
            child: _PlayerError(
              message: 'We couldn’t play this video.',
              onRetry: widget.onRetry,
            ),
          );
        }

        final size = value.size;
        final picture = widget.fillParent
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: size.width > 0 ? size.width : 1,
                    height: size.height > 0 ? size.height : 1,
                    child: VideoPlayer(controller),
                  ),
                ),
              )
            : VideoPlayer(controller);

        final surface = Semantics(
          button: true,
          label: value.isPlaying ? 'Pause video' : 'Play video',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _togglePlayback,
            child: Stack(
              alignment: Alignment.center,
              fit: widget.fillParent ? StackFit.expand : StackFit.loose,
              children: [
                picture,
                if (value.isBuffering)
                  const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Buffering',
                    ),
                  )
                else if (!value.isPlaying)
                  const Center(child: _PlayCircle()),
                if (widget.showProgress)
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
        );

        if (widget.fillParent) {
          return surface;
        }
        final aspectRatio = value.aspectRatio > 0 ? value.aspectRatio : 16 / 9;
        return AspectRatio(aspectRatio: aspectRatio, child: surface);
      },
    );
  }
}