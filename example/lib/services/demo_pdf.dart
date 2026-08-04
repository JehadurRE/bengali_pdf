import 'dart:typed_data';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds the HarfBuzz-shaped PDF displayed by the example application.
Future<Uint8List> buildBengaliPdf(PdfPageFormat format) async {
  final registry = BengaliFontRegistry();
  final noto =
      await BundledBengaliFonts.loadNotoSansBengali(registry: registry);
  final text = BengaliPdfTextBuilder(font: noto);
  final pdf = pw.Document(
    title: 'Bengali PDF Professional Example',
    author: 'JehadurRE',
  );

  final title = await text.build(
    'পেশাদার বাংলা PDF',
    fontSize: 24,
    color: PdfColors.indigo900,
  );
  final introduction = await text.build(
    'এই প্যাকেজ বাংলা ইউনিকোড, সংখ্যা ১২৩৪৫ এবং টাকার চিহ্ন ৳ সঠিক '
    'OpenType গ্লিফে মুদ্রণ করে। মূল ইউনিকোড নির্বাচন, কপি ও অনুসন্ধানের '
    'জন্য PDF-এ সংরক্ষিত থাকে।',
    fontSize: 14,
  );
  final conjuncts = await text.build(
    'যুক্তাক্ষর যাচাই: ক্ষ জ্ঞ ত্র শ্র র্য ক্র গ্র প্র ব্র স্ত্র।',
    fontSize: 15,
  );
  final vowels = await text.build(
    'কারচিহ্ন যাচাই: কি কী কু কূ কে কৈ কো কৌ।',
    fontSize: 15,
  );
  final wrapped = await text.build(
    'লাইন ভাঙার সময় কোনো যুক্তাক্ষর বা কারচিহ্নের HarfBuzz ক্লাস্টার '
    'ভাঙা হয় না। দীর্ঘ অনুচ্ছেদটি শুধু নিরাপদ ক্লাস্টার সীমায় পরবর্তী '
    'লাইনে যায়।',
    fontSize: 14,
  );
  final mixedBengali = await text.build('বাংলাদেশ', fontSize: 15);

  final featureItems = await Future.wait([
    text.build('নেটিভ HarfBuzz GSUB/GPOS shaping', fontSize: 13),
    text.build('সার্চযোগ্য Type 0 PDF font embedding', fontSize: 13),
    text.build('ক্লাস্টার-নিরাপদ বহু-লাইন wrapping', fontSize: 13),
    text.build('অফলাইন Noto Sans Bengali font', fontSize: 13),
  ]);

  final tableRows = await Future.wait([
    Future.wait([
      text.build('পণ্য', fontSize: 12),
      text.build('পরিমাণ', fontSize: 12),
      text.build('মূল্য', fontSize: 12),
    ]),
    Future.wait([
      text.build('কফি', fontSize: 12),
      text.build('২', fontSize: 12),
      text.build('৳২৫০', fontSize: 12),
    ]),
    Future.wait([
      text.build('চা', fontSize: 12),
      text.build('৩', fontSize: 12),
      text.build('৳১৮০', fontSize: 12),
    ]),
    Future.wait([
      text.build('মোট', fontSize: 12),
      text.build('৫', fontSize: 12),
      text.build('৳৪৩০', fontSize: 12),
    ]),
  ]);

  pdf.addPage(
    pw.MultiPage(
      pageFormat: format,
      margin: const pw.EdgeInsets.all(36),
      build: (context) => [
        title,
        pw.SizedBox(height: 4),
        pw.Text(
          'Professional Bengali PDF — HarfBuzz native pipeline',
          style: pw.TextStyle(
            fontSize: 12,
            color: PdfColors.grey700,
          ),
        ),
        pw.Divider(color: PdfColors.indigo200),
        pw.SizedBox(height: 8),
        introduction,
        pw.SizedBox(height: 16),
        conjuncts,
        pw.SizedBox(height: 8),
        vowels,
        pw.SizedBox(height: 16),
        pw.Container(
          width: 360,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            border: pw.Border.all(color: PdfColors.grey400),
          ),
          child: wrapped,
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          'Native release capabilities',
          style: pw.TextStyle(
            fontSize: 15,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),
        for (final item in featureItems)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 5),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('•  '),
                pw.Expanded(child: item),
              ],
            ),
          ),
        pw.SizedBox(height: 16),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey500),
          defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            for (var rowIndex = 0; rowIndex < tableRows.length; rowIndex++)
              pw.TableRow(
                decoration: rowIndex == 0
                    ? const pw.BoxDecoration(color: PdfColors.indigo100)
                    : null,
                children: [
                  for (final cell in tableRows[rowIndex])
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(7),
                      child: cell,
                    ),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Mixed script remains explicit: ',
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        ),
        pw.Row(
          children: [
            mixedBengali,
            pw.Text(' 2026 — native PDF validation'),
          ],
        ),
      ],
    ),
  );

  return pdf.save();
}
