import 'bengali_font.dart';

/// Describes a font family and the faces a provider can supply.
class BengaliFontFamily {
  /// Creates a font family declaration.
  const BengaliFontFamily({
    required this.name,
    required this.weights,
    this.hasItalic = false,
    this.license,
  });

  /// Public family name.
  final String name;

  /// Available upright weights.
  final Set<BengaliFontWeight> weights;

  /// Whether true italic faces are available.
  final bool hasItalic;

  /// SPDX identifier or human-readable license.
  final String? license;

  /// Returns the nearest declared weight without pretending a missing face
  /// exists.
  BengaliFontWeight nearestWeight(BengaliFontWeight requested) {
    if (weights.isEmpty) {
      throw const BengaliFontException(
        'The font family has no declared faces.',
      );
    }
    return weights.reduce((left, right) {
      final leftDistance = (left.value - requested.value).abs();
      final rightDistance = (right.value - requested.value).abs();
      return leftDistance <= rightDistance ? left : right;
    });
  }
}
