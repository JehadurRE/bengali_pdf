/// Professional Bengali text and font support for `package:pdf`.
///
/// The main library intentionally exports only namespaced widgets to avoid
/// collisions with Flutter and `package:pdf`. Applications migrating from
/// Applications migrating from the former package can use the legacy
/// compatibility library temporarily.
library;

export 'src/fonts/bengali_font.dart';
export 'src/fonts/font_family.dart';
export 'src/fonts/font_loader.dart';
export 'src/fonts/font_registry.dart';
export 'src/fonts/providers/asset_font_provider.dart';
export 'src/fonts/providers/bundled_font_provider.dart';
export 'src/fonts/providers/memory_font_provider.dart';
export 'src/pdf/shaped_pdf_font.dart';
export 'src/rendering/bengali_renderer.dart';
export 'src/rendering/text_segmenter.dart';
export 'src/shaping/bengali_pdf_text.dart';
export 'src/shaping/bengali_shaping.dart';
export 'src/shaping/harfbuzz_text_shaper.dart';
export 'src/widgets/bengali_bullet_list.dart';
export 'src/widgets/bengali_header.dart';
export 'src/widgets/bengali_paragraph.dart';
export 'src/widgets/bengali_rich_text.dart';
export 'src/widgets/bengali_shaped_text.dart';
export 'src/widgets/bengali_table.dart';
export 'src/widgets/bengali_text.dart';
