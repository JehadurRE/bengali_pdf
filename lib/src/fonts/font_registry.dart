import 'bengali_font.dart';
import 'font_loader.dart';

/// Deduplicates concurrent font loads and caches parsed PDF fonts.
class BengaliFontRegistry {
  /// Creates an empty registry.
  BengaliFontRegistry();

  final Map<String, Future<BengaliFont>> _cache = {};

  /// Loads and caches a face using [loader].
  Future<BengaliFont> load(
    BengaliFontDescriptor descriptor,
    BengaliFontLoader loader,
  ) {
    return _cache.putIfAbsent(descriptor.cacheKey, () async {
      try {
        final bytes = await loader.load(descriptor);
        validateFontBytes(bytes);
        return BengaliFont(descriptor: descriptor, bytes: bytes);
      } catch (error) {
        await _cache.remove(descriptor.cacheKey);
        if (error is BengaliFontException) rethrow;
        throw BengaliFontException(
          'Failed to load ${descriptor.family} ${descriptor.weight.value}.',
          cause: error,
        );
      }
    });
  }

  /// Removes cached faces. Useful for tests or bounded-lifetime registries.
  void clear() => _cache.clear();

  /// Number of in-flight or loaded faces.
  int get length => _cache.length;
}
