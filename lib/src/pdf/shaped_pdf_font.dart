// The shaped bridge currently requires PDF object primitives that package:pdf
// does not export publicly. Keep these imports isolated in this one adapter.
// ignore_for_file: implementation_imports

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/src/pdf/format/array.dart';
import 'package:pdf/src/pdf/format/dict.dart';
import 'package:pdf/src/pdf/format/num.dart';
import 'package:pdf/src/pdf/format/stream.dart';
import 'package:pdf/src/pdf/format/string.dart';
import 'package:pdf/src/pdf/obj/object.dart';
import 'package:pdf/src/pdf/obj/object_stream.dart';
import 'package:pdf/widgets.dart' as pw;

/// A `package:pdf` font bridge that addresses glyphs by shaped glyph ID.
///
/// This is intentionally separate from [PdfTtfFont], whose character-driven
/// subsetter cannot include glyphs that are reachable only through OpenType
/// GSUB. The bridge embeds the exact source font and supplies an explicit
/// CID-to-GID map for shaped glyphs.
///
/// Text is written as a sequence of selectable units (see [encodeUnit]). Each
/// unit starts with an invisible anchor CID whose Unicode mapping is the
/// unit's logical source text and whose PDF width equals the unit's shaped
/// advance, so extracted text boxes tile the line with no gaps or overlaps.
/// The visible shaped glyphs follow at their exact HarfBuzz positions. They
/// have zero PDF width and map to U+200B, a format character that pdf.js
/// skips, and the whole unit is wrapped in an `/ActualText` span for
/// extractors that honour it (Poppler, PDFium, Acrobat).
class BengaliShapedPdfFont extends PdfFont {
  /// Creates a shaped PDF font backed by the exact bytes used for shaping.
  BengaliShapedPdfFont(PdfDocument document, ByteData bytes)
    : _bytes = bytes,
      parser = TtfParser(bytes),
      super.create(document, subtype: '/Type0') {
    _fontFile = PdfObjectStream(document, isBinary: true);
    _cidToGidMap = PdfObjectStream(document, isBinary: true);
    _toUnicode = _BengaliToUnicodeCMap(document);
    _descriptor = _BengaliShapedFontDescriptor(document, this, _fontFile);
    _blankGlyphId = parser.charToGlyphIndexMap[0x20] ?? 0;
    _outlineGlyphId = <int>[0x0964, 0x002e, 0x0995]
        .map((rune) => parser.charToGlyphIndexMap[rune])
        .firstWhere(
          (glyph) => glyph != null && _hasOutline(glyph),
          orElse: () => 0,
        )!;
  }

  /// Unicode mapping used for visible glyph CIDs. pdf.js drops `\p{Cf}`
  /// characters from its text layer; an empty mapping would instead make it
  /// fall back to the raw CID value and leak control characters.
  static const String visibleGlyphUnicode = '\u200b';

  final ByteData _bytes;

  /// Parsed source font metadata and glyph metrics.
  final TtfParser parser;

  late final PdfObjectStream _fontFile;
  late final PdfObjectStream _cidToGidMap;
  late final _BengaliToUnicodeCMap _toUnicode;
  late final _BengaliShapedFontDescriptor _descriptor;
  late final int _blankGlyphId;
  late final int _outlineGlyphId;

  final List<int> _glyphIds = <int>[0];
  final List<String?> _unicode = <String?>[null];
  final List<int> _widths = <int>[0];
  final Map<int, int> _visibleCids = <int, int>{};
  final Map<(String, int, int), int> _anchorCids = <(String, int, int), int>{};
  _PendingUnit? _pendingUnit;

  @override
  double get ascent => parser.ascent / parser.unitsPerEm;

  @override
  double get descent => parser.descent / parser.unitsPerEm;

  @override
  String get fontName => parser.fontName;

  @override
  int get unitsPerEm => parser.unitsPerEm;

  int _addCid(int glyphId, String unicode, int width) {
    if (_glyphIds.length > 0xffff) {
      throw StateError('A PDF Type 0 font supports at most 65,535 CIDs.');
    }
    final cid = _glyphIds.length;
    _glyphIds.add(glyphId);
    _unicode.add(unicode);
    _widths.add(width);
    return cid;
  }

  /// Registers a visible shaped glyph and returns its CID.
  int registerGlyph(int glyphId) {
    if (glyphId < 0 || glyphId >= parser.numGlyphs) {
      throw RangeError.range(glyphId, 0, parser.numGlyphs - 1, 'glyphId');
    }
    return _visibleCids.putIfAbsent(
      glyphId,
      () => _addCid(glyphId, visibleGlyphUnicode, 0),
    );
  }

  /// Registers an invisible anchor carrying [text] with a PDF advance of
  /// [advanceEm] (in em, i.e. a fraction of the font size).
  ///
  /// The anchor is painted in text rendering mode 3 (invisible) with
  /// [glyphId], normally the unit's first shaped glyph. It must be a glyph
  /// with an outline: PDFium ignores text objects whose bounding box is
  /// empty, so a blank glyph would hide the anchor from Chrome's viewer.
  int registerAnchor(String text, double advanceEm, [int? glyphId]) {
    final width = (advanceEm * 1000).round();
    // Whitespace (and anything else whose first glyph is blank) gets a
    // narrow outlined glyph instead; it is never painted visibly. Without
    // it PDFium has to guess word spaces from gaps and misses some.
    final anchorGlyph = glyphId != null && _hasOutline(glyphId)
        ? glyphId
        : _outlineGlyphId;
    return _anchorCids.putIfAbsent((
      text,
      width,
      anchorGlyph,
    ), () => _addCid(anchorGlyph, text, width));
  }

  bool _hasOutline(int glyphId) {
    final metrics = parser.glyphInfoMap[glyphId];
    return metrics != null && metrics.right > metrics.left;
  }

  /// Prepares one selectable unit for the next [PdfGraphics.drawString] call
  /// and returns the encoded string to pass to it.
  ///
  /// [text] is the logical Unicode of the unit, [advance] its shaped advance
  /// and [positions] the origin of each visible glyph, all in unscaled
  /// text-space units relative to the point passed to `drawString` with
  /// [fontSize].
  String encodeUnit({
    required String text,
    required double advance,
    required double fontSize,
    required List<int> glyphIds,
    required List<(double, double)> positions,
  }) {
    if (glyphIds.length != positions.length) {
      throw ArgumentError('Each glyph needs exactly one position.');
    }
    final anchor = registerAnchor(
      text,
      advance / fontSize,
      glyphIds.isEmpty ? null : glyphIds.first,
    );
    final cids = <int>[anchor, for (final id in glyphIds) registerGlyph(id)];
    final encoded = cids.map(encodeCid).join();
    _pendingUnit = _PendingUnit(encoded, text, positions, advance, fontSize);
    return encoded;
  }

  /// Registers all glyphs in one source cluster and returns their CIDs.
  ///
  /// Kept for source compatibility. The returned list starts with the
  /// invisible anchor CID for [sourceText] (zero advance), followed by one
  /// visible CID per glyph.
  List<int> registerCluster(List<int> glyphIds, String sourceText) {
    if (glyphIds.isEmpty) {
      return const <int>[];
    }
    return List<int>.unmodifiable(<int>[
      registerAnchor(sourceText, 0),
      for (final glyphId in glyphIds) registerGlyph(glyphId),
    ]);
  }

  /// Encodes a registered CID as the temporary string accepted by
  /// [PdfGraphics.drawString].
  String encodeCid(int cid) {
    if (cid <= 0 || cid >= _glyphIds.length) {
      throw RangeError.range(cid, 1, _glyphIds.length - 1, 'cid');
    }
    return String.fromCharCode(cid);
  }

  @override
  PdfFontMetrics glyphMetrics(int charCode) {
    if (charCode < 0 || charCode >= _glyphIds.length) {
      return PdfFontMetrics.zero;
    }
    final metrics =
        parser.glyphInfoMap[_glyphIds[charCode]] ?? PdfFontMetrics.zero;
    return metrics.copyWith(advanceWidth: _widths[charCode] / 1000);
  }

  @override
  bool isRuneSupported(int charCode) =>
      charCode > 0 && charCode < _glyphIds.length;

  @override
  void prepare() {
    super.prepare();

    final fontBytes = _bytes.buffer.asUint8List(
      _bytes.offsetInBytes,
      _bytes.lengthInBytes,
    );
    _fontFile.buf.putBytes(fontBytes);
    _fontFile.params['/Length1'] = PdfNum(fontBytes.length);

    for (final glyphId in _glyphIds) {
      _cidToGidMap.buf
        ..putByte((glyphId >> 8) & 0xff)
        ..putByte(glyphId & 0xff);
    }
    _toUnicode.setMappings(_unicode);

    final widths = PdfArray<PdfNum>();
    for (var cid = 0; cid < _glyphIds.length; cid++) {
      widths.add(PdfNum(_widths[cid]));
    }

    final descendantFont = PdfDict.values({
      '/Type': const PdfName('/Font'),
      '/Subtype': const PdfName('/CIDFontType2'),
      '/BaseFont': PdfName('/$fontName'),
      '/CIDSystemInfo': PdfDict.values({
        '/Registry': PdfString.fromString('Adobe'),
        '/Ordering': PdfString.fromString('Identity-H'),
        '/Supplement': const PdfNum(0),
      }),
      '/FontDescriptor': _descriptor.ref(),
      '/CIDToGIDMap': _cidToGidMap.ref(),
      '/DW': const PdfNum(1000),
      '/W': PdfArray([const PdfNum(0), widths]),
    });

    params['/Subtype'] = const PdfName('/Type0');
    params['/BaseFont'] = PdfName('/$fontName');
    params['/Encoding'] = const PdfName('/Identity-H');
    params['/DescendantFonts'] = PdfArray([descendantFont]);
    params['/ToUnicode'] = _toUnicode.ref();
  }

  @override
  void putText(PdfStream stream, String text) {
    for (final cid in text.runes) {
      if (cid <= 0 || cid >= _glyphIds.length) {
        throw StateError('CID $cid was not registered with this shaped font.');
      }
    }
    final unit = _pendingUnit;
    _pendingUnit = null;
    if (unit == null || unit.encoded != text) {
      for (final cid in text.runes) {
        stream.putString('<${_hexCid(cid)}>');
      }
      return;
    }
    final cids = text.runes.toList(growable: false);
    final blank = _hexCid(registerGlyph(_blankGlyphId));
    // drawString has already emitted "BT ... x y Td [" at the unit origin.
    // Close that array, open the unit's ActualText span, and paint the
    // anchor invisibly. Afterwards the text position is origin + advance.
    stream.putString(
      ']TJ /Span <</ActualText <FEFF${_utf16BeHex(unit.text)}>>> BDC '
      '3 Tr [<${_hexCid(cids.first)}>]TJ 0 Tr',
    );
    // Each visible glyph is its own TJ that starts with a zero-width blank
    // exactly at the unit origin ("0 0 Td" returns to it without rounding
    // drift) and reaches the glyph's HarfBuzz x offset with a TJ adjustment;
    // y offsets use text rise. PDFium sorts text objects by start position
    // and attaches the ActualText to the first one, so every object of the
    // unit must start at the same point as the anchor, which comes first.
    // Otherwise a glyph drawn left of the origin (reph, conjunct parts,
    // u-kar) steals the span and the word breaks or repeats.
    for (var index = 1; index < cids.length; index++) {
      final (x, y) = unit.positions[index - 1];
      stream.putString(' 0 0 Td');
      if (y != 0) {
        stream.putByte(0x20);
        PdfNum(y).output(this, stream);
        stream.putString(' Ts');
      }
      stream.putString(' [<$blank> ');
      PdfNum(-x * 1000 / unit.fontSize).output(this, stream);
      stream.putString(' <${_hexCid(cids[index])}>]TJ');
      if (y != 0) {
        stream.putString(' 0 Ts');
      }
    }
    // Close with a zero-width blank at the end of the unit's advance:
    // Poppler measures an ActualText span from its first to its last glyph.
    stream.putByte(0x20);
    PdfNum(unit.advance).output(this, stream);
    stream.putString(' 0 Td [<$blank>]TJ');
    stream.putString(' EMC [');
  }

  static String _hexCid(int cid) => cid.toRadixString(16).padLeft(4, '0');

  static String _utf16BeHex(String value) => value.codeUnits
      .map((unit) => unit.toRadixString(16).padLeft(4, '0'))
      .join()
      .toUpperCase();

  @override
  PdfFontMetrics stringMetrics(String s, {double letterSpacing = 0}) {
    final metrics = s.runes.map(glyphMetrics);
    return PdfFontMetrics.append(metrics, letterSpacing: letterSpacing);
  }
}

/// Lazy widget-font wrapper that owns the shaped font for one PDF document.
class BengaliShapedFont extends pw.Font {
  /// Creates a widget-font wrapper for [bytes].
  BengaliShapedFont(ByteData bytes) : _bytes = bytes;

  final ByteData _bytes;

  @override
  PdfFont buildFont(PdfDocument pdfDocument) =>
      BengaliShapedPdfFont(pdfDocument, _bytes);

  /// Returns the shaped PDF font registered for [context].
  BengaliShapedPdfFont resolve(pw.Context context) =>
      getFont(context) as BengaliShapedPdfFont;

  @override
  String get fontName => TtfParser(_bytes).fontName;
}

class _PendingUnit {
  const _PendingUnit(
    this.encoded,
    this.text,
    this.positions,
    this.advance,
    this.fontSize,
  );

  final String encoded;
  final double advance;
  final double fontSize;
  final String text;
  final List<(double, double)> positions;
}

class _BengaliToUnicodeCMap extends PdfObjectStream {
  _BengaliToUnicodeCMap(super.document);

  List<String?> _mappings = const <String?>[];

  void setMappings(List<String?> mappings) {
    _mappings = List<String?>.unmodifiable(mappings);
  }

  @override
  void prepare() {
    final mapped = <MapEntry<int, String>>[];
    for (var cid = 1; cid < _mappings.length; cid++) {
      final source = _mappings[cid];
      if (source != null) {
        mapped.add(MapEntry<int, String>(cid, source));
      }
    }

    buf.putString(
      '/CIDInit /ProcSet findresource begin\n'
      '12 dict begin\n'
      'begincmap\n'
      '/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n'
      '/CMapName /Adobe-Identity-UCS def\n'
      '/CMapType 2 def\n'
      '1 begincodespacerange\n'
      '<0000> <FFFF>\n'
      'endcodespacerange\n',
    );

    for (var start = 0; start < mapped.length; start += 100) {
      final end = (start + 100).clamp(0, mapped.length);
      final block = mapped.sublist(start, end);
      buf.putString('${block.length} beginbfchar\n');
      for (final entry in block) {
        final cid = entry.key.toRadixString(16).toUpperCase().padLeft(4, '0');
        buf.putString('<$cid> <${_utf16BeHex(entry.value)}>\n');
      }
      buf.putString('endbfchar\n');
    }

    buf.putString(
      'endcmap\n'
      'CMapName currentdict /CMap defineresource pop\n'
      'end\n'
      'end',
    );
    super.prepare();
  }

  static String _utf16BeHex(String value) {
    final bytes = <int>[];
    for (final unit in value.codeUnits) {
      bytes
        ..add((unit >> 8) & 0xff)
        ..add(unit & 0xff);
    }
    return bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
  }
}

class _BengaliShapedFontDescriptor extends PdfObject<PdfDict> {
  _BengaliShapedFontDescriptor(super.document, this.font, this.fontFile)
    : super(
        params: PdfDict.values({'/Type': const PdfName('/FontDescriptor')}),
      );

  final BengaliShapedPdfFont font;
  final PdfObjectStream fontFile;

  @override
  void prepare() {
    super.prepare();
    params['/FontName'] = PdfName('/${font.fontName}');
    params['/FontFile2'] = fontFile.ref();
    // The font is Unicode-encoded through ToUnicode, not a symbolic font.
    params['/Flags'] = const PdfNum(32);
    params['/FontBBox'] = PdfArray.fromNum(<int>[
      (font.parser.xMin / font.unitsPerEm * 1000).round(),
      (font.parser.yMin / font.unitsPerEm * 1000).round(),
      (font.parser.xMax / font.unitsPerEm * 1000).round(),
      (font.parser.yMax / font.unitsPerEm * 1000).round(),
    ]);
    params['/Ascent'] = PdfNum((font.ascent * 1000).round());
    params['/Descent'] = PdfNum((font.descent * 1000).round());
    params['/ItalicAngle'] = const PdfNum(0);
    params['/CapHeight'] = PdfNum((font.ascent * 1000).round());
    params['/StemV'] = const PdfNum(80);
  }
}
