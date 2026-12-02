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
/// never split. Each cluster is written as one selectable unit: an invisible
/// Unicode anchor as wide as the cluster's shaped advance, followed by the
/// visible glyphs at their exact HarfBuzz offsets, so viewers get gap-free
/// text geometry for selection, copying, search, and highlighting.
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

  /// Paints the shaped glyphs and the invisible Unicode text layer at the
  /// laid-out position.
  @override
  void paint(pw.Context context) {
    super.paint(context);
    final pdfFont = font.resolve(context);
    final scale = fontSize / run.unitsPerEm;
    final lineHeight =
        (pdfFont.ascent - pdfFont.descent) * fontSize * lineSpacing;
    var baseline = box!.top - pdfFont.ascent * fontSize;

    context.canvas.setFillColor(color);
    for (final line in _lines) {
      final units = <_TextUnit>[];
      var penX = box!.left;
      var penY = baseline;
      for (final cluster in line.clusters) {
        final source = run.sourceText.substring(
          cluster.sourceStart,
          cluster.sourceEnd,
        );
        if (source == '\n' || source == '\r\n') {
          continue;
        }
        final advance = _clusterWidth(cluster) * scale;
        // A cluster without its own advance (for example a stand-alone
        // ZWNJ, or a conjunct part HarfBuzz reports as a separate cluster
        // that is drawn back over the previous one) joins the preceding
        // unit. Otherwise viewers see a zero-width character and either
        // drop it or break the word around it.
        final unit = units.isNotEmpty && (advance == 0 || _isJoinerOnly(source))
            ? units.last
            : (units..add(_TextUnit(penX, penY))).last;
        unit.text.write(source);
        unit.advance += advance;
        for (final glyph in cluster.glyphs) {
          unit.glyphIds.add(glyph.glyphId);
          unit.positions.add((
            penX + glyph.xOffset * scale - unit.x,
            penY + glyph.yOffset * scale - unit.y,
          ));
          penX += glyph.xAdvance * scale;
          penY += glyph.yAdvance * scale;
        }
      }
      for (final unit in units) {
        final encoded = pdfFont.encodeUnit(
          text: unit.text.toString(),
          advance: unit.advance,
          fontSize: fontSize,
          glyphIds: unit.glyphIds,
          positions: unit.positions,
        );
        context.canvas.drawString(pdfFont, fontSize, encoded, unit.x, unit.y);
      }
      baseline -= lineHeight;
    }
  }

  static bool _isJoinerOnly(String source) =>
      source.runes.every((rune) => rune == 0x200c || rune == 0x200d);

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

class _TextUnit {
  _TextUnit(this.x, this.y);

  final double x;
  final double y;
  final StringBuffer text = StringBuffer();
  double advance = 0;
  final List<int> glyphIds = <int>[];
  final List<(double, double)> positions = <(double, double)>[];
}

class _ShapedLine {
  const _ShapedLine(this.clusters, this.width);

  final List<BengaliShapedCluster> clusters;
  final double width;
}
