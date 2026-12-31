double? parseAspectRatio(String? text) {
  if (text == null) {
    return null;
  }

  final parts = text.split(':');
  if (parts.length != 2) {
    return null;
  }

  final width = double.tryParse(parts[0]);
  final height = double.tryParse(parts[1]);
  if (width == null || height == null || width <= 0 || height <= 0) {
    return null;
  }
  return width / height;
}