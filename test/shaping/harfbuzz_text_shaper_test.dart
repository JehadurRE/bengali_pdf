import 'dart:io';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BengaliFont font;
  const shaper = HarfBuzzBengaliTextShaper();

  setUpAll(() async {
    final bytes = await File(
      'assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    ).readAsBytes();
    font = BengaliFont(
      descriptor: const BengaliFontDescriptor(family: 'Noto Sans Bengali'),
      bytes: bytes,
    );
  });

  test(
    'HarfBuzz shapes Bengali conjuncts instead of nominal characters',
    () async {
      final run = await shaper.shape(
        BengaliShapingRequest(text: 'ক্ষ', font: font),
      );

      expect(run.sourceText, 'ক্ষ');
      expect(run.glyphs, isNotEmpty);
      expect(run.glyphs.length, lessThan(3));
      expect(run.glyphs.every((glyph) => glyph.cluster == 0), isTrue);
      expect(run.clusters.single.sourceStart, 0);
      expect(run.clusters.single.sourceEnd, 3);
    },
  );

  test('HarfBuzz positions Bengali pre-base vowel marks', () async {
    final run = await shaper.shape(
      BengaliShapingRequest(text: 'কি', font: font),
    );

    expect(run.glyphs, isNotEmpty);
    expect(run.xAdvance, greaterThan(0));
    expect(run.clusters.single.sourceStart, 0);
    expect(run.clusters.single.sourceEnd, 2);
  });

  test('HarfBuzz preserves source Unicode for searchable extraction', () async {
    const source = 'বাংলা ক্ষ জ্ঞ ত্র শ্র';
    final run = await shaper.shape(
      BengaliShapingRequest(text: source, font: font),
    );

    final reconstructed = run.clusters
        .map(
          (cluster) => source.substring(cluster.sourceStart, cluster.sourceEnd),
        )
        .join();
    expect(reconstructed, source);
  });
}
