import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/media/services/media_error_mapper.dart';

Matcher _mediaFailure(MediaFailure failure) {
  return isA<MediaException>().having((e) => e.failure, 'failure', failure);
}

DioException _dioError(DioExceptionType type) {
  return DioException(requestOptions: RequestOptions(path: ''), type: type);
}

void main() {
  test('a 401 from the function maps to notSignedIn', () {
    final error = supabase.FunctionException(status: 401);

    expect(mapMediaError(error), _mediaFailure(MediaFailure.notSignedIn));
  });

  test('a 403 profile_required maps to profileRequired', () {
    final error = supabase.FunctionException(
      status: 403,
      details: {'error': 'profile_required'},
    );

    expect(mapMediaError(error), _mediaFailure(MediaFailure.profileRequired));
  });

  test('a 502 from the function maps to serviceUnavailable', () {
    final error = supabase.FunctionException(status: 502);

    expect(
      mapMediaError(error),
      _mediaFailure(MediaFailure.serviceUnavailable),
    );
  });

  test('any other function failure maps to unknown', () {
    final error = supabase.FunctionException(status: 500);

    expect(mapMediaError(error), _mediaFailure(MediaFailure.unknown));
  });

  test('a cancelled upload maps to cancelled', () {
    expect(
      mapMediaError(_dioError(DioExceptionType.cancel)),
      _mediaFailure(MediaFailure.cancelled),
    );
  });

  test('a rejected upload maps to uploadFailed', () {
    expect(
      mapMediaError(_dioError(DioExceptionType.badResponse)),
      _mediaFailure(MediaFailure.uploadFailed),
    );
  });

  test('a lost connection during upload maps to NetworkException', () {
    expect(
      mapMediaError(_dioError(DioExceptionType.connectionError)),
      isA<NetworkException>(),
    );
  });

  test('a socket failure and a timeout map to NetworkException', () {
    expect(
      mapMediaError(const SocketException('no route')),
      isA<NetworkException>(),
    );
    expect(mapMediaError(TimeoutException('slow')), isA<NetworkException>());
  });

  test('an unexpected error maps to UnknownException', () {
    expect(mapMediaError(StateError('boom')), isA<UnknownException>());
  });

  test('an AppException is returned unchanged', () {
    const original = StorageException();

    expect(mapMediaError(original), same(original));
  });
    test('a database error maps to ApiException', () {
    final error = supabase.PostgrestException(message: 'boom', code: '42501');

    expect(mapMediaError(error), isA<ApiException>());
  });
}