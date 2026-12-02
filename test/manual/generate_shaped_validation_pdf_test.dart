import 'dart:io';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes the HarfBuzz Bengali validation PDF', () async {
    final bytes = await File(
      'assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    ).readAsBytes();
    final font = BengaliFont(
      descriptor: const BengaliFontDescriptor(family: 'Noto Sans Bengali'),
      bytes: bytes,
    );
    final textBuilder = BengaliPdfTextBuilder(font: font);

    const title = 'বাংলা PDF — HarfBuzz যাচাইকরণ';
    const conjuncts = 'যুক্তাক্ষর: ক্ষ জ্ঞ ত্র শ্র র্য ক্র গ্র প্র ব্র স্ত্র।';
    const vowels = 'কারচিহ্ন: কি কী কু কূ কে কৈ কো কৌ।';
    const paragraph =
        'বাংলা ভাষার সঠিক মুদ্রণে অক্ষর, যুক্তাক্ষর ও কারচিহ্নের অবস্থান অত্যন্ত গুরুত্বপূর্ণ। '
        'এই নথির প্রতিটি বাংলা গ্লিফ HarfBuzz দিয়ে OpenType GSUB/GPOS প্রয়োগ করে তৈরি হয়েছে।';
    const mixed = 'Mixed: বাংলাদেশ 2026 — মূল্য ৳৫০০।';
    const reph = 'রেফ: র্ক কর্ম ধর্ম সূর্য কার্তিক।';
    const joiners = 'যুক্তবর্ণ ভাঙা: ক্\u200cষ র\u200c্য র\u200d্য।';

    final widgets = <pw.Widget>[
      await textBuilder.build(title, fontSize: 24),
      pw.SizedBox(height: 16),
      await textBuilder.build(conjuncts, fontSize: 18),
      pw.SizedBox(height: 12),
      await textBuilder.build(vowels, fontSize: 18),
      pw.SizedBox(height: 12),
      pw.Container(
        width: 330,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey),
        ),
        padding: const pw.EdgeInsets.all(12),
        child: await textBuilder.build(paragraph, fontSize: 15),
      ),
      pw.SizedBox(height: 12),
      await textBuilder.build(mixed, fontSize: 16),
      pw.SizedBox(height: 12),
      await textBuilder.build(reph, fontSize: 18),
      pw.SizedBox(height: 12),
      await textBuilder.build(joiners, fontSize: 18),
    ];

    final document = pw.Document(
      title: 'Bengali PDF HarfBuzz Validation',
      author: 'JehadurRE',
      compress: false,
    );
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: widgets,
        ),
      ),
    );

    final output = File('outputs/bengali_pdf_harfbuzz_validation.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(await document.save());

    expect(await output.exists(), isTrue);
    expect(await output.length(), greaterThan(1000));
  });
}
