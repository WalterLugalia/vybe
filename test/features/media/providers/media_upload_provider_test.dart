import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/media/models/video_upload_session.dart';
import 'package:vybe/features/media/providers/media_upload_provider.dart';
import 'package:vybe/features/media/providers/upload_state.dart';
import 'package:vybe/features/media/repositories/media_repository.dart';
import 'package:vybe/features/media/services/upload_cancellation.dart';

final _session = VideoUploadSession(
  videoId: 'video-1',
  uploadSessionId: 'session-1',
  uploadUrl: 'https://upload.example.com/abc',
  expiresAt: DateTime.utc(2026, 12, 18, 12),
);

class _FakeMediaRepository implements MediaRepository {
  Object? validateFailure;
  Object? sessionFailure;
  Object? uploadFailure;
  Completer<void>? uploadGate;
  List<double> progressSteps = const [0.5];
  int sessionRequests = 0;
  UploadCancellation? lastCancellation;

  @override
  Future<void> validateVideo(String path) async {
    final error = validateFailure;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<VideoUploadSession> createUploadSession() async {
    sessionRequests++;
    final error = sessionFailure;
    if (error != null) {
      throw error;
    }
    return _session;
  }

  @override
  Future<void> uploadVideo({
    required VideoUploadSession session,
    required String filePath,
    required void Function(double progress) onProgress,
    required UploadCancellation cancellation,
  }) async {
    lastCancellation = cancellation;
    for (final step in progressSteps) {
      onProgress(step);
    }
    await uploadGate?.future;
    final error = uploadFailure;
    if (error != null) {
      throw error;
    }
  }
}

ProviderContainer _containerFor(_FakeMediaRepository fake) {
  final container = ProviderContainer(
    overrides: [mediaRepositoryProvider.overrideWithValue(fake)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('a successful upload ends completed with the video id', () async {
    final container = _containerFor(_FakeMediaRepository());
    final phases = <UploadPhase>[];
    container.listen(
      mediaUploadProvider,
      (previous, next) => phases.add(next.phase),
    );

    await container.read(mediaUploadProvider.notifier).start('clip.mp4');

    final state = container.read(mediaUploadProvider);
    expect(state.phase, UploadPhase.completed);
    expect(state.videoId, 'video-1');
    expect(state.progress, 1);
    expect(state.error, isNull);
    expect(phases.first, UploadPhase.creatingSession);
    expect(phases, contains(UploadPhase.uploading));
  });

  test('progress updates are throttled to steps of one percent', () async {
    final fake = _FakeMediaRepository()
      ..progressSteps = [0.001, 0.004, 0.02, 0.025, 0.5, 1.0];
    final container = _containerFor(fake);
    final seen = <double>[];
    container.listen(
      mediaUploadProvider,
      (previous, next) => seen.add(next.progress),
    );

    await container.read(mediaUploadProvider.notifier).start('clip.mp4');

    expect(seen.where((p) => p > 0 && p < 1), [0.02, 0.5]);
    expect(container.read(mediaUploadProvider).progress, 1);
  });

  test('a video that fails the checks fails before any session is created',
      () async {
    final fake = _FakeMediaRepository()
      ..validateFailure = const MediaException(
        failure: MediaFailure.fileTooLarge,
        message: 'That video is too large.',
      );
    final container = _containerFor(fake);

    await container.read(mediaUploadProvider.notifier).start('clip.mp4');

    final state = container.read(mediaUploadProvider);
    expect(state.phase, UploadPhase.failed);
    expect(
      state.error,
      isA<MediaException>().having(
        (e) => e.failure,
        'failure',
        MediaFailure.fileTooLarge,
      ),
    );
    expect(fake.sessionRequests, 0);
  });

  test('a refused upload session fails without uploading', () async {
    final fake = _FakeMediaRepository()
      ..sessionFailure = const MediaException(
        failure: MediaFailure.profileRequired,
        message: 'Finish setting up your profile before uploading.',
      );
    final container = _containerFor(fake);

    await container.read(mediaUploadProvider.notifier).start('clip.mp4');

    final state = container.read(mediaUploadProvider);
    expect(state.phase, UploadPhase.failed);
    expect(state.error, isA<MediaException>());
    expect(fake.lastCancellation, isNull);
  });

  test('a failed transfer stores the error and keeps the video id', () async {
    final fake = _FakeMediaRepository()..uploadFailure = const NetworkException();
    final container = _containerFor(fake);

    await container.read(mediaUploadProvider.notifier).start('clip.mp4');

    final state = container.read(mediaUploadProvider);
    expect(state.phase, UploadPhase.failed);
    expect(state.error, isA<NetworkException>());
    expect(state.videoId, 'video-1');
    expect(state.filePath, 'clip.mp4');
  });

  test('cancelling stops the upload and the cancelled state sticks', () async {
    final fake = _FakeMediaRepository()..uploadGate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(mediaUploadProvider.notifier);

    final running = notifier.start('clip.mp4');
    await pumpEventQueue();
    expect(container.read(mediaUploadProvider).phase, UploadPhase.uploading);

    notifier.cancel();
    fake
      ..uploadFailure = const MediaException(
        failure: MediaFailure.cancelled,
        message: 'The upload was cancelled.',
      )
      ..uploadGate!.complete();
    await running;

    final state = container.read(mediaUploadProvider);
    expect(state.phase, UploadPhase.cancelled);
    expect(state.error, isNull);
    expect(fake.lastCancellation!.isCancelled, isTrue);
  });

  test('a second start is ignored while an upload is running', () async {
    final fake = _FakeMediaRepository()..uploadGate = Completer<void>();
    final container = _containerFor(fake);
    final notifier = container.read(mediaUploadProvider.notifier);

    final first = notifier.start('one.mp4');
    await pumpEventQueue();
    final second = notifier.start('two.mp4');
    fake.uploadGate!.complete();
    await first;
    await second;

    expect(fake.sessionRequests, 1);
    expect(container.read(mediaUploadProvider).filePath, 'one.mp4');
  });

  test('an upload can be retried after a failure', () async {
    final fake = _FakeMediaRepository()..uploadFailure = const NetworkException();
    final container = _containerFor(fake);
    final notifier = container.read(mediaUploadProvider.notifier);

    await notifier.start('clip.mp4');
    expect(container.read(mediaUploadProvider).phase, UploadPhase.failed);

    fake.uploadFailure = null;
    await notifier.start('clip.mp4');

    expect(container.read(mediaUploadProvider).phase, UploadPhase.completed);
    expect(fake.sessionRequests, 2);
  });

  test('reset returns to the start unless an upload is running', () async {
    final fake = _FakeMediaRepository()..uploadFailure = const NetworkException();
    final container = _containerFor(fake);
    final notifier = container.read(mediaUploadProvider.notifier);
    await notifier.start('clip.mp4');

    notifier.reset();

    final state = container.read(mediaUploadProvider);
    expect(state.phase, UploadPhase.initial);
    expect(state.filePath, isNull);
  });
}