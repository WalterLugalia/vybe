import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../../discover/models/feed_item.dart';
import '../models/video_reaction.dart';
import '../repositories/reaction_repository.dart';
import '../services/reaction_service.dart';

final reactionServiceProvider = Provider<ReactionService>(
  (ref) => ReactionService(),
);

final reactionRepositoryProvider = Provider<ReactionRepository>((ref) {
  return ReactionRepository(ref.watch(reactionServiceProvider));
});

final videoReactionsProvider =
    NotifierProvider<VideoReactionsNotifier, VideoReactionsState>(
  VideoReactionsNotifier.new,
);

class VideoReactionsNotifier extends Notifier<VideoReactionsState> {
  ReactionRepository get _repository => ref.read(reactionRepositoryProvider);

  @override
  VideoReactionsState build() {
    ref.watch(authProvider.select((state) => state.user?.id));
    return const VideoReactionsState();
  }

  void seed(List<FeedItem> items) {
    final next = {...state.reactions};
    for (final item in items) {
      if (next[item.id]?.isLikeBusy ?? false) {
        continue;
      }
      next[item.id] = VideoReaction(
        liked: item.likedByMe,
        likeCount: item.likeCount,
      );
    }
    state = state.copyWith(reactions: next);
  }

  Future<void> toggleLike(String videoId) async {
    final userId = ref.read(authProvider).user?.id;
    final before = state.reactions[videoId];
    if (userId == null || before == null || before.isLikeBusy) {
      return;
    }

    final wantLiked = !before.liked;
    _put(
      videoId,
      VideoReaction(
        liked: wantLiked,
        likeCount: math.max(0, before.likeCount + (wantLiked ? 1 : -1)),
        isLikeBusy: true,
      ),
    );
    state = state.copyWith(clearError: true);

    try {
      final serverCount = await _repository.setLike(
        videoId,
        liked: wantLiked,
      );
      if (ref.read(authProvider).user?.id != userId) {
        return;
      }
      _put(videoId, VideoReaction(liked: wantLiked, likeCount: serverCount));
    } on AppException catch (error) {
      if (ref.read(authProvider).user?.id != userId) {
        return;
      }
      _put(videoId, before);
      state = state.copyWith(error: error);
    }
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = state.copyWith(clearError: true);
  }

  void _put(String videoId, VideoReaction reaction) {
    state = state.copyWith(reactions: {...state.reactions, videoId: reaction});
  }
}