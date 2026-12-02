import 'dart:convert';
import 'dart:io';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes an invisible anchor and positioned visible glyphs', () async {
    final bytes = await File(
      'assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    ).readAsBytes();
    final parser = TtfParser(bytes.buffer.asByteData());
    final kaGlyph = parser.charToGlyphIndexMap[0x0995]!;
    final viramaGlyph = parser.charToGlyphIndexMap[0x09cd]!;
    final ssaGlyph = parser.charToGlyphIndexMap[0x09b7]!;
    final run = BengaliShapedRun(
      sourceText: 'ক্ষ',
      direction: BengaliTextDirection.leftToRight,
      unitsPerEm: parser.unitsPerEm,
      glyphs: <BengaliShapedGlyph>[
        BengaliShapedGlyph(
          glyphId: kaGlyph,
          cluster: 0,
          xAdvance:
              parser.glyphInfoMap[kaGlyph]!.advanceWidth * parser.unitsPerEm,
          yAdvance: 0,
          xOffset: 0,
          yOffset: 0,
        ),
        BengaliShapedGlyph(
          glyphId: viramaGlyph,
          cluster: 0,
          xAdvance: 0,
          yAdvance: 0,
          xOffset: -200,
          yOffset: 0,
        ),
        BengaliShapedGlyph(
          glyphId: ssaGlyph,
          cluster: 0,
          xAdvance:
              parser.glyphInfoMap[ssaGlyph]!.advanceWidth * parser.unitsPerEm,
          yAdvance: 0,
          xOffset: 0,
          yOffset: 0,
        ),
      ],
    );
    final font = BengaliShapedFont(bytes.buffer.asByteData());
    final document = pw.Document(compress: false);
    document.addPage(
      pw.Page(
        build: (_) => BengaliShapedText(run: run, font: font, fontSize: 24),
      ),
    );

    final pdfBytes = await document.save();
    final pdfSource = latin1.decode(pdfBytes, allowInvalid: true);

    expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    expect(pdfSource, contains('/CIDToGIDMap'));
    expect(pdfSource, contains('/ToUnicode'));
    // CID 1 is the invisible anchor that carries the whole cluster.
    expect(pdfSource, contains('<0001> <099509CD09B7>'));
    // Visible glyphs map to U+200B, never to an empty string: pdf.js treats an
    // empty mapping as missing and leaks the raw CID as a control character.
    expect(pdfSource, contains('<0002> <200B>'));
    expect(pdfSource, contains('<0003> <200B>'));
    expect(pdfSource, isNot(contains('> <>')));
    expect(pdfSource, contains('/ActualText <FEFF099509CD09B7>'));
    expect(pdfSource, contains('3 Tr [<0001>]TJ 0 Tr'));
    // The virama is painted at its own HarfBuzz x offset (relative to the
    // unit origin), not at the end of the previous glyph.
    final kaAdvance =
        parser.glyphInfoMap[kaGlyph]!.advanceWidth * parser.unitsPerEm;
    final viramaX = (kaAdvance - 200) * 24 / parser.unitsPerEm;
    expect(
      pdfSource,
      contains('0 0 Td [<0005> ${_pdfNum(-viramaX * 1000 / 24)} <0003>]TJ'),
    );
  });

  test('one glyph can map to a multi-codepoint ligature cluster', () async {
    final bytes = await File(
      'assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    ).readAsBytes();
    final parser = TtfParser(bytes.buffer.asByteData());
    final glyphId = parser.charToGlyphIndexMap[0x0995]!;
    final run = BengaliShapedRun(
      sourceText: 'ক্ষ',
      direction: BengaliTextDirection.leftToRight,
      unitsPerEm: parser.unitsPerEm,
      glyphs: <BengaliShapedGlyph>[
        BengaliShapedGlyph(
          glyphId: glyphId,
          cluster: 0,
          xAdvance:
              parser.glyphInfoMap[glyphId]!.advanceWidth * parser.unitsPerEm,
          yAdvance: 0,
          xOffset: 0,
          yOffset: 0,
        ),
      ],
    );
    final document = pw.Document(compress: false);
    document.addPage(
      pw.Page(
        build: (_) => BengaliShapedText(
          run: run,
          font: BengaliShapedFont(bytes.buffer.asByteData()),
        ),
      ),
    );

    final pdfBytes = await document.save();
    final source = latin1.decode(pdfBytes, allowInvalid: true);

    expect(source, contains('<0001> <099509CD09B7>'));
    expect(source, contains('/ActualText <FEFF099509CD09B7>'));
    expect(source, isNot(contains('> <>')));
  });

  test(
    'zero-advance and joiner-only clusters join the previous unit',
    () async {
      final bytes = await File(
        'assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
      ).readAsBytes();
      final font = BengaliFont(
        descriptor: const BengaliFontDescriptor(family: 'Noto Sans Bengali'),
        bytes: bytes,
      );
      final builder = BengaliPdfTextBuilder(font: font);
      final document = pw.Document(compress: false);
      final zwnj = await builder.build('ক্\u200cষ', fontSize: 20);
      final reph = await builder.build('কার্তিক চিহ্ন', fontSize: 20);
      document.addPage(
        pw.Page(build: (_) => pw.Column(children: [zwnj, reph])),
      );
      final source = latin1.decode(await document.save(), allowInvalid: true);

      // HarfBuzz reports the ZWNJ as its own zero-advance cluster. It must be
      // carried by the preceding anchor, or PDFium and pdf.js drop it.
      expect(source, contains('/ActualText <FEFF099509CD200C>'));
      expect(source, isNot(contains('/ActualText <FEFF200C>')));
      // Reph + pre-base i-kar stays one logical unit in source order.
      expect(source, contains('/ActualText <FEFF09B009CD09A409BF>'));
      // The conjunct part of হ্ন that HarfBuzz reports separately (zero
      // advance) is merged, so copying never splits the conjunct.
      expect(source, contains('/ActualText <FEFF09B909CD09A8>'));
      expect(source, isNot(contains('> <>')));
    },
  );
}

String _pdfNum(double value) {
  final text = value.toStringAsFixed(5);
  return text.contains('.')
      ? text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : text;
}
