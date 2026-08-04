/// Deprecated compatibility names for applications migrating from
/// `package:bangla_pdf`.
///
/// New code should import `package:bengali_pdf/bengali_pdf.dart` and use the
/// `Bengali*` names directly.
library;

// Compatibility classes deliberately mirror upstream's generic names.
// ignore_for_file: public_member_api_docs, use_super_parameters

import 'package:pdf/widgets.dart' as pw;

import 'bengali_pdf.dart';

@Deprecated('Use BengaliText from package:bengali_pdf/bengali_pdf.dart.')
class Text extends BengaliText {
  Text(
    super.text, {
    required pw.Font banglaFont,
    pw.Font? generalFont,
    super.fontSize,
    super.fontWeight,
    super.color,
    super.textAlign,
    super.textDirection,
    super.softWrap,
    super.tightBounds,
    super.textScaleFactor,
    super.maxLines,
    super.overflow,
    super.style,
    pw.TextStyle? banglaStyle,
  }) : super(
         bengaliFont: banglaFont,
         generalFont: generalFont,
         bengaliStyle: banglaStyle,
       );
}

@Deprecated('Use BengaliTextSpan.')
class TextSpan extends BengaliTextSpan {
  const TextSpan(super.text, {pw.TextStyle? style, pw.TextStyle? banglaStyle})
    : super(style: style, bengaliStyle: banglaStyle);
}

@Deprecated('Use BengaliRichText.')
class RichText extends BengaliRichText {
  RichText({
    required List<TextSpan> spans,
    required pw.Font banglaFont,
    pw.Font? generalFont,
    pw.TextAlign textAlign = pw.TextAlign.start,
  }) : super(
         spans: spans,
         bengaliFont: banglaFont,
         generalFont: generalFont,
         textAlign: textAlign,
       );
}

@Deprecated('Use BengaliHeader.')
class Header extends BengaliHeader {
  Header(
    super.text, {
    required pw.Font banglaFont,
    pw.Font? generalFont,
    super.fontSize,
    super.style,
    pw.TextStyle? banglaStyle,
  }) : super(
         bengaliFont: banglaFont,
         generalFont: generalFont,
         bengaliStyle: banglaStyle,
       );
}

@Deprecated('Use BengaliParagraph.')
class Paragraph extends BengaliParagraph {
  Paragraph(
    super.text, {
    required pw.Font banglaFont,
    pw.Font? generalFont,
    super.fontSize,
    super.textAlign,
    super.style,
    pw.TextStyle? banglaStyle,
  }) : super(
         bengaliFont: banglaFont,
         generalFont: generalFont,
         bengaliStyle: banglaStyle,
       );
}

@Deprecated('Use BengaliBulletList.')
class BulletList extends BengaliBulletList {
  BulletList({
    required super.items,
    required pw.Font banglaFont,
    pw.Font? generalFont,
    super.bullet,
    super.fontSize,
    super.color,
    super.style,
    pw.TextStyle? banglaStyle,
  }) : super(
         bengaliFont: banglaFont,
         generalFont: generalFont,
         bengaliStyle: banglaStyle,
       );
}

@Deprecated('Use BengaliTable.')
class Table extends BengaliTable {
  Table({
    required super.data,
    required pw.Font banglaFont,
    pw.Font? generalFont,
    super.fontSize,
    super.headerColor,
    super.borderColor,
    super.cellPadding,
    super.cellAlignment,
    super.columnWidths,
    super.style,
    pw.TextStyle? banglaStyle,
  }) : super(
         bengaliFont: banglaFont,
         generalFont: generalFont,
         bengaliStyle: banglaStyle,
       );
}
