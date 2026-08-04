import 'package:bengali_pdf_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the Bengali PDF preview screen', (tester) async {
    await tester.pumpWidget(const BengaliPdfExampleApp());
    await tester.pump();

    expect(find.text('bengali_pdf — JehadurRE'), findsOneWidget);
    expect(find.byType(BengaliPdfPreviewScreen), findsOneWidget);
  });
}
