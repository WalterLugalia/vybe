import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/features/discover/models/feed_item.dart';

Map<String, dynamic> _row({String? caption = 'Nairobi at night'}) {
  return {
    'id': 'video-1',
    'user_id': 'user-1',
    'caption': caption,
    'mux_playback_id': 'abc123',
    'duration_seconds': 14.5,
    'aspect_ratio': '9:16',
    'published_at': '2026-12-23T10:30:15.123456+00:00',
    'username': 'maya_n',
    'display_name': 'Maya N.',
    'avatar_url': 'https://example.com/maya.jpg',
  };
}

void main() {
  test('fromJson reads every column of a feed row', () {
    final item = FeedItem.fromJson(_row());

    expect(item.id, 'video-1');
    expect(item.userId, 'user-1');
    expect(item.caption, 'Nairobi at night');
    expect(item.playbackId, 'abc123');
    expect(item.durationSeconds, 14.5);
    expect(item.aspectRatio, '9:16');
    expect(item.aspectRatioValue, 0.5625);
    expect(item.username, 'maya_n');
    expect(item.displayName, 'Maya N.');
    expect(item.avatarUrl, 'https://example.com/maya.jpg');
  });

  test('fromJson accepts a row with no caption, photo or length', () {
    final row = _row(caption: null)
      ..['avatar_url'] = null
      ..['duration_seconds'] = null
      ..['aspect_ratio'] = null;

    final item = FeedItem.fromJson(row);

    expect(item.caption, '');
    expect(item.avatarUrl, isNull);
    expect(item.durationSeconds, isNull);
    expect(item.aspectRatioValue, isNull);
  });

  test('the cursor points at this item and keeps its precision', () {
    final item = FeedItem.fromJson(_row());

    expect(item.cursor.id, 'video-1');
    expect(item.cursor.publishedAt, item.publishedAt);
    expect(item.cursor.publishedAt.microsecond, 456);
  });

  test('fromJson fails on a row without a playback id', () {
    final row = _row()..remove('mux_playback_id');

    expect(() => FeedItem.fromJson(row), throwsA(isA<TypeError>()));
  });

    test('fromJson reads the like count and whether the viewer liked it', () {
    final liked = FeedItem.fromJson(
      _row()
        ..['like_count'] = 12
        ..['liked_by_me'] = true,
    );
    final plain = FeedItem.fromJson(_row());

    expect(liked.likeCount, 12);
    expect(liked.likedByMe, isTrue);
    expect(plain.likeCount, 0);
    expect(plain.likedByMe, isFalse);
  });

    test('fromJson reads whether the viewer saved the video', () {
    final saved = FeedItem.fromJson(_row()..['saved_by_me'] = true);
    final plain = FeedItem.fromJson(_row());

    expect(saved.savedByMe, isTrue);
    expect(plain.savedByMe, isFalse);
  });
}