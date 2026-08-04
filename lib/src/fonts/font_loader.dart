import 'dart:typed_data';

import 'bengali_font.dart';

/// Loads raw TTF or OpenType font bytes for one descriptor.
abstract interface class BengaliFontLoader {
  /// Loads a font face.
  Future<Uint8List> load(BengaliFontDescriptor descriptor);
}

/// Performs lightweight validation before handing data to `package:pdf`.
void validateFontBytes(Uint8List bytes) {
  if (bytes.length < 12) {
    throw const BengaliFontException('Font data is empty or truncated.');
  }

  final tag = String.fromCharCodes(bytes.take(4));
  final isTrueType =
      bytes[0] == 0 && bytes[1] == 1 && bytes[2] == 0 && bytes[3] == 0;
  const supportedTags = {'OTTO', 'true', 'typ1'};
  if (!isTrueType && !supportedTags.contains(tag)) {
    throw BengaliFontException(
      'Unsupported font signature ${bytes.take(4).toList()}. Expected TTF or OTF data.',
    );
  }
}
