import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/features/media/models/video.dart';

Map<String, dynamic> _row({
  String status = 'ready',
  String? playbackId = 'abc123',
  String? aspectRatio = '9:16',
}) {
  return {
    'id': 'video-1',
    'user_id': 'user-1',
    'status': status,
    'mux_playback_id': playbackId,
    'duration_seconds': 14.52,
    'aspect_ratio': aspectRatio,
    'error_message': null,
    'created_at': '2026-12-20T10:00:00+00:00',
  };
}

void main() {
  test('fromJson reads every column of a ready video', () {
    final video = Video.fromJson(_row());

    expect(video.id, 'video-1');
    expect(video.userId, 'user-1');
    expect(video.status, VideoStatus.ready);
    expect(video.muxPlaybackId, 'abc123');
    expect(video.durationSeconds, 14.52);
    expect(video.aspectRatio, '9:16');
    expect(video.errorMessage, isNull);
    expect(video.createdAt, DateTime.utc(2026, 12, 20, 10));
  });

  test('a duration that arrives as a whole number is accepted', () {
    final row = _row()..['duration_seconds'] = 14;

    expect(Video.fromJson(row).durationSeconds, 14.0);
  });

  test('every status in the database is understood', () {
    for (final name in [
      'draft',
      'uploading',
      'uploaded',
      'processing',
      'ready',
      'failed',
      'published',
      'deleted',
    ]) {
      expect(VideoStatus.parse(name).name, name);
    }
  });

  test('an unfamiliar status becomes unknown instead of failing', () {
    expect(VideoStatus.parse('archived'), VideoStatus.unknown);
    expect(VideoStatus.parse(null), VideoStatus.unknown);
  });

  test('only ready or published videos with a playback id are playable', () {
    expect(Video.fromJson(_row()).isPlayable, isTrue);
    expect(Video.fromJson(_row(status: 'published')).isPlayable, isTrue);
    expect(Video.fromJson(_row(playbackId: null)).isPlayable, isFalse);
    expect(Video.fromJson(_row(status: 'processing')).isPlayable, isFalse);
    expect(Video.fromJson(_row(status: 'deleted')).isPlayable, isFalse);
  });

  test('the aspect ratio text becomes a number', () {
    expect(Video.fromJson(_row(aspectRatio: '9:16')).aspectRatioValue, 0.5625);
    expect(
      Video.fromJson(_row(aspectRatio: '16:9')).aspectRatioValue,
      closeTo(1.7778, 0.0001),
    );
  });

  test('a missing or malformed aspect ratio gives no number', () {
    for (final ratio in [null, '', '916', '0:16', '9:0', 'a:b', '9:16:1']) {
      expect(Video.fromJson(_row(aspectRatio: ratio)).aspectRatioValue, isNull);
    }
  });
}