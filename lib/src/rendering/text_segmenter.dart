/// Script category used by [BengaliTextSegmenter].
enum BengaliScript {
  /// Bengali block characters, including Bengali digits and currency marks.
  bengali,

  /// Characters that should use the caller's general/fallback font.
  other,
}

/// A contiguous, lossless slice of input text.
class BengaliTextSegment {
  /// Creates a segment.
  const BengaliTextSegment(this.text, this.script);

  /// Original text, unchanged.
  final String text;

  /// Script classification.
  final BengaliScript script;

  @override
  bool operator ==(Object other) =>
      other is BengaliTextSegment &&
      other.text == text &&
      other.script == script;

  @override
  int get hashCode => Object.hash(text, script);
}

/// Splits mixed text without modifying code points, whitespace, or line breaks.
class BengaliTextSegmenter {
  BengaliTextSegmenter._();

  /// Returns true when [rune] belongs to Bengali or is a joiner attached to a
  /// Bengali cluster.
  static bool isBengaliRune(int rune) =>
      rune == 0x0964 || rune == 0x0965 || (rune >= 0x0980 && rune <= 0x09ff);

  /// Segments [text] while preserving every source code point.
  static List<BengaliTextSegment> segment(String text) {
    if (text.isEmpty) return const [];

    final result = <BengaliTextSegment>[];
    final buffer = StringBuffer();
    BengaliScript? active;
    var previousWasBengali = false;

    void flush() {
      if (buffer.isEmpty || active == null) return;
      result.add(BengaliTextSegment(buffer.toString(), active));
      buffer.clear();
    }

    for (final rune in text.runes) {
      final isJoiner = rune == 0x200c || rune == 0x200d;
      final script = isBengaliRune(rune) || (isJoiner && previousWasBengali)
          ? BengaliScript.bengali
          : BengaliScript.other;
      if (active != null && active != script) flush();
      active = script;
      buffer.writeCharCode(rune);
      previousWasBengali = script == BengaliScript.bengali;
    }
    flush();
    return result;
  }
}
