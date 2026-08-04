import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'bengali_text.dart';

/// Bengali-aware section header backed by `pw.Header`.
///
/// Deprecated because it uses the nominal-glyph path. Compose `pw.Header` with
/// `BengaliPdfTextBuilder.build` instead.
@Deprecated('Compose pw.Header with BengaliPdfTextBuilder.build.')
class BengaliHeader extends pw.StatelessWidget {
  /// Creates a section header.
  BengaliHeader(
    this.text, {
    required this.bengaliFont,
    this.generalFont,
    this.level = 0,
    this.fontSize = 24,
    this.color = PdfColors.black,
    this.style,
    this.bengaliStyle,
  });

  /// Header text.
  final String text;

  /// Bengali font.
  final pw.Font bengaliFont;

  /// General font.
  final pw.Font? generalFont;

  /// PDF outline/header level.
  final int level;

  /// Default font size.
  final double fontSize;

  /// Default color.
  final PdfColor color;

  /// Base style.
  final pw.TextStyle? style;

  /// Bengali style.
  final pw.TextStyle? bengaliStyle;

  @override
  pw.Widget build(pw.Context context) => pw.Header(
    level: level,
    child: BengaliText(
      text,
      bengaliFont: bengaliFont,
      generalFont: generalFont,
      fontSize: fontSize,
      fontWeight: pw.FontWeight.bold,
      color: color,
      style: style,
      bengaliStyle: bengaliStyle,
    ),
  );
}
