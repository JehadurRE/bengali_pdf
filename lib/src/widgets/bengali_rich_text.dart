import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../rendering/bengali_renderer.dart';

/// One styled item in [BengaliRichText].
class BengaliTextSpan {
  /// Creates a Bengali-aware span.
  const BengaliTextSpan(this.text, {this.style, this.bengaliStyle});

  /// Source text.
  final String text;

  /// Base style for other scripts.
  final pw.TextStyle? style;

  /// Bengali-specific style override.
  final pw.TextStyle? bengaliStyle;
}

/// Rich PDF text whose individual source spans may contain mixed scripts.
///
/// Deprecated because it uses the nominal-glyph path. Compose separately
/// shaped widgets from `BengaliPdfTextBuilder.build` for styled runs.
@Deprecated('Compose shaped runs with BengaliPdfTextBuilder.build.')
class BengaliRichText extends pw.StatelessWidget {
  /// Creates Bengali-aware rich text.
  BengaliRichText({
    required this.spans,
    required this.bengaliFont,
    this.generalFont,
    this.fontFallback = const [],
    this.textAlign = pw.TextAlign.start,
    this.textDirection,
    this.fontSize = 14,
    this.color = PdfColors.black,
    this.renderer = const BengaliRenderer(),
  });

  /// Styled source spans.
  final List<BengaliTextSpan> spans;

  /// Font used for Bengali segments.
  final pw.Font bengaliFont;

  /// Optional font for other scripts.
  final pw.Font? generalFont;

  /// Ordered fallback fonts.
  final List<pw.Font> fontFallback;

  /// Text alignment.
  final pw.TextAlign textAlign;

  /// Optional text direction.
  final pw.TextDirection? textDirection;

  /// Default font size.
  final double fontSize;

  /// Default color.
  final PdfColor color;

  /// Renderer used to segment text.
  final BengaliRenderer renderer;

  @override
  pw.Widget build(pw.Context context) {
    final children = <pw.InlineSpan>[];
    for (final span in spans) {
      children.addAll(
        renderer.buildSpans(
          text: span.text,
          bengaliFont: bengaliFont,
          generalFont: generalFont,
          fontFallback: fontFallback,
          style: span.style,
          bengaliStyle: span.bengaliStyle,
          fontSize: fontSize,
          color: color,
        ),
      );
    }
    return pw.RichText(
      textAlign: textAlign,
      textDirection: textDirection,
      text: pw.TextSpan(children: children),
    );
  }
}
