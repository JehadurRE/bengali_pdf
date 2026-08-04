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
/// CID-to-GID map plus a cluster-aware `/ToUnicode` CMap.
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
  }

  final ByteData _bytes;

  /// Parsed source font metadata and glyph metrics.
  final TtfParser parser;

  late final PdfObjectStream _fontFile;
  late final PdfObjectStream _cidToGidMap;
  late final _BengaliToUnicodeCMap _toUnicode;
  late final _BengaliShapedFontDescriptor _descriptor;

  final List<int> _glyphIds = <int>[0];
  final List<String?> _unicode = <String?>[null];
  final List<_ActualTextBoundary?> _actualText = <_ActualTextBoundary?>[null];
  final Map<_GlyphMapping, int> _cids = <_GlyphMapping, int>{};

  @override
  double get ascent => parser.ascent / parser.unitsPerEm;

  @override
  double get descent => parser.descent / parser.unitsPerEm;

  @override
  String get fontName => parser.fontName;

  @override
  int get unitsPerEm => parser.unitsPerEm;

  int _registerGlyph(
    int glyphId, {
    String? sourceText,
    _ActualTextBoundary? actualText,
  }) {
    if (glyphId < 0 || glyphId >= parser.numGlyphs) {
      throw RangeError.range(glyphId, 0, parser.numGlyphs - 1, 'glyphId');
    }
    final key = _GlyphMapping(glyphId, sourceText, actualText);
    return _cids.putIfAbsent(key, () {
      if (_glyphIds.length > 0xffff) {
        throw StateError('A PDF Type 0 font supports at most 65,535 CIDs.');
      }
      final cid = _glyphIds.length;
      _glyphIds.add(glyphId);
      _unicode.add(sourceText);
      _actualText.add(actualText);
      return cid;
    });
  }

  /// Registers all glyphs in one source cluster and returns their CIDs.
  ///
  /// Extraction maps the complete source cluster to the final glyph. Earlier
  /// glyphs map to an empty Unicode string. This retains one Unicode mapping
  /// per cluster while preserving every positioned visual glyph.
  List<int> registerCluster(String sourceText, List<int> glyphIds) {
    final mappings = <_GlyphMapping>[
      for (var index = 0; index < glyphIds.length; index++)
        _GlyphMapping(glyphIds[index], '', switch (index) {
          0 when glyphIds.length == 1 => _ActualTextBoundary.single(sourceText),
          0 => _ActualTextBoundary.begin(sourceText),
          _ when index == glyphIds.length - 1 =>
            const _ActualTextBoundary.end(),
          _ => null,
        }),
    ];
    return List<int>.unmodifiable(
      mappings.map(
        (mapping) => _registerGlyph(
          mapping.glyphId,
          sourceText: mapping.sourceText,
          actualText: mapping.actualText,
        ),
      ),
    );
  }

  /// Registers a complete positioned visual run under one logical text value.
  ///
  /// The first CID opens `/ActualText` and the final CID closes it. Intermediate
  /// glyph operations stay inside the same marked-content span, preventing PDF
  /// extractors from inferring spaces between independently positioned glyphs.
  List<int> registerPositionedRun(String sourceText, List<int> glyphIds) {
    if (glyphIds.isEmpty) {
      return const <int>[];
    }
    return List<int>.unmodifiable(<int>[
      for (var index = 0; index < glyphIds.length; index++)
        _registerGlyph(
          glyphIds[index],
          sourceText: '',
          actualText: switch (index) {
            0 when glyphIds.length == 1 => _ActualTextBoundary.single(
              sourceText,
            ),
            0 => _ActualTextBoundary.begin(sourceText),
            _ when index == glyphIds.length - 1 =>
              const _ActualTextBoundary.end(),
            _ => null,
          },
        ),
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
    return parser.glyphInfoMap[_glyphIds[charCode]] ?? PdfFontMetrics.zero;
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
      widths.add(PdfNum((glyphMetrics(cid).advanceWidth * 1000).round()));
    }

    final descendantFont = PdfDict.values({
      '/Type': const PdfName('/Font'),
      '/Subtype': const PdfName('/CIDFontType2'),
      '/BaseFont': PdfName('/$fontName'),
      '/FontDescriptor': _descriptor.ref(),
      '/CIDToGIDMap': _cidToGidMap.ref(),
      '/DW': const PdfNum(1000),
      '/W': PdfArray([const PdfNum(0), widths]),
      '/CIDSystemInfo': PdfDict.values({
        '/Registry': PdfString.fromString('Adobe'),
        '/Ordering': PdfString.fromString('Identity'),
        '/Supplement': const PdfNum(0),
      }),
    });

    params['/Subtype'] = const PdfName('/Type0');
    params['/BaseFont'] = PdfName('/$fontName');
    params['/Encoding'] = const PdfName('/Identity-H');
    params['/DescendantFonts'] = PdfArray([descendantFont]);
    params['/ToUnicode'] = _toUnicode.ref();
  }

  @override
  void putText(PdfStream stream, String text) {
    final cids = text.runes.toList(growable: false);
    for (final cid in cids) {
      if (cid <= 0 || cid >= _glyphIds.length) {
        throw StateError('CID $cid was not registered with this shaped font.');
      }
    }

    final boundary = cids.isEmpty ? null : _actualText[cids.first];
    if (boundary?.sourceText case final actualText?) {
      // PdfGraphics.drawString encloses putText output in a TJ array. Close the
      // empty outer array, start marked content, then reopen an array for the
      // real glyph. Keeping BDC/EMC outside TJ is required by the PDF grammar.
      stream.putString(
        ']TJ /Span <</ActualText <FEFF${_utf16BeHex(actualText)}>>> BDC [',
      );
    }
    stream.putByte(0x3c);
    for (final cid in cids) {
      stream.putString(cid.toRadixString(16).padLeft(4, '0'));
    }
    stream.putByte(0x3e);
    if (boundary?.endsCluster ?? false) {
      stream.putString(']TJ EMC [');
    }
  }

  @override
  PdfFontMetrics stringMetrics(String s, {double letterSpacing = 0}) {
    final metrics = s.runes.map(glyphMetrics);
    return PdfFontMetrics.append(metrics, letterSpacing: letterSpacing);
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

/// Lazy widget-font wrapper that owns one shaped font per PDF document.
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

class _GlyphMapping {
  const _GlyphMapping(this.glyphId, this.sourceText, this.actualText);

  final int glyphId;
  final String? sourceText;
  final _ActualTextBoundary? actualText;

  @override
  bool operator ==(Object other) =>
      other is _GlyphMapping &&
      glyphId == other.glyphId &&
      sourceText == other.sourceText &&
      actualText == other.actualText;

  @override
  int get hashCode => Object.hash(glyphId, sourceText, actualText);
}

class _ActualTextBoundary {
  const _ActualTextBoundary._(this.sourceText, this.endsCluster);

  const _ActualTextBoundary.begin(String sourceText)
    : this._(sourceText, false);

  const _ActualTextBoundary.single(String sourceText)
    : this._(sourceText, true);

  const _ActualTextBoundary.end() : this._(null, true);

  final String? sourceText;
  final bool endsCluster;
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
    params['/Flags'] = const PdfNum(4);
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
