import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'text_segmenter.dart';

/// Rendering policy for Bengali segments.
enum BengaliRenderingMode {
  /// Keep source Unicode unchanged and rely on the supplied font/rendering
  /// engine. This is the only mode used for arbitrary Unicode fonts.
  unicode,
}

/// Converts lossless mixed-script segments into PDF text spans.
class BengaliRenderer {
  /// Creates a renderer.
  const BengaliRenderer({this.mode = BengaliRenderingMode.unicode});

  /// Active rendering policy.
  final BengaliRenderingMode mode;

  /// Builds spans for mixed Bengali and non-Bengali content.
  List<pw.TextSpan> buildSpans({
    required String text,
    required pw.Font bengaliFont,
    pw.Font? generalFont,
    List<pw.Font> fontFallback = const [],
    pw.TextStyle? style,
    pw.TextStyle? bengaliStyle,
    double fontSize = 14,
    pw.FontWeight fontWeight = pw.FontWeight.normal,
    PdfColor color = PdfColors.black,
  }) {
    final base =
        style ??
        pw.TextStyle(
          font: generalFont ?? bengaliFont,
          fontFallback: fontFallback,
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        );
    final bn = (bengaliStyle ?? base).copyWith(
      font: bengaliFont,
      fontFallback: fontFallback,
    );

    return BengaliTextSegmenter.segment(text)
        .map(
          (segment) => pw.TextSpan(
            text: segment.text,
            style: segment.script == BengaliScript.bengali ? bn : base,
          ),
        )
        .toList(growable: false);
  }
}
