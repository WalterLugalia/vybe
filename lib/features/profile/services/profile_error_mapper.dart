import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../core/errors/app_exception.dart';

AppException mapProfileError(Object error) {
  if (error is AppException) {
    return error;
  }
  if (error is supabase.PostgrestException) {
    if (error.code == '23505' && _mentions(error, 'profiles_username_unique')) {
      return profileException(ProfileFailure.usernameTaken, cause: error);
    }
    return ApiException(cause: error);
  }
  if (error is supabase.StorageException) {
    return profileException(ProfileFailure.photoUploadFailed, cause: error);
  }
  if (error is SocketException || error is TimeoutException) {
    return NetworkException(cause: error);
  }
  return UnknownException(cause: error);
}

ProfileException profileException(ProfileFailure failure, {Object? cause}) {
  return ProfileException(
    failure: failure,
    message: _messageFor(failure),
    cause: cause,
  );
}

bool _mentions(supabase.PostgrestException error, String text) {
  final haystack = '${error.message} ${error.details}'.toLowerCase();
  return haystack.contains(text);
}

String _messageFor(ProfileFailure failure) {
  return switch (failure) {
    ProfileFailure.usernameTaken => 'That username is already taken.',
    ProfileFailure.photoTooLarge =>
      'That photo is too large. Choose one under 2 MB.',
    ProfileFailure.photoUnsupported => 'Use a JPG, PNG or WebP photo.',
    ProfileFailure.photoUploadFailed =>
      'Could not upload your photo. Please try again.',
    ProfileFailure.unknown => 'Could not save your profile. Please try again.',
  };
}