import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

/// Font weights supported by the Bengali font registry.
enum BengaliFontWeight {
  /// Thin (100).
  thin(100),

  /// Extra-light (200).
  extraLight(200),

  /// Light (300).
  light(300),

  /// Regular (400).
  regular(400),

  /// Medium (500).
  medium(500),

  /// Semi-bold (600).
  semiBold(600),

  /// Bold (700).
  bold(700),

  /// Extra-bold (800).
  extraBold(800),

  /// Black (900).
  black(900);

  const BengaliFontWeight(this.value);

  /// Numeric OpenType weight.
  final int value;
}

/// Identifies one concrete face in a Bengali font family.
class BengaliFontDescriptor {
  /// Creates an immutable font descriptor.
  const BengaliFontDescriptor({
    required this.family,
    this.weight = BengaliFontWeight.regular,
    this.italic = false,
    this.source = 'memory',
    this.faceIndex = 0,
  }) : assert(faceIndex >= 0);

  /// Human-readable family name.
  final String family;

  /// Requested font weight.
  final BengaliFontWeight weight;

  /// Whether the face is italic.
  final bool italic;

  /// Provider-specific source identifier.
  final String source;

  /// Face index inside a TrueType/OpenType collection.
  final int faceIndex;

  /// Stable cache key.
  String get cacheKey =>
      '$source::$family::${weight.value}::$italic::$faceIndex';
}

/// A validated font face ready for use by `package:pdf`.
class BengaliFont {
  /// Creates a loaded Bengali font face from a defensive copy of [bytes].
  factory BengaliFont({
    required BengaliFontDescriptor descriptor,
    required Uint8List bytes,
  }) {
    final copiedBytes = Uint8List.fromList(bytes);
    return BengaliFont._(
      descriptor: descriptor,
      bytes: copiedBytes,
      pdfFont: pw.Font.ttf(copiedBytes.buffer.asByteData()),
    );
  }

  BengaliFont._({
    required this.descriptor,
    required this.bytes,
    required this.pdfFont,
  });

  /// Metadata describing the font face.
  final BengaliFontDescriptor descriptor;

  /// A defensive copy of the original font bytes.
  final Uint8List bytes;

  /// Parsed font object used by `package:pdf`.
  final pw.Font pdfFont;
}

/// Thrown when a font provider cannot return a usable TTF/OTF face.
class BengaliFontException implements Exception {
  /// Creates a font-loading exception.
  const BengaliFontException(this.message, {this.cause});

  /// Actionable failure description.
  final String message;

  /// Optional underlying exception.
  final Object? cause;

  @override
  String toString() => 'BengaliFontException: $message';
}
