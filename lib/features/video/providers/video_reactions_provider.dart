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

  bool _isSignedIn(String userId) {
    return ref.read(authProvider).user?.id == userId;
  }

  void seed(List<FeedItem> items) {
    final next = {...state.reactions};
    for (final item in items) {
      final current = next[item.id];
      final likeBusy = current?.isLikeBusy ?? false;
      final saveBusy = current?.isSaveBusy ?? false;
      next[item.id] = VideoReaction(
        liked: likeBusy ? current!.liked : item.likedByMe,
        likeCount: likeBusy ? current!.likeCount : item.likeCount,
        isLikeBusy: likeBusy,
        saved: saveBusy ? current!.saved : item.savedByMe,
        isSaveBusy: saveBusy,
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
    _update(
      videoId,
      (current) => current.copyWith(
        liked: wantLiked,
        likeCount: math.max(0, current.likeCount + (wantLiked ? 1 : -1)),
        isLikeBusy: true,
      ),
    );
    state = state.copyWith(clearError: true);

    try {
      final serverCount = await _repository.setLike(
        videoId,
        liked: wantLiked,
      );
      if (!_isSignedIn(userId)) {
        return;
      }
      _update(
        videoId,
        (current) => current.copyWith(
          liked: wantLiked,
          likeCount: serverCount,
          isLikeBusy: false,
        ),
      );
    } on AppException catch (error) {
      if (!_isSignedIn(userId)) {
        return;
      }
      _update(
        videoId,
        (current) => current.copyWith(
          liked: before.liked,
          likeCount: before.likeCount,
          isLikeBusy: false,
        ),
      );
      state = state.copyWith(error: error);
    }
  }

  Future<void> toggleSave(String videoId) async {
    final userId = ref.read(authProvider).user?.id;
    final before = state.reactions[videoId];
    if (userId == null || before == null || before.isSaveBusy) {
      return;
    }

    final wantSaved = !before.saved;
    _update(
      videoId,
      (current) => current.copyWith(saved: wantSaved, isSaveBusy: true),
    );
    state = state.copyWith(clearError: true);

    try {
      final serverSaved = await _repository.setSave(
        videoId,
        saved: wantSaved,
      );
      if (!_isSignedIn(userId)) {
        return;
      }
      _update(
        videoId,
        (current) => current.copyWith(saved: serverSaved, isSaveBusy: false),
      );
    } on AppException catch (error) {
      if (!_isSignedIn(userId)) {
        return;
      }
      _update(
        videoId,
        (current) =>
            current.copyWith(saved: before.saved, isSaveBusy: false),
      );
      state = state.copyWith(error: error);
    }
  }

  void clearError() {
    if (state.error == null) {
      return;
    }
    state = state.copyWith(clearError: true);
  }

  void _update(
    String videoId,
    VideoReaction Function(VideoReaction current) change,
  ) {
    final current = state.reactions[videoId];
    if (current == null) {
      return;
    }
    state = state.copyWith(
      reactions: {...state.reactions, videoId: change(current)},
    );
  }
}