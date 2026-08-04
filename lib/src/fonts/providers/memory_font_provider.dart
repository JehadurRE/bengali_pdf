import 'dart:typed_data';

import '../bengali_font.dart';
import '../font_loader.dart';

/// Supplies a font face directly from application-owned bytes.
class MemoryBengaliFontProvider implements BengaliFontLoader {
  /// Creates a memory font provider.
  MemoryBengaliFontProvider(Uint8List bytes)
    : _bytes = Uint8List.fromList(bytes);

  final Uint8List _bytes;

  @override
  Future<Uint8List> load(BengaliFontDescriptor descriptor) async {
    return Uint8List.fromList(_bytes);
  }
}
