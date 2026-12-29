import 'package:math_keyboard/math_keyboard.dart';

/// Builds a top symbol row from [variables], matching the former default
/// variable row for characterization tests.
List<BasicKeyboardButtonConfig> defaultSymbolKeys([
  List<String> variables = const [],
]) => [
  for (final variable in variables)
    BasicKeyboardButtonConfig(
      label: variable,
      value: '{$variable}',
      asTex: true,
    ),
];

/// Default numbers page rows for characterization tests.
final defaultNumberPageKeys = standardKeyboard;

/// Default symbols page rows for characterization tests.
///
/// The function-page fraction is omitted because [standardKeyboard] already
/// provides the same inserted expression as its division key.
final defaultSymbolPageKeys = [
  for (final row in functionKeyboard)
    row
        .where(
          (config) =>
              config is! BasicKeyboardButtonConfig || config.value != r'\frac',
        )
        .toList(),
];
