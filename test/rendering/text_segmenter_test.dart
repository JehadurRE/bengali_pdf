import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BengaliTextSegmenter', () {
    test('preserves mixed text exactly', () {
      const input = 'Hello বাংলাদেশ ১২৩।\nNext';
      final segments = BengaliTextSegmenter.segment(input);
      expect(segments.map((segment) => segment.text).join(), input);
      expect(segments, const [
        BengaliTextSegment('Hello ', BengaliScript.other),
        BengaliTextSegment('বাংলাদেশ', BengaliScript.bengali),
        BengaliTextSegment(' ', BengaliScript.other),
        BengaliTextSegment('১২৩।', BengaliScript.bengali),
        BengaliTextSegment('\nNext', BengaliScript.other),
      ]);
    });

    test('keeps joiners attached to a Bengali segment', () {
      const input = 'র\u200d্য র\u200c্য';
      final segments = BengaliTextSegmenter.segment(input);
      expect(segments.map((segment) => segment.text).join(), input);
      expect(segments.first.script, BengaliScript.bengali);
    });

    test('does not split surrogate-pair emoji', () {
      const input = 'বাংলা🙂text';
      final segments = BengaliTextSegmenter.segment(input);
      expect(segments.map((segment) => segment.text).join(), input);
      expect(segments.last.text, '🙂text');
    });

    test('handles empty text', () {
      expect(BengaliTextSegmenter.segment(''), isEmpty);
    });
  });
}
