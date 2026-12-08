import 'package:flutter_test/flutter_test.dart';
import 'package:vybe/core/errors/app_exception.dart';
import 'package:vybe/features/profile/models/avatar_rules.dart';

void main() {
  test('known image types have a file extension', () {
    expect(AvatarRules.extensionFor('image/jpeg'), 'jpg');
    expect(AvatarRules.extensionFor('image/png'), 'png');
    expect(AvatarRules.extensionFor('image/webp'), 'webp');
  });

  test('an unknown type has no file extension', () {
    expect(AvatarRules.extensionFor('image/gif'), isNull);
    expect(AvatarRules.extensionFor('video/mp4'), isNull);
  });

  test('a supported photo within the limit passes', () {
    expect(
      AvatarRules.check(contentType: 'image/png', sizeInBytes: 1000),
      isNull,
    );
    expect(
      AvatarRules.check(
        contentType: 'image/jpeg',
        sizeInBytes: AvatarRules.maxBytes,
      ),
      isNull,
    );
  });

  test('an unsupported type is rejected', () {
    expect(
      AvatarRules.check(contentType: 'image/gif', sizeInBytes: 1000),
      ProfileFailure.photoUnsupported,
    );
  });

  test('a photo over the limit is rejected', () {
    expect(
      AvatarRules.check(
        contentType: 'image/jpeg',
        sizeInBytes: AvatarRules.maxBytes + 1,
      ),
      ProfileFailure.photoTooLarge,
    );
  });


    test('the content type is guessed from the file ending', () {
    expect(AvatarRules.contentTypeForPath('/a/b/photo.jpg'), 'image/jpeg');
    expect(AvatarRules.contentTypeForPath('photo.JPEG'), 'image/jpeg');
    expect(AvatarRules.contentTypeForPath('photo.png'), 'image/png');
    expect(AvatarRules.contentTypeForPath('photo.webp'), 'image/webp');
    expect(AvatarRules.contentTypeForPath('photo.gif'), isNull);
    expect(AvatarRules.contentTypeForPath('photo'), isNull);
  });
}