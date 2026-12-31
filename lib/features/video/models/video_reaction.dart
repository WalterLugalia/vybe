import '../../../core/errors/app_exception.dart';

class VideoReaction {
  const VideoReaction({
    required this.liked,
    required this.likeCount,
    this.isLikeBusy = false,
  });

  final bool liked;
  final int likeCount;
  final bool isLikeBusy;
}

class VideoReactionsState {
  const VideoReactionsState({this.reactions = const {}, this.error});

  final Map<String, VideoReaction> reactions;
  final AppException? error;

  VideoReactionsState copyWith({
    Map<String, VideoReaction>? reactions,
    AppException? error,
    bool clearError = false,
  }) {
    return VideoReactionsState(
      reactions: reactions ?? this.reactions,
      error: clearError ? null : (error ?? this.error),
    );
  }
}