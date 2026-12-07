import '../../../core/errors/app_exception.dart';

abstract final class AvatarRules {
  static const int maxBytes = 2 * 1024 * 1024;

  static const Map<String, String> _extensions = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  static String? extensionFor(String contentType) => _extensions[contentType];

  static ProfileFailure? check({
    required String contentType,
    required int sizeInBytes,
  }) {
    if (extensionFor(contentType) == null) {
      return ProfileFailure.photoUnsupported;
    }
    if (sizeInBytes > maxBytes) {
      return ProfileFailure.photoTooLarge;
    }
    return null;
  }
}