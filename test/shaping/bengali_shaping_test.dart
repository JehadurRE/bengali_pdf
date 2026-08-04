import 'dart:typed_data';

import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BengaliShapedRun', () {
    test('maps UTF-8 HarfBuzz clusters to UTF-16 source ranges', () {
      final run = BengaliShapedRun(
        sourceText: 'Aক্ষ😀',
        direction: BengaliTextDirection.leftToRight,
        unitsPerEm: 1000,
        glyphs: const <BengaliShapedGlyph>[
          BengaliShapedGlyph(
            glyphId: 10,
            cluster: 0,
            xAdvance: 500,
            yAdvance: 0,
            xOffset: 0,
            yOffset: 0,
          ),
          BengaliShapedGlyph(
            glyphId: 42,
            cluster: 1,
            xAdvance: 700,
            yAdvance: 0,
            xOffset: 0,
            yOffset: 0,
          ),
          BengaliShapedGlyph(
            glyphId: 99,
            cluster: 10,
            xAdvance: 1000,
            yAdvance: 0,
            xOffset: 0,
            yOffset: 0,
          ),
        ],
      );

      expect(
        run.clusters
            .map(
              (cluster) => run.sourceText.substring(
                cluster.sourceStart,
                cluster.sourceEnd,
              ),
            )
            .toList(),
        <String>['A', 'ক্ষ', '😀'],
      );
      expect(run.xAdvance, 2200);
    });

    test('groups multiple marks into their source cluster', () {
      final run = BengaliShapedRun(
        sourceText: 'কি',
        direction: BengaliTextDirection.leftToRight,
        unitsPerEm: 1000,
        glyphs: const <BengaliShapedGlyph>[
          BengaliShapedGlyph(
            glyphId: 7,
            cluster: 0,
            xAdvance: 0,
            yAdvance: 0,
            xOffset: -120,
            yOffset: 30,
          ),
          BengaliShapedGlyph(
            glyphId: 5,
            cluster: 0,
            xAdvance: 610,
            yAdvance: 0,
            xOffset: 0,
            yOffset: 0,
          ),
        ],
      );

      expect(run.clusters, hasLength(1));
      expect(run.clusters.single.sourceStart, 0);
      expect(run.clusters.single.sourceEnd, 2);
      expect(run.clusters.single.glyphs, hasLength(2));
    });

    test('rejects cluster offsets inside a UTF-8 sequence', () {
      expect(
        () => BengaliShapedRun(
          sourceText: 'ক',
          direction: BengaliTextDirection.leftToRight,
          unitsPerEm: 1000,
          glyphs: const <BengaliShapedGlyph>[
            BengaliShapedGlyph(
              glyphId: 1,
              cluster: 1,
              xAdvance: 500,
              yAdvance: 0,
              xOffset: 0,
              yOffset: 0,
            ),
          ],
        ).clusters,
        throwsArgumentError,
      );
    });
  });

  test('shaping request retains the exact font bytes and metadata', () {
    final font = BengaliFont(
      descriptor: const BengaliFontDescriptor(family: 'Test'),
      bytes: Uint8List.fromList(<int>[0, 1, 0, 0]),
    );
    final request = BengaliShapingRequest(text: 'বাংলা', font: font);

    expect(request.text, 'বাংলা');
    expect(request.script, 'Beng');
    expect(request.language, 'bn');
    expect(request.font.bytes, <int>[0, 1, 0, 0]);
  });
}
