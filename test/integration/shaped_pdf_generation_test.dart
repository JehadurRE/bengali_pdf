import 'dart:convert';
import 'dart:io';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('embeds shaped glyphs as one selectable Unicode layer', () async {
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
    expect(pdfSource, contains('<0001> <099509CD09B7>'));
    expect(pdfSource, contains('<0002> <>'));
    expect(pdfSource, contains('<0003> <>'));
    expect(pdfSource, contains('/ActualText <FEFF099509CD09B7>'));
    expect(pdfSource, isNot(contains('/Artifact')));
    expect(pdfSource, isNot(contains('3 Tr')));
    expect(pdfSource, contains('<0001>'));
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
    expect(source, isNot(contains('/Artifact')));
    expect(source, isNot(contains('3 Tr')));
  });
}
