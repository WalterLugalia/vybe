import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/core/media/video_rules.dart';

void main() {
  test('the content type is guessed from the file ending', () {
    expect(VideoRules.contentTypeForPath('/a/clip.mp4'), 'video/mp4');
    expect(VideoRules.contentTypeForPath('clip.MOV'), 'video/quicktime');
    expect(VideoRules.contentTypeForPath('clip.m4v'), 'video/x-m4v');
    expect(VideoRules.contentTypeForPath('clip.avi'), isNull);
    expect(VideoRules.contentTypeForPath('clip'), isNull);
  });

  test('a supported video within the limit passes', () {
    expect(VideoRules.check(path: 'clip.mp4', sizeInBytes: 1000), isNull);
    expect(
      VideoRules.check(path: 'clip.mov', sizeInBytes: VideoRules.maxBytes),
      isNull,
    );
  });

  test('an empty file is reported as missing', () {
    expect(
      VideoRules.check(path: 'clip.mp4', sizeInBytes: 0),
      MediaFailure.fileMissing,
    );
  });

  test('an unsupported type is rejected', () {
    expect(
      VideoRules.check(path: 'clip.avi', sizeInBytes: 1000),
      MediaFailure.fileUnsupported,
    );
  });

  test('a video over the limit is rejected', () {
    expect(
      VideoRules.check(
        path: 'clip.mp4',
        sizeInBytes: VideoRules.maxBytes + 1,
      ),
      MediaFailure.fileTooLarge,
    );
  });
}