import 'dart:typed_data';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('font validation', () {
    test('rejects truncated data', () {
      expect(
        () => validateFontBytes(Uint8List(4)),
        throwsA(isA<BengaliFontException>()),
      );
    });

    test('rejects unsupported signatures', () {
      final bytes = Uint8List.fromList('NOT_A_FONT!!'.codeUnits);
      expect(
        () => validateFontBytes(bytes),
        throwsA(isA<BengaliFontException>()),
      );
    });
  });
}
