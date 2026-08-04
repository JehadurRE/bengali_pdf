import 'package:flutter/services.dart';

import '../bengali_font.dart';
import '../font_loader.dart';

/// Loads a Bengali TTF/OTF face from a Flutter asset bundle.
class AssetBengaliFontProvider implements BengaliFontLoader {
  /// Creates an asset provider.
  const AssetBengaliFontProvider(this.assetPath, {this.bundle});

  /// Asset key declared by the application or package.
  final String assetPath;

  /// Optional bundle, primarily for tests and custom asset scopes.
  final AssetBundle? bundle;

  @override
  Future<Uint8List> load(BengaliFontDescriptor descriptor) async {
    try {
      final data = await (bundle ?? rootBundle).load(assetPath);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (error) {
      throw BengaliFontException(
        'Unable to load font asset "$assetPath". Declare it under flutter/assets.',
        cause: error,
      );
    }
  }
}
