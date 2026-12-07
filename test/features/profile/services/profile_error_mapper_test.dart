import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/profile/services/profile_error_mapper.dart';

Matcher _profileFailure(ProfileFailure failure) {
  return isA<ProfileException>().having((e) => e.failure, 'failure', failure);
}

void main() {
  test('a taken username maps to usernameTaken', () {
    final error = supabase.PostgrestException(
      message:
          'duplicate key value violates unique constraint '
          '"profiles_username_unique"',
      code: '23505',
    );

    expect(
      mapProfileError(error),
      _profileFailure(ProfileFailure.usernameTaken),
    );
  });

  test('another unique violation maps to ApiException', () {
    final error = supabase.PostgrestException(
      message:
          'duplicate key value violates unique constraint "profiles_pkey"',
      code: '23505',
    );

    expect(mapProfileError(error), isA<ApiException>());
  });

  test('any other database error maps to ApiException', () {
    final error = supabase.PostgrestException(message: 'boom', code: '42501');

    expect(mapProfileError(error), isA<ApiException>());
  });

  test('a storage error maps to photoUploadFailed', () {
    final error = supabase.StorageException('upload failed');

    expect(
      mapProfileError(error),
      _profileFailure(ProfileFailure.photoUploadFailed),
    );
  });

  test('a socket failure maps to NetworkException', () {
    expect(
      mapProfileError(const SocketException('no route')),
      isA<NetworkException>(),
    );
  });

  test('a timeout maps to NetworkException', () {
    expect(mapProfileError(TimeoutException('slow')), isA<NetworkException>());
  });

  test('an unexpected error maps to UnknownException', () {
    expect(mapProfileError(StateError('boom')), isA<UnknownException>());
  });

  test('an AppException is returned unchanged', () {
    const original = StorageException();

    expect(mapProfileError(original), same(original));
  });
}