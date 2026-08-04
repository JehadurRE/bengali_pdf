import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'bengali_text.dart';

/// Bengali-aware PDF table with validated rectangular rows.
///
/// Deprecated because its cells use the nominal-glyph text path. Compose a
/// `pw.Table` with widgets from `BengaliPdfTextBuilder.build` instead.
@Deprecated('Compose pw.Table cells with BengaliPdfTextBuilder.build.')
class BengaliTable extends pw.StatelessWidget {
  /// Creates a table whose first row is optionally styled as a header.
  BengaliTable({
    required this.data,
    required this.bengaliFont,
    this.generalFont,
    this.hasHeader = true,
    this.fontSize = 12,
    this.headerColor = PdfColors.grey300,
    this.borderColor = PdfColors.grey,
    this.cellPadding = const pw.EdgeInsets.all(6),
    this.cellAlignment = pw.Alignment.centerLeft,
    this.headerTextAlign = pw.TextAlign.center,
    this.columnWidths,
    this.style,
    this.bengaliStyle,
  });

  /// Table rows.
  final List<List<String>> data;

  /// Bengali font.
  final pw.Font bengaliFont;

  /// Other-script font.
  final pw.Font? generalFont;

  /// Whether the first row is a header.
  final bool hasHeader;

  /// Default font size.
  final double fontSize;

  /// Header background.
  final PdfColor headerColor;

  /// Border color.
  final PdfColor borderColor;

  /// Cell padding.
  final pw.EdgeInsets cellPadding;

  /// Body-cell alignment.
  final pw.Alignment cellAlignment;

  /// Header text alignment.
  final pw.TextAlign headerTextAlign;

  /// Optional column sizing.
  final Map<int, pw.TableColumnWidth>? columnWidths;

  /// Body style.
  final pw.TextStyle? style;

  /// Bengali body style.
  final pw.TextStyle? bengaliStyle;

  void _validate() {
    if (data.isEmpty) return;
    final width = data.first.length;
    if (width == 0 || data.any((row) => row.length != width)) {
      throw ArgumentError.value(
        data,
        'data',
        'Rows must be non-empty and rectangular.',
      );
    }
  }

  pw.Widget _cell(String text, {required bool header}) => pw.Padding(
    padding: cellPadding,
    child: pw.Align(
      alignment: header ? pw.Alignment.center : cellAlignment,
      child: BengaliText(
        text,
        bengaliFont: bengaliFont,
        generalFont: generalFont,
        fontSize: fontSize,
        fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
        textAlign: header ? headerTextAlign : pw.TextAlign.start,
        style: style,
        bengaliStyle: bengaliStyle,
      ),
    ),
  );

  @override
  pw.Widget build(pw.Context context) {
    _validate();
    if (data.isEmpty) return pw.SizedBox();
    return pw.Table(
      border: pw.TableBorder.all(color: borderColor),
      columnWidths: columnWidths,
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        for (var index = 0; index < data.length; index++)
          pw.TableRow(
            decoration: hasHeader && index == 0
                ? pw.BoxDecoration(color: headerColor)
                : null,
            children: [
              for (final value in data[index])
                _cell(value, header: hasHeader && index == 0),
            ],
          ),
      ],
    );
  }
}
