import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rejects non-rectangular table data during PDF layout', () async {
    final data = await rootBundle.load(
      'packages/bengali_pdf/assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    );
    final font = pw.Font.ttf(data);
    final document = pw.Document()
      ..addPage(
        pw.Page(
          build: (context) => BengaliTable(
            data: const [
              ['ক', 'খ'],
              ['গ'],
            ],
            bengaliFont: font,
          ),
        ),
      );

    expect(document.save, throwsArgumentError);
  });
}
