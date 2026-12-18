import 'dart:io';

import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:vybe/core/errors/app_exception.dart';

import '../../../core/constants/network_constants.dart';
import '../../../core/media/video_rules.dart';
import '../models/video_upload_session.dart';
import 'media_error_mapper.dart';
import 'upload_cancellation.dart';

class MediaService {
  MediaService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: NetworkConstants.connectTimeout,
                receiveTimeout: NetworkConstants.receiveTimeout,
              ),
            );

  final Dio _dio;

  supabase.SupabaseClient get _client => supabase.Supabase.instance.client;

  Future<void> validateVideo(String path) {
    return _run(() async {
      final file = File(path);
      if (!await file.exists()) {
        throw mediaException(MediaFailure.fileMissing);
      }

      final problem = VideoRules.check(
        path: path,
        sizeInBytes: await file.length(),
      );
      if (problem != null) {
        throw mediaException(problem);
      }
    });
  }

  Future<VideoUploadSession> createUploadSession() {
    return _run(() async {
      final response = await _client.functions.invoke('create-video-upload');
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw mediaException(MediaFailure.unknown);
      }
      return VideoUploadSession.fromJson(data);
    });
  }

  Future<void> uploadVideo({
    required VideoUploadSession session,
    required String filePath,
    required void Function(double progress) onProgress,
    required UploadCancellation cancellation,
  }) {
    return _run(() async {
      if (cancellation.isCancelled) {
        throw mediaException(MediaFailure.cancelled);
      }

      final file = File(filePath);
      final length = await file.length();
      final contentType =
          VideoRules.contentTypeForPath(filePath) ?? 'application/octet-stream';

      await _dio.put<void>(
        session.uploadUrl,
        data: file.openRead(),
        cancelToken: cancellation.token,
        options: Options(
          headers: {
            Headers.contentLengthHeader: length,
            Headers.contentTypeHeader: contentType,
          },
        ),
        onSendProgress: (sent, total) {
          onProgress((sent / length).clamp(0.0, 1.0));
        },
      );
    });
  }

  Future<R> _run<R>(Future<R> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw mapMediaError(error);
    }
  }
}