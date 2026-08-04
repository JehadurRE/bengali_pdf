import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:harfbuzz_ffi/harfbuzz_ffi.dart';
import 'package:harfbuzz_ffi/harfbuzz_ffi_bindings.dart';

import 'bengali_shaping.dart';

/// Native HarfBuzz implementation of [BengaliTextShaper].
///
/// The implementation uses the exact bytes and face index from the requested
/// [BengaliShapingRequest.font]. HarfBuzz is compiled as a native code asset by
/// `package:harfbuzz_ffi` on Android, iOS, Linux, macOS, and Windows.
///
/// This backend is intentionally not exported on web, where `dart:ffi` is not
/// available. A WebAssembly backend must implement the same
/// [BengaliTextShaper] interface.
final class HarfBuzzBengaliTextShaper implements BengaliTextShaper {
  /// Creates the native HarfBuzz shaping backend.
  const HarfBuzzBengaliTextShaper();

  @override
  Future<BengaliShapedRun> shape(BengaliShapingRequest request) async {
    final encodedText = utf8.encode(request.text);
    final blob = HarfbuzzBlob.tryFromBytes(request.font.bytes);
    if (blob == null) {
      throw StateError('HarfBuzz could not read the supplied font bytes.');
    }

    final face = hb_face_create(
      blob.asNativeBlob,
      request.font.descriptor.faceIndex,
    );
    final font = hb_font_create(face);
    final buffer = hb_buffer_create();
    try {
      final unitsPerEm = hb_face_get_upem(face);
      if (unitsPerEm <= 0) {
        throw StateError(
          'The supplied font has an invalid units-per-em value.',
        );
      }
      hb_ot_font_set_funcs(font);
      hb_font_set_scale(font, unitsPerEm, unitsPerEm);

      final textPointer = calloc<Char>(encodedText.length + 1);
      try {
        textPointer
            .cast<Uint8>()
            .asTypedList(encodedText.length)
            .setAll(0, encodedText);
        hb_buffer_add_utf8(
          buffer,
          textPointer,
          encodedText.length,
          0,
          encodedText.length,
        );
      } finally {
        calloc.free(textPointer);
      }

      hb_buffer_set_cluster_level(
        buffer,
        hb_buffer_cluster_level_t.HB_BUFFER_CLUSTER_LEVEL_MONOTONE_GRAPHEMES,
      );
      _setSegmentProperties(buffer, request);

      final features = calloc<hb_feature_t>(request.features.length);
      try {
        for (var index = 0; index < request.features.length; index++) {
          final feature = request.features[index];
          final target = (features + index).ref;
          target
            ..tag = _tag(feature.tag)
            ..value = feature.value
            ..start = feature.start
            ..end = feature.end ?? 0xffffffff;
        }
        hb_shape(font, buffer, features, request.features.length);
      } finally {
        calloc.free(features);
      }

      final length = calloc<UnsignedInt>();
      try {
        final infos = hb_buffer_get_glyph_infos(buffer, length);
        final positions = hb_buffer_get_glyph_positions(buffer, length);
        final glyphs = <BengaliShapedGlyph>[];
        for (var index = 0; index < length.value; index++) {
          final info = infos[index];
          final position = positions[index];
          glyphs.add(
            BengaliShapedGlyph(
              glyphId: info.codepoint,
              cluster: info.cluster,
              xAdvance: position.x_advance.toDouble(),
              yAdvance: position.y_advance.toDouble(),
              xOffset: position.x_offset.toDouble(),
              yOffset: position.y_offset.toDouble(),
            ),
          );
        }
        return BengaliShapedRun(
          sourceText: request.text,
          direction: request.direction,
          unitsPerEm: unitsPerEm,
          glyphs: glyphs,
        );
      } finally {
        calloc.free(length);
      }
    } finally {
      hb_buffer_destroy(buffer);
      hb_font_destroy(font);
      hb_face_destroy(face);
      blob.dispose();
    }
  }

  static void _setSegmentProperties(
    Pointer<hb_buffer_t> buffer,
    BengaliShapingRequest request,
  ) {
    final direction = request.direction == BengaliTextDirection.leftToRight
        ? 'ltr'
        : 'rtl';
    final directionPointer = direction.toNativeUtf8();
    final scriptPointer = request.script.toNativeUtf8();
    final languagePointer = request.language.toNativeUtf8();
    try {
      hb_buffer_set_direction(
        buffer,
        hb_direction_from_string(directionPointer.cast(), direction.length),
      );
      hb_buffer_set_script(
        buffer,
        hb_script_from_string(scriptPointer.cast(), request.script.length),
      );
      hb_buffer_set_language(
        buffer,
        hb_language_from_string(
          languagePointer.cast(),
          request.language.length,
        ),
      );
    } finally {
      malloc.free(directionPointer);
      malloc.free(scriptPointer);
      malloc.free(languagePointer);
    }
  }

  static int _tag(String value) {
    final bytes = ascii.encode(value);
    return (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3];
  }
}
