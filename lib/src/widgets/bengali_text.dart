import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../rendering/bengali_renderer.dart';

/// Lossless mixed-script text widget for PDF documents.
///
/// Deprecated for Bengali production output because `package:pdf` does not
/// apply Bengali GSUB/GPOS shaping. Use `BengaliPdfTextBuilder.build` instead.
@Deprecated('Use BengaliPdfTextBuilder.build for shaped Bengali output.')
class BengaliText extends pw.StatelessWidget {
  /// Creates Bengali-aware PDF text.
  BengaliText(
    this.text, {
    required this.bengaliFont,
    this.generalFont,
    this.fontFallback = const [],
    this.style,
    this.bengaliStyle,
    this.fontSize = 14,
    this.fontWeight = pw.FontWeight.normal,
    this.color = PdfColors.black,
    this.textAlign = pw.TextAlign.start,
    this.textDirection,
    this.softWrap,
    this.tightBounds = false,
    this.textScaleFactor = 1,
    this.maxLines,
    this.overflow,
    this.renderer = const BengaliRenderer(),
  });

  /// Source text. It is never destructively rewritten.
  final String text;

  /// Font used for Bengali block characters.
  final pw.Font bengaliFont;

  /// Optional primary font for other scripts.
  final pw.Font? generalFont;

  /// Ordered fallback fonts, for example an emoji font.
  final List<pw.Font> fontFallback;

  /// Base text style.
  final pw.TextStyle? style;

  /// Bengali-specific style override.
  final pw.TextStyle? bengaliStyle;

  /// Default font size when [style] does not specify one.
  final double fontSize;

  /// Default font weight.
  final pw.FontWeight fontWeight;

  /// Default text color.
  final PdfColor color;

  /// Horizontal text alignment.
  final pw.TextAlign textAlign;

  /// Optional text direction.
  final pw.TextDirection? textDirection;

  /// Whether text may wrap at soft breaks.
  final bool? softWrap;

  /// Whether bounds tightly enclose glyphs.
  final bool tightBounds;

  /// Text scale factor.
  final double textScaleFactor;

  /// Maximum number of lines.
  final int? maxLines;

  /// Overflow behavior.
  final pw.TextOverflow? overflow;

  /// Renderer used to create mixed-script spans.
  final BengaliRenderer renderer;

  @override
  pw.Widget build(pw.Context context) {
    return pw.RichText(
      textAlign: textAlign,
      textDirection: textDirection,
      softWrap: softWrap,
      tightBounds: tightBounds,
      textScaleFactor: textScaleFactor,
      maxLines: maxLines,
      overflow: overflow,
      text: pw.TextSpan(
        children: renderer.buildSpans(
          text: text,
          bengaliFont: bengaliFont,
          generalFont: generalFont,
          fontFallback: fontFallback,
          style: style,
          bengaliStyle: bengaliStyle,
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        ),
      ),
    );
  }
}
