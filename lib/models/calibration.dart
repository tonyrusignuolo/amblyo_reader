import 'dart:ui';

enum LensColor { red, green, cyan }

/// Pure RGB primaries so each lens can fully block one color (anaglyph-style).
/// Red = R only, green = G only, cyan = G+B only — no channel mixing.
Color _primaryColor(LensColor lens, double lightness) {
  final L = (255 * lightness.clamp(0.0, 1.0)).round().clamp(0, 255);
  return switch (lens) {
    LensColor.red => Color.fromRGBO(L, 0, 0, 1),
    LensColor.green => Color.fromRGBO(0, L, 0, 1),
    LensColor.cyan => Color.fromRGBO(0, L, L, 1),
  };
}

/// Lens color is fixed (red/green/cyan). Slider only changes darker ↔ brighter.
/// Colors use pure R/G/B channels for maximum filter separation.
class Calibration {
  const Calibration({
    this.backgroundGray = 0.0,
    this.leftLens = LensColor.red,
    this.rightLens = LensColor.green,
    this.leftLightness = 0.5,
    this.rightLightness = 0.5,
    this.channelStrength = 1.0,
  });

  /// 0 = dark gray background, 1 = white background. Darker often filters better.
  final double backgroundGray;
  final LensColor leftLens;
  final LensColor rightLens;
  /// 0 = darker, 1 = brighter. Same hue (pure channel).
  final double leftLightness;
  final double rightLightness;
  /// 0.5–1.5: push channel toward full (255) for stronger filter effect. 1 = normal.
  final double channelStrength;

  Color get backgroundColor {
    final t = backgroundGray.clamp(0.0, 1.0);
    final g = (40 + (255 - 40) * t).round();
    return Color.fromRGBO(g, g, g, 1);
  }

  Color get leftColor => _primaryColor(
        leftLens,
        (leftLightness * channelStrength).clamp(0.0, 1.0),
      );
  Color get rightColor => _primaryColor(
        rightLens,
        (rightLightness * channelStrength).clamp(0.0, 1.0),
      );

  Color get anchorColor =>
      backgroundGray > 0.5 ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

  Calibration copyWith({
    double? backgroundGray,
    LensColor? leftLens,
    LensColor? rightLens,
    double? leftLightness,
    double? rightLightness,
    double? channelStrength,
  }) =>
      Calibration(
        backgroundGray: backgroundGray ?? this.backgroundGray,
        leftLens: leftLens ?? this.leftLens,
        rightLens: rightLens ?? this.rightLens,
        leftLightness: leftLightness ?? this.leftLightness,
        rightLightness: rightLightness ?? this.rightLightness,
        channelStrength: channelStrength ?? this.channelStrength,
      );

  Map<String, dynamic> toJson() => {
        'backgroundGray': backgroundGray,
        'leftLens': leftLens.name,
        'rightLens': rightLens.name,
        'leftLightness': leftLightness,
        'rightLightness': rightLightness,
        'channelStrength': channelStrength,
      };

  static LensColor _parseLens(String? s) {
    if (s == null) return LensColor.red;
    for (final e in LensColor.values) {
      if (e.name == s) return e;
    }
    return LensColor.red;
  }

  static Calibration fromJson(Map<String, dynamic> json) => Calibration(
        backgroundGray: (json['backgroundGray'] as num?)?.toDouble() ?? 0.0,
        leftLens: _parseLens(json['leftLens'] as String?),
        rightLens: _parseLens(json['rightLens'] as String?),
        leftLightness: (json['leftLightness'] as num?)?.toDouble() ?? 0.5,
        rightLightness: (json['rightLightness'] as num?)?.toDouble() ?? 0.5,
        channelStrength: (json['channelStrength'] as num?)?.toDouble() ?? 1.0,
      );
}
