import '../../../core/errors/app_exception.dart';

class VideoReaction {
  const VideoReaction({
    required this.liked,
    required this.likeCount,
    this.saved = false,
    this.isLikeBusy = false,
    this.isSaveBusy = false,
  });

  final bool liked;
  final int likeCount;
  final bool saved;
  final bool isLikeBusy;
  final bool isSaveBusy;

  VideoReaction copyWith({
    bool? liked,
    int? likeCount,
    bool? saved,
    bool? isLikeBusy,
    bool? isSaveBusy,
  }) {
    return VideoReaction(
      liked: liked ?? this.liked,
      likeCount: likeCount ?? this.likeCount,
      saved: saved ?? this.saved,
      isLikeBusy: isLikeBusy ?? this.isLikeBusy,
      isSaveBusy: isSaveBusy ?? this.isSaveBusy,
    );
  }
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