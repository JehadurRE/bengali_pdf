import '../bengali_font.dart';
import '../font_family.dart';
import '../font_registry.dart';
import 'asset_font_provider.dart';

/// Access to the bundled, OFL-licensed Noto Sans Bengali variable font.
class BundledBengaliFonts {
  BundledBengaliFonts._();

  /// Package asset containing the unmodified Google Fonts binary.
  static const notoSansBengaliAsset =
      'packages/bengali_pdf/assets/fonts/noto_sans_bengali/NotoSansBengali-Variable.ttf';

  /// Bundled family metadata.
  static const notoSansBengali = BengaliFontFamily(
    name: 'Noto Sans Bengali',
    weights: {
      BengaliFontWeight.thin,
      BengaliFontWeight.extraLight,
      BengaliFontWeight.light,
      BengaliFontWeight.regular,
      BengaliFontWeight.medium,
      BengaliFontWeight.semiBold,
      BengaliFontWeight.bold,
      BengaliFontWeight.extraBold,
      BengaliFontWeight.black,
    },
    license: 'OFL-1.1',
  );

  /// Loads the bundled Noto Sans Bengali variable font.
  ///
  /// `package:pdf` currently receives the same variable binary for every
  /// requested weight. Callers should still set `pw.FontWeight` in text style.
  static Future<BengaliFont> loadNotoSansBengali({
    required BengaliFontRegistry registry,
    BengaliFontWeight weight = BengaliFontWeight.regular,
  }) {
    final descriptor = BengaliFontDescriptor(
      family: notoSansBengali.name,
      weight: weight,
      source: 'bundled:noto-sans-bengali',
    );
    return registry.load(
      descriptor,
      const AssetBengaliFontProvider(notoSansBengaliAsset),
    );
  }
}
