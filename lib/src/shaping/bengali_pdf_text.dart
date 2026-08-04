import 'package:pdf/pdf.dart';

import '../fonts/bengali_font.dart';
import '../pdf/shaped_pdf_font.dart';
import '../widgets/bengali_shaped_text.dart';
import 'bengali_shaping.dart';
import 'harfbuzz_text_shaper.dart';

/// Builds multiple shaped widgets while embedding one shared PDF font.
///
/// Reuse one builder for a document. Creating a fresh shaped font for every
/// text widget would embed the same source font repeatedly and inflate output.
class BengaliPdfTextBuilder {
  /// Creates a document-scoped Bengali text builder.
  BengaliPdfTextBuilder({
    required this.font,
    this.shaper = const HarfBuzzBengaliTextShaper(),
  }) : pdfFont = BengaliShapedFont(font.bytes.buffer.asByteData());

  /// The exact face used for both HarfBuzz shaping and PDF embedding.
  final BengaliFont font;

  /// Backend that converts Unicode into positioned OpenType glyphs.
  final BengaliTextShaper shaper;

  /// Shared PDF font wrapper. One instance is embedded per PDF document.
  final BengaliShapedFont pdfFont;

  /// Shapes [text] and creates a searchable PDF widget.
  Future<BengaliShapedText> build(
    String text, {
    double fontSize = 14,
    double lineSpacing = 1.2,
    bool softWrap = true,
    PdfColor color = PdfColors.black,
  }) async {
    final run = await shaper.shape(
      BengaliShapingRequest(text: text, font: font),
    );
    return BengaliShapedText(
      run: run,
      font: pdfFont,
      fontSize: fontSize,
      lineSpacing: lineSpacing,
      softWrap: softWrap,
      color: color,
    );
  }
}

/// Shapes [text] with HarfBuzz and creates a searchable PDF widget.
///
/// This convenience function is ideal for a single widget. For several text
/// widgets in one document, reuse [BengaliPdfTextBuilder] to avoid embedding
/// the same font more than once.
Future<BengaliShapedText> shapeBengaliText(
  String text, {
  required BengaliFont font,
  BengaliTextShaper shaper = const HarfBuzzBengaliTextShaper(),
  double fontSize = 14,
  double lineSpacing = 1.2,
  bool softWrap = true,
  PdfColor color = PdfColors.black,
}) => BengaliPdfTextBuilder(font: font, shaper: shaper).build(
  text,
  fontSize: fontSize,
  lineSpacing: lineSpacing,
  softWrap: softWrap,
  color: color,
);
