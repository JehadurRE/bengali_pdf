import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'bengali_text.dart';

/// Bengali-aware bulleted list.
///
/// Deprecated because its items use the nominal-glyph path. Compose rows with
/// widgets from `BengaliPdfTextBuilder.build` instead.
@Deprecated('Compose list rows with BengaliPdfTextBuilder.build.')
class BengaliBulletList extends pw.StatelessWidget {
  /// Creates a bullet list.
  BengaliBulletList({
    required this.items,
    required this.bengaliFont,
    this.generalFont,
    this.bullet = '•',
    this.fontSize = 14,
    this.color = PdfColors.black,
    this.itemSpacing = 4,
    this.style,
    this.bengaliStyle,
  });

  /// List item text.
  final List<String> items;

  /// Bengali font.
  final pw.Font bengaliFont;

  /// Other-script font.
  final pw.Font? generalFont;

  /// Bullet glyph.
  final String bullet;

  /// Default font size.
  final double fontSize;

  /// Default color.
  final PdfColor color;

  /// Vertical space after each item.
  final double itemSpacing;

  /// Base style.
  final pw.TextStyle? style;

  /// Bengali style.
  final pw.TextStyle? bengaliStyle;

  @override
  pw.Widget build(pw.Context context) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      for (final item in items)
        pw.Padding(
          padding: pw.EdgeInsets.only(bottom: itemSpacing),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('$bullet  ', style: style),
              pw.Expanded(
                child: BengaliText(
                  item,
                  bengaliFont: bengaliFont,
                  generalFont: generalFont,
                  fontSize: fontSize,
                  color: color,
                  style: style,
                  bengaliStyle: bengaliStyle,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
