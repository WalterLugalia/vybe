import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/features/profile/models/user_profile.dart';

void main() {
  test('fromJson reads every column of a full row', () {
    final profile = UserProfile.fromJson({
      'id': 'user-1',
      'username': 'maya_n',
      'display_name': 'Maya N.',
      'bio': 'Street fashion and good food.',
      'avatar_url': 'https://example.com/maya.jpg',
      'created_at': '2026-12-04T10:30:00+00:00',
    });

    expect(profile.id, 'user-1');
    expect(profile.username, 'maya_n');
    expect(profile.displayName, 'Maya N.');
    expect(profile.bio, 'Street fashion and good food.');
    expect(profile.avatarUrl, 'https://example.com/maya.jpg');
    expect(profile.createdAt, DateTime.utc(2026, 12, 4, 10, 30));
  });

  test('fromJson accepts a row with no photo and no bio', () {
    final profile = UserProfile.fromJson({
      'id': 'user-2',
      'username': 'kip',
      'display_name': 'Kip',
      'bio': null,
      'avatar_url': null,
      'created_at': '2026-12-04T10:30:00+00:00',
    });

    expect(profile.bio, '');
    expect(profile.avatarUrl, isNull);
  });

  test('fromJson fails on a row with a missing required column', () {
    expect(
      () => UserProfile.fromJson({
        'id': 'user-3',
        'display_name': 'No Username',
        'created_at': '2026-12-04T10:30:00+00:00',
      }),
      throwsA(isA<TypeError>()),
    );
  });

    test('fromJson reads whether interests were completed', () {
    final done = UserProfile.fromJson({
      'id': 'user-4',
      'username': 'maya_n',
      'display_name': 'Maya N.',
      'created_at': '2026-12-09T10:30:00+00:00',
      'interests_completed_at': '2026-12-09T10:35:00+00:00',
    });
    final notYet = UserProfile.fromJson({
      'id': 'user-5',
      'username': 'kip',
      'display_name': 'Kip',
      'created_at': '2026-12-09T10:30:00+00:00',
      'interests_completed_at': null,
    });

    expect(done.hasCompletedInterests, isTrue);
    expect(notYet.hasCompletedInterests, isFalse);
  });

}