import 'bengali_shaping.dart';

/// Placeholder used on platforms without `dart:ffi`.
///
/// Bengali PDF shaping currently requires the native HarfBuzz backend. Web is
/// intentionally unsupported until an equivalent WebAssembly backend is
/// shipped and validated.
final class HarfBuzzBengaliTextShaper implements BengaliTextShaper {
  /// Creates the unsupported-platform placeholder.
  const HarfBuzzBengaliTextShaper();

  @override
  Future<BengaliShapedRun> shape(BengaliShapingRequest request) {
    throw UnsupportedError(
      'Bengali HarfBuzz shaping is not available on this platform. '
      'Use Android, iOS, Linux, macOS, or Windows.',
    );
  }
}
