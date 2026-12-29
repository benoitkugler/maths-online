import 'package:flutter/widgets.dart';

/// The color tiers a [MathKeyboard] key can adopt.
enum MathKeyboardKeyTier { neutral, function, utility, primary }

/// The idle, hover, and pressed background colors of a single key tier.
@immutable
class MathKeyboardKeyStyle {
  const MathKeyboardKeyStyle({
    required this.color,
    required this.hoverColor,
    required this.pressedColor,
  });

  final Color color;
  final Color hoverColor;
  final Color pressedColor;

  Color resolve({required bool hovered, required bool pressed}) {
    if (pressed) return pressedColor;
    if (hovered) return hoverColor;
    return color;
  }
}

/// The fixed visual appearance of the math keyboard.
@immutable
class MathKeyboardStyle {
  const MathKeyboardStyle({
    required this.backgroundColor,
    required this.borderRadius,
    required this.boxShadow,
    required this.padding,
    required this.horizontalPadding,
    required this.rowSpacing,
    required this.keyBorderRadius,
    required this.keyPadding,
    required this.keyHeight,
    required this.baseFontSize,
    required this.maxTextScaleFactor,
    required this.foregroundColor,
    required this.focusBorderColor,
    required this.focusBorderWidth,
    required this.neutralKey,
    required this.functionKey,
    required this.utilityKey,
    required this.primaryKey,
    this.fontFamily,
    this.largeContentViewerEnabled = true,
    this.largeContentViewerThreshold = 1.6,
    this.largeContentLabelScale = 2.5,
  }) : assert(maxTextScaleFactor >= 1, 'maxTextScaleFactor must be >= 1');

  final Color backgroundColor;
  final BorderRadius borderRadius;
  final List<BoxShadow> boxShadow;
  final EdgeInsets padding;
  final double horizontalPadding;
  final double rowSpacing;
  final BorderRadius keyBorderRadius;
  final EdgeInsets keyPadding;
  final double keyHeight;
  final double baseFontSize;
  final double maxTextScaleFactor;
  final Color foregroundColor;
  final Color focusBorderColor;
  final double focusBorderWidth;
  final String? fontFamily;
  final MathKeyboardKeyStyle neutralKey;
  final MathKeyboardKeyStyle functionKey;
  final MathKeyboardKeyStyle utilityKey;
  final MathKeyboardKeyStyle primaryKey;
  final bool largeContentViewerEnabled;
  final double largeContentViewerThreshold;
  final double largeContentLabelScale;

  static const MathKeyboardStyle fallback = MathKeyboardStyle(
    backgroundColor: Color(0xFF1E2931),
    borderRadius: BorderRadius.all(Radius.circular(24)),
    boxShadow: [
      BoxShadow(
        color: Color(0x40000000),
        offset: Offset(0, 11),
        blurRadius: 7.5,
      ),
    ],
    padding: EdgeInsets.symmetric(vertical: 16),
    horizontalPadding: 16,
    rowSpacing: 4,
    keyBorderRadius: BorderRadius.all(Radius.circular(12)),
    keyPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    keyHeight: 48,
    baseFontSize: 22,
    maxTextScaleFactor: 1,
    foregroundColor: Color(0xFFFFFFFF),
    focusBorderColor: Color(0xFF8ABAFE),
    focusBorderWidth: 2,
    neutralKey: MathKeyboardKeyStyle(
      color: Color(0xFF2A353C),
      hoverColor: Color(0xFF414B51),
      pressedColor: Color(0xFF414B51),
    ),
    functionKey: MathKeyboardKeyStyle(
      color: Color(0xFF414B51),
      hoverColor: Color(0xFF2A353C),
      pressedColor: Color(0xFF2A353C),
    ),
    utilityKey: MathKeyboardKeyStyle(
      color: Color(0xFF798085),
      hoverColor: Color(0xFF414B51),
      pressedColor: Color(0xFF414B51),
    ),
    primaryKey: MathKeyboardKeyStyle(
      color: Color(0xFF0164EC),
      hoverColor: Color(0xFF004BB3),
      pressedColor: Color(0xFF004BB3),
    ),
  );

  MathKeyboardKeyStyle keyStyle(MathKeyboardKeyTier tier) {
    return switch (tier) {
      MathKeyboardKeyTier.neutral => neutralKey,
      MathKeyboardKeyTier.function => functionKey,
      MathKeyboardKeyTier.utility => utilityKey,
      MathKeyboardKeyTier.primary => primaryKey,
    };
  }
}
