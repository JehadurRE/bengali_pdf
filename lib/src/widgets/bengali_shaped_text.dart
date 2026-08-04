import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../pdf/shaped_pdf_font.dart';
import '../shaping/bengali_shaping.dart';

/// Searchable and selectable PDF text rendered from an OpenType-shaped glyph
/// run.
///
/// The widget paints HarfBuzz glyph IDs at their exact advances and offsets.
/// It wraps only at shaped-cluster boundaries, preferring whitespace and
/// explicit newlines, so Bengali conjuncts and combining-mark clusters are
/// never split. A hidden logical text layer supplies selection, copying,
/// search, and highlight geometry while the shaped glyph layer supplies the
/// visible output.
class BengaliShapedText extends pw.Widget {
  /// Creates a shaped text widget.
  BengaliShapedText({
    required this.run,
    required this.font,
    this.fontSize = 14,
    this.color = PdfColors.black,
    this.lineSpacing = 1.2,
    this.softWrap = true,
  }) : assert(fontSize > 0),
       assert(lineSpacing > 0);

  /// Pre-shaped text in font design units.
  final BengaliShapedRun run;

  /// Font bridge created from the exact face bytes used for shaping.
  final BengaliShapedFont font;

  /// Output font size in PDF points.
  final double fontSize;

  /// Glyph fill color.
  final PdfColor color;

  /// Line-height multiplier.
  final double lineSpacing;

  /// Whether shaped clusters may wrap to additional lines.
  final bool softWrap;

  List<_ShapedLine> _lines = const <_ShapedLine>[];

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    final scale = fontSize / run.unitsPerEm;
    final pdfFont = font.resolve(context);
    final naturalLineHeight =
        (pdfFont.ascent - pdfFont.descent) * fontSize * lineSpacing;
    final maximumWidth = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : double.infinity;
    _lines = _wrap(run.clusters, maximumWidth, scale);
    final naturalWidth = _lines.fold<double>(
      0,
      (width, line) => line.width > width ? line.width : width,
    );
    final naturalHeight = naturalLineHeight * _lines.length;
    box = constraints.constrainRect(width: naturalWidth, height: naturalHeight);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final pdfFont = font.resolve(context);
    final logicalFont = font.resolveLogical(context);
    final scale = fontSize / run.unitsPerEm;
    final lineHeight =
        (pdfFont.ascent - pdfFont.descent) * fontSize * lineSpacing;
    var baseline = box!.top - pdfFont.ascent * fontSize;

    context.canvas.setFillColor(color);
    for (final line in _lines) {
      var penX = box!.left;
      var penY = baseline;
      final lineText = line.clusters
          .map(
            (cluster) => run.sourceText.substring(
              cluster.sourceStart,
              cluster.sourceEnd,
            ),
          )
          .where((source) => source != '\n' && source != '\r\n')
          .join();
      final lineGlyphs = line.clusters
          .expand((cluster) => cluster.glyphs)
          .toList(growable: false);
      final lineCids = pdfFont.registerPositionedRun(
        lineGlyphs.map((glyph) => glyph.glyphId).toList(growable: false),
      );
      if (lineText.isNotEmpty) {
        final logicalWidth =
            logicalFont.stringMetrics(lineText).width * fontSize;
        context.canvas.drawString(
          logicalFont,
          fontSize,
          lineText,
          box!.left,
          baseline,
          scale: logicalWidth > 0 && line.width > 0
              ? line.width / logicalWidth
              : 1,
          mode: PdfTextRenderingMode.invisible,
        );
        // Text rendering mode is part of the PDF graphics state. Reset it
        // explicitly so the following HarfBuzz glyph operations are visible.
        context.canvas.reset();
        context.canvas.setFillColor(color);
      }
      var lineGlyphIndex = 0;
      for (final cluster in line.clusters) {
        final source = run.sourceText.substring(
          cluster.sourceStart,
          cluster.sourceEnd,
        );
        if (source == '\n' || source == '\r\n') {
          continue;
        }
        for (final glyph in cluster.glyphs) {
          final cid = lineCids[lineGlyphIndex++];
          context.canvas.drawString(
            pdfFont,
            fontSize,
            pdfFont.encodeCid(cid),
            penX + glyph.xOffset * scale,
            penY + glyph.yOffset * scale,
          );
          penX += glyph.xAdvance * scale;
          penY += glyph.yAdvance * scale;
        }
      }
      baseline -= lineHeight;
    }
  }

  List<_ShapedLine> _wrap(
    List<BengaliShapedCluster> clusters,
    double maximumWidth,
    double scale,
  ) {
    if (clusters.isEmpty) {
      return const <_ShapedLine>[_ShapedLine(<BengaliShapedCluster>[], 0)];
    }
    if (!softWrap || maximumWidth == double.infinity) {
      return _splitNewlines(clusters, scale);
    }

    final lines = <_ShapedLine>[];
    var pending = <BengaliShapedCluster>[];
    var pendingWidth = 0.0;
    var lastBreak = -1;

    void commit(int end) {
      final lineClusters = pending.sublist(0, end);
      lines.add(_ShapedLine(lineClusters, _width(lineClusters, scale)));
      pending = pending.sublist(end);
      pendingWidth = _width(pending, scale);
      lastBreak = _lastWhitespace(pending);
    }

    for (final cluster in clusters) {
      final source = run.sourceText.substring(
        cluster.sourceStart,
        cluster.sourceEnd,
      );
      if (source.contains('\n')) {
        if (pending.isNotEmpty) {
          commit(pending.length);
        } else {
          lines.add(const _ShapedLine(<BengaliShapedCluster>[], 0));
        }
        continue;
      }

      final clusterWidth = _clusterWidth(cluster) * scale;
      if (pending.isNotEmpty && pendingWidth + clusterWidth > maximumWidth) {
        if (lastBreak >= 0) {
          commit(lastBreak + 1);
          while (pending.isNotEmpty && _isWhitespace(pending.first)) {
            pending.removeAt(0);
          }
          pendingWidth = _width(pending, scale);
          lastBreak = _lastWhitespace(pending);
        } else {
          commit(pending.length);
        }
      }
      pending.add(cluster);
      pendingWidth += clusterWidth;
      if (_isWhitespace(cluster)) {
        lastBreak = pending.length - 1;
      }
    }
    if (pending.isNotEmpty || lines.isEmpty) {
      lines.add(_ShapedLine(pending, pendingWidth));
    }
    return List<_ShapedLine>.unmodifiable(lines);
  }

  List<_ShapedLine> _splitNewlines(
    List<BengaliShapedCluster> clusters,
    double scale,
  ) {
    final lines = <_ShapedLine>[];
    var current = <BengaliShapedCluster>[];
    for (final cluster in clusters) {
      final source = run.sourceText.substring(
        cluster.sourceStart,
        cluster.sourceEnd,
      );
      if (source.contains('\n')) {
        lines.add(_ShapedLine(current, _width(current, scale)));
        current = <BengaliShapedCluster>[];
      } else {
        current.add(cluster);
      }
    }
    lines.add(_ShapedLine(current, _width(current, scale)));
    return List<_ShapedLine>.unmodifiable(lines);
  }

  bool _isWhitespace(BengaliShapedCluster cluster) => run.sourceText
      .substring(cluster.sourceStart, cluster.sourceEnd)
      .trim()
      .isEmpty;

  int _lastWhitespace(List<BengaliShapedCluster> clusters) {
    for (var index = clusters.length - 1; index >= 0; index--) {
      if (_isWhitespace(clusters[index])) {
        return index;
      }
    }
    return -1;
  }

  static double _clusterWidth(BengaliShapedCluster cluster) =>
      cluster.glyphs.fold<double>(0, (width, glyph) => width + glyph.xAdvance);

  static double _width(List<BengaliShapedCluster> clusters, double scale) =>
      clusters.fold<double>(
        0,
        (width, cluster) => width + _clusterWidth(cluster),
      ) *
      scale;
}

class _ShapedLine {
  const _ShapedLine(this.clusters, this.width);

  final List<BengaliShapedCluster> clusters;
  final double width;
}
