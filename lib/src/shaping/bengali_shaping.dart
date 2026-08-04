import 'dart:convert';

import '../fonts/bengali_font.dart';

/// The resolved writing direction of a shaped text run.
enum BengaliTextDirection {
  /// Left-to-right text.
  leftToRight,

  /// Right-to-left text.
  rightToLeft,
}

/// One OpenType feature supplied to the shaping engine.
class BengaliShapingFeature {
  /// Creates an OpenType shaping feature.
  const BengaliShapingFeature(
    this.tag, {
    this.value = 1,
    this.start = 0,
    this.end,
  }) : assert(tag.length == 4, 'OpenType feature tags contain four characters'),
       assert(start >= 0),
       assert(end == null || end >= start);

  /// Four-character OpenType tag, for example `liga` or `kern`.
  final String tag;

  /// Feature value. Zero disables the feature.
  final int value;

  /// Inclusive UTF-8 byte offset at which this feature starts.
  final int start;

  /// Exclusive UTF-8 byte offset at which this feature ends.
  final int? end;
}

/// Parameters for shaping one directionally uniform text run.
class BengaliShapingRequest {
  /// Creates a shaping request.
  const BengaliShapingRequest({
    required this.text,
    required this.font,
    this.direction = BengaliTextDirection.leftToRight,
    this.script = 'Beng',
    this.language = 'bn',
    this.features = const <BengaliShapingFeature>[],
  });

  /// Original Unicode source text. It must never be destructively rewritten.
  final String text;

  /// Exact font face used by both HarfBuzz and PDF embedding.
  final BengaliFont font;

  /// Direction of this itemized run.
  final BengaliTextDirection direction;

  /// ISO 15924 script tag.
  final String script;

  /// BCP 47 language tag.
  final String language;

  /// Optional OpenType feature overrides.
  final List<BengaliShapingFeature> features;
}

/// One glyph and its HarfBuzz positioning values in font design units.
class BengaliShapedGlyph {
  /// Creates a shaped glyph.
  const BengaliShapedGlyph({
    required this.glyphId,
    required this.cluster,
    required this.xAdvance,
    required this.yAdvance,
    required this.xOffset,
    required this.yOffset,
  }) : assert(glyphId >= 0),
       assert(cluster >= 0);

  /// Glyph index in the original font after GSUB substitution.
  final int glyphId;

  /// UTF-8 byte offset of the source cluster containing this glyph.
  final int cluster;

  /// Horizontal pen advance in font design units.
  final double xAdvance;

  /// Vertical pen advance in font design units.
  final double yAdvance;

  /// Horizontal placement offset in font design units.
  final double xOffset;

  /// Vertical placement offset in font design units.
  final double yOffset;
}

/// A source Unicode cluster represented by one or more shaped glyphs.
class BengaliShapedCluster {
  /// Creates a shaped cluster.
  BengaliShapedCluster({
    required this.sourceStart,
    required this.sourceEnd,
    required Iterable<BengaliShapedGlyph> glyphs,
  }) : assert(sourceStart >= 0),
       assert(sourceEnd >= sourceStart),
       glyphs = List<BengaliShapedGlyph>.unmodifiable(glyphs);

  /// UTF-16 source offset at the start of the cluster.
  final int sourceStart;

  /// UTF-16 source offset immediately after the cluster.
  final int sourceEnd;

  /// Glyphs that visually represent this cluster.
  final List<BengaliShapedGlyph> glyphs;
}

/// An immutable HarfBuzz-shaped run retaining exact source Unicode.
class BengaliShapedRun {
  /// Creates and validates a shaped run.
  BengaliShapedRun({
    required this.sourceText,
    required this.direction,
    required this.unitsPerEm,
    required Iterable<BengaliShapedGlyph> glyphs,
  }) : assert(unitsPerEm > 0),
       glyphs = List<BengaliShapedGlyph>.unmodifiable(glyphs) {
    final byteLength = utf8.encode(sourceText).length;
    for (final glyph in this.glyphs) {
      if (glyph.cluster > byteLength) {
        throw ArgumentError.value(
          glyph.cluster,
          'glyphs',
          'cluster must be a UTF-8 byte offset inside sourceText',
        );
      }
    }
  }

  /// Original Unicode source for search, selection, and extraction.
  final String sourceText;

  /// Resolved run direction.
  final BengaliTextDirection direction;

  /// Font design units per em used by every glyph position.
  final int unitsPerEm;

  /// Shaped glyphs in visual order.
  final List<BengaliShapedGlyph> glyphs;

  /// Total horizontal advance in font design units.
  double get xAdvance => glyphs.fold<double>(
    0,
    (double total, BengaliShapedGlyph glyph) => total + glyph.xAdvance,
  );

  /// Converts HarfBuzz UTF-8 cluster offsets into source Unicode clusters.
  ///
  /// A cluster can contain multiple code points (for example `ক্ষ`) and can
  /// produce one ligature glyph or multiple positioned glyphs. The returned
  /// ranges are safe line-breaking boundaries.
  List<BengaliShapedCluster> get clusters {
    if (glyphs.isEmpty) {
      return const <BengaliShapedCluster>[];
    }

    final byteOffsets = <int>{0, utf8.encode(sourceText).length};
    for (final glyph in glyphs) {
      byteOffsets.add(glyph.cluster);
    }
    final sortedOffsets = byteOffsets.toList()..sort();
    final utf16Offsets = _utf8ToUtf16Offsets(sourceText, sortedOffsets);
    final clusterGlyphs = <int, List<BengaliShapedGlyph>>{};
    for (final glyph in glyphs) {
      clusterGlyphs.putIfAbsent(glyph.cluster, () => []).add(glyph);
    }

    final result = <BengaliShapedCluster>[];
    for (var index = 0; index < sortedOffsets.length - 1; index++) {
      final byteStart = sortedOffsets[index];
      final members = clusterGlyphs[byteStart];
      if (members == null || members.isEmpty) {
        continue;
      }
      result.add(
        BengaliShapedCluster(
          sourceStart: utf16Offsets[byteStart]!,
          sourceEnd: utf16Offsets[sortedOffsets[index + 1]]!,
          glyphs: members,
        ),
      );
    }
    return List<BengaliShapedCluster>.unmodifiable(result);
  }

  static Map<int, int> _utf8ToUtf16Offsets(
    String text,
    List<int> requestedByteOffsets,
  ) {
    final requested = requestedByteOffsets.toSet();
    final result = <int, int>{};
    var byteOffset = 0;
    var utf16Offset = 0;
    if (requested.contains(0)) {
      result[0] = 0;
    }

    for (final rune in text.runes) {
      byteOffset += utf8.encode(String.fromCharCode(rune)).length;
      utf16Offset += rune > 0xffff ? 2 : 1;
      if (requested.contains(byteOffset)) {
        result[byteOffset] = utf16Offset;
      }
    }

    final missing = requested.difference(result.keys.toSet());
    if (missing.isNotEmpty) {
      throw ArgumentError.value(
        missing,
        'glyphs',
        'cluster offsets must fall on UTF-8 code-point boundaries',
      );
    }
    return result;
  }
}

/// Backend-neutral contract implemented by native and WebAssembly HarfBuzz.
abstract interface class BengaliTextShaper {
  /// Shapes one itemized text run without changing its source Unicode.
  Future<BengaliShapedRun> shape(BengaliShapingRequest request);
}
