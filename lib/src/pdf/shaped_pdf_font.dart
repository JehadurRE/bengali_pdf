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
/// CID-to-GID map for shaped glyphs. Each visible glyph CID carries its source
/// cluster mapping, so the PDF has one selectable text representation rather
/// than overlapping visible and hidden layers.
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
  final List<String> _actualText = <String>[''];
  final List<bool> _clusterStarts = <bool>[false];
  final List<bool> _clusterEnds = <bool>[false];
  final Map<(int, String, int, int), int> _cids =
      <(int, String, int, int), int>{};

  @override
  double get ascent => parser.ascent / parser.unitsPerEm;

  @override
  double get descent => parser.descent / parser.unitsPerEm;

  @override
  String get fontName => parser.fontName;

  @override
  int get unitsPerEm => parser.unitsPerEm;

  int _registerGlyph(
    int glyphId,
    String unicode, {
    required bool clusterStart,
    required bool clusterEnd,
  }) {
    if (glyphId < 0 || glyphId >= parser.numGlyphs) {
      throw RangeError.range(glyphId, 0, parser.numGlyphs - 1, 'glyphId');
    }
    final key = (glyphId, unicode, clusterStart ? 1 : 0, clusterEnd ? 1 : 0);
    return _cids.putIfAbsent(key, () {
      if (_glyphIds.length > 0xffff) {
        throw StateError('A PDF Type 0 font supports at most 65,535 CIDs.');
      }
      final cid = _glyphIds.length;
      _glyphIds.add(glyphId);
      _unicode.add(clusterStart ? unicode : '');
      _actualText.add(clusterStart ? unicode : '');
      _clusterStarts.add(clusterStart);
      _clusterEnds.add(clusterEnd);
      return cid;
    });
  }

  /// Registers all glyphs in one source cluster and returns their CIDs.
  ///
  /// The complete source cluster is assigned to the first glyph. Additional
  /// glyphs use an empty mapping so copying the visible run emits the logical
  /// cluster exactly once while retaining every shaped glyph for rendering.
  List<int> registerCluster(List<int> glyphIds, String sourceText) {
    if (glyphIds.isEmpty) {
      return const <int>[];
    }
    return List<int>.unmodifiable(<int>[
      for (var index = 0; index < glyphIds.length; index++)
        _registerGlyph(
          glyphIds[index],
          sourceText,
          clusterStart: index == 0,
          clusterEnd: index == glyphIds.length - 1,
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
      final unicode = _actualText[cid];
      final hexCid = cid.toRadixString(16).padLeft(4, '0');
      if (_clusterStarts[cid]) {
        stream.putString(
          ']TJ /Span <</ActualText <FEFF${_utf16BeHex(unicode)}>>> BDC [',
        );
      }
      stream.putString('<$hexCid>');
      if (_clusterEnds[cid]) {
        stream.putString(']TJ EMC [');
      }
    }
  }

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
