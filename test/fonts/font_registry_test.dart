import 'package:bengali_pdf/bengali_pdf.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _CountingLoader implements BengaliFontLoader {
  _CountingLoader(this.bytes);

  final Uint8List bytes;
  int calls = 0;

  @override
  Future<Uint8List> load(BengaliFontDescriptor descriptor) async {
    calls++;
    return bytes;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registry deduplicates concurrent loads', () async {
    final data = await rootBundle.load(
      'packages/bengali_pdf/assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf',
    );
    final loader = _CountingLoader(data.buffer.asUint8List());
    final registry = BengaliFontRegistry();
    const descriptor = BengaliFontDescriptor(family: 'Test', source: 'test');

    final fonts = await Future.wait([
      registry.load(descriptor, loader),
      registry.load(descriptor, loader),
    ]);

    expect(loader.calls, 1);
    expect(identical(fonts[0], fonts[1]), isTrue);
    expect(registry.length, 1);
  });
}
