import '../errors/app_exception.dart';

abstract final class VideoRules {
  static const int maxMegabytes = 200;
  static const int maxBytes = maxMegabytes * 1024 * 1024;

  static const Map<String, String> _contentTypes = {
    'mp4': 'video/mp4',
    'mov': 'video/quicktime',
    'm4v': 'video/x-m4v',
  };

  static String? contentTypeForPath(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1) {
      return null;
    }
    return _contentTypes[path.substring(dot + 1).toLowerCase()];
  }

  static MediaFailure? check({
    required String path,
    required int sizeInBytes,
  }) {
    if (sizeInBytes <= 0) {
      return MediaFailure.fileMissing;
    }
    if (contentTypeForPath(path) == null) {
      return MediaFailure.fileUnsupported;
    }
    if (sizeInBytes > maxBytes) {
      return MediaFailure.fileTooLarge;
    }
    return null;
  }
}