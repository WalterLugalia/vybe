import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/video.dart';
import '../repositories/video_repository.dart';
import '../services/video_playback_service.dart';
import '../services/video_service.dart';

final videoServiceProvider = Provider<VideoService>((ref) => VideoService());

final videoRepositoryProvider = Provider<VideoRepository>((ref) {
  return VideoRepository(ref.watch(videoServiceProvider));
});

final videoPlaybackServiceProvider = Provider<VideoPlaybackService>(
  (ref) => VideoPlaybackService(),
);

final latestPlayableVideosProvider = FutureProvider.autoDispose<List<Video>>(
  (ref) async {
    final userId = ref.read(authProvider).user?.id;
    if (userId == null) {
      return const [];
    }
    return ref
        .read(videoRepositoryProvider)
        .fetchLatestPlayableVideos(userId);
  },
);

final videoPlayerProvider = FutureProvider.autoDispose
    .family<VideoPlayerController, String>((ref, playbackId) async {
  final controller =
      await ref.read(videoPlaybackServiceProvider).open(playbackId);

  if (!ref.mounted) {
    await controller.dispose();
    throw StateError('The player was no longer needed.');
  }

  ref.onDispose(controller.dispose);
  return controller;
});