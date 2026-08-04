import 'dart:io';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('writes the manual Bengali rendering validation PDF', () async {
    final data = await rootBundle.load(
      'packages/bengali_pdf/assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    );
    final font = pw.Font.ttf(data);
    final document = pw.Document(
      title: 'bengali_pdf rendering validation',
      author: 'JehadurRE',
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (_) => [
          BengaliHeader(
            'বাংলা PDF রেন্ডারিং যাচাই',
            bengaliFont: font,
            fontSize: 24,
          ),
          BengaliParagraph(
            'স্বরবর্ণ: অ আ ই ঈ উ ঊ ঋ এ ঐ ও ঔ\n'
            'ব্যঞ্জনবর্ণ: ক খ গ ঘ ঙ চ ছ জ ঝ ঞ ট ঠ ড ঢ ণ ত থ দ ধ ন প ফ ব ভ ম য র ল শ ষ স হ\n'
            'কারচিহ্ন: কা কি কী কু কূ কৃ কে কৈ কো কৌ\n'
            'যুক্তাক্ষর: ক্ষ জ্ঞ ত্র শ্র র্য ক্র গ্র প্র ব্র স্ত্র\n'
            'সংখ্যা: ০ ১ ২ ৩ ৪ ৫ ৬ ৭ ৮ ৯ · মূল্য ৳৫০০।',
            bengaliFont: font,
            fontSize: 15,
          ),
          BengaliText(
            'Mixed script: বাংলা, English, 2026 — একই লাইনে।\n'
            'Joiners: র\u200d্য এবং র\u200c্য।',
            bengaliFont: font,
            fontSize: 15,
          ),
          pw.SizedBox(height: 18),
          BengaliTable(
            bengaliFont: font,
            data: const [
              ['পণ্য', 'পরিমাণ', 'মূল্য'],
              ['চা', '৩', '৳১৮০'],
              ['কফি', '২', '৳২৫০'],
            ],
          ),
        ],
      ),
    );

    final output = File('outputs/bengali_pdf_validation.pdf');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(await document.save(), flush: true);
    expect(await output.length(), greaterThan(1000));
  });
}
