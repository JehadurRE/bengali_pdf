import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../corpus/bengali_corpus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generates a PDF for the complete Bengali corpus', () async {
    final data = await rootBundle.load(
      'packages/bengali_pdf/assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    );
    final font = pw.Font.ttf(data);
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          for (final sample in bengaliCorpus)
            BengaliText(sample, bengaliFont: font, fontSize: 16),
        ],
      ),
    );

    final bytes = await document.save();
    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
