import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'bengali_text.dart';

/// Bengali-aware paragraph with configurable spacing.
///
/// Deprecated because it uses the nominal-glyph path. Compose padding with a
/// widget from `BengaliPdfTextBuilder.build` instead.
@Deprecated('Compose paragraph layout with BengaliPdfTextBuilder.build.')
class BengaliParagraph extends pw.StatelessWidget {
  /// Creates a paragraph.
  BengaliParagraph(
    this.text, {
    required this.bengaliFont,
    this.generalFont,
    this.fontSize = 14,
    this.color = PdfColors.black,
    this.textAlign = pw.TextAlign.start,
    this.margin = const pw.EdgeInsets.only(bottom: 12),
    this.style,
    this.bengaliStyle,
  });

  /// Paragraph text.
  final String text;

  /// Bengali font.
  final pw.Font bengaliFont;

  /// Other-script font.
  final pw.Font? generalFont;

  /// Default size.
  final double fontSize;

  /// Default color.
  final PdfColor color;

  /// Text alignment.
  final pw.TextAlign textAlign;

  /// Outer paragraph spacing.
  final pw.EdgeInsets margin;

  /// Base style.
  final pw.TextStyle? style;

  /// Bengali style.
  final pw.TextStyle? bengaliStyle;

  @override
  pw.Widget build(pw.Context context) => pw.Padding(
    padding: margin,
    child: BengaliText(
      text,
      bengaliFont: bengaliFont,
      generalFont: generalFont,
      fontSize: fontSize,
      color: color,
      textAlign: textAlign,
      style: style,
      bengaliStyle: bengaliStyle,
    ),
  );
}
