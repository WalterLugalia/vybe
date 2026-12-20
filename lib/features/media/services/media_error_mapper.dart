import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../../../core/errors/app_exception.dart';
import '../../../core/media/video_rules.dart';

AppException mapMediaError(Object error) {
  if (error is AppException) {
    return error;
  }
  if (error is supabase.FunctionException) {
    return mediaException(_failureForFunction(error), cause: error);
  }
    if (error is supabase.PostgrestException) {
    return ApiException(cause: error);
  }
  if (error is DioException) {
    if (error.type == DioExceptionType.cancel) {
      return mediaException(MediaFailure.cancelled, cause: error);
    }
    if (error.type == DioExceptionType.badResponse) {
      return mediaException(MediaFailure.uploadFailed, cause: error);
    }
    return NetworkException(cause: error);
  }
  if (error is SocketException || error is TimeoutException) {
    return NetworkException(cause: error);
  }
  return UnknownException(cause: error);
}

MediaException mediaException(MediaFailure failure, {Object? cause}) {
  return MediaException(
    failure: failure,
    message: _messageFor(failure),
    cause: cause,
  );
}

MediaFailure _failureForFunction(supabase.FunctionException error) {
  final details = error.details;
  final code = details is Map ? details['error'] : null;

  if (error.status == 401) {
    return MediaFailure.notSignedIn;
  }
  if (error.status == 403 && code == 'profile_required') {
    return MediaFailure.profileRequired;
  }
  if (error.status == 502) {
    return MediaFailure.serviceUnavailable;
  }
  return MediaFailure.unknown;
}

String _messageFor(MediaFailure failure) {
  return switch (failure) {
    MediaFailure.notSignedIn => 'Please sign in to upload a video.',
    MediaFailure.profileRequired =>
      'Finish setting up your profile before uploading.',
    MediaFailure.fileMissing =>
      'We couldn’t read that video. Please choose it again.',
    MediaFailure.fileUnsupported => 'Use an MP4 or MOV video.',
    MediaFailure.fileTooLarge =>
      'That video is too large. Choose one under ${VideoRules.maxMegabytes} MB.',
    MediaFailure.serviceUnavailable =>
      'The video service is busy. Please try again in a moment.',
    MediaFailure.uploadFailed => 'The upload failed. Please try again.',
    MediaFailure.cancelled => 'The upload was cancelled.',
    MediaFailure.playbackFailed =>
      'We couldn’t play this video. Check your connection and try again.',
    MediaFailure.unknown => 'Could not upload your video. Please try again.',
  };
}