import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/features/media/models/video_upload_session.dart';

void main() {
  test('fromJson reads the answer of the upload function', () {
    final session = VideoUploadSession.fromJson({
      'videoId': 'video-1',
      'uploadSessionId': 'session-1',
      'uploadUrl': 'https://upload.example.com/abc',
      'expiresAt': '2026-12-18T10:30:00.000Z',
    });

    expect(session.videoId, 'video-1');
    expect(session.uploadSessionId, 'session-1');
    expect(session.uploadUrl, 'https://upload.example.com/abc');
    expect(session.expiresAt, DateTime.utc(2026, 12, 18, 10, 30));
  });

  test('fromJson fails on an answer with a missing value', () {
    expect(
      () => VideoUploadSession.fromJson({'videoId': 'video-1'}),
      throwsA(isA<TypeError>()),
    );
  });
}