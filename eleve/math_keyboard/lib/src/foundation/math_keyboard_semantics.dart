import 'package:flutter/foundation.dart';

/// The fixed screen-reader strings and token mappings for the math keyboard.
@immutable
class MathKeyboardSemantics {
  const MathKeyboardSemantics({
    required this.deleteLabel,
    required this.submitLabel,
    required this.showNumbersKeyboardLabel,
    required this.showFunctionsKeyboardLabel,
    required this.keyboardGroupLabel,
    required this.variablesGroupLabel,
    required this.functionsGroupLabel,
    required this.numbersGroupLabel,
    required this.moveCursorLeftLabel,
    required this.moveCursorRightLabel,
    required this.mathFieldLabel,
    required this.emptyLabel,
    required this.expressionContainerLabel,
    required this.numeratorLabel,
    required this.denominatorLabel,
    required this.exponentLabel,
    required this.rootIndexLabel,
    required this.underRootLabel,
    required this.underSquareRootLabel,
    required this.logBaseLabel,
    required this.logArgumentLabel,
    required this.insideParenthesesLabel,
    required this.variableLabel,
    required this.beforeToken,
    required this.startOfContainer,
    required this.endOfContainer,
    required this.functionMappings,
    required this.tokenMappings,
  });

  final String deleteLabel;
  final String submitLabel;
  final String showNumbersKeyboardLabel;
  final String showFunctionsKeyboardLabel;
  final String keyboardGroupLabel;
  final String variablesGroupLabel;
  final String functionsGroupLabel;
  final String numbersGroupLabel;
  final String moveCursorLeftLabel;
  final String moveCursorRightLabel;
  final String mathFieldLabel;
  final String emptyLabel;
  final String expressionContainerLabel;
  final String numeratorLabel;
  final String denominatorLabel;
  final String exponentLabel;
  final String rootIndexLabel;
  final String underRootLabel;
  final String underSquareRootLabel;
  final String logBaseLabel;
  final String logArgumentLabel;
  final String insideParenthesesLabel;
  final String Function(String name) variableLabel;
  final String Function(String token) beforeToken;
  final String Function(String container) startOfContainer;
  final String Function(String container) endOfContainer;
  final List<(String, String)> functionMappings;
  final Map<String, String> tokenMappings;

  String functionLabel(String tex) {
    for (final (fragment, spoken) in functionMappings) {
      if (tex.contains(fragment)) return spoken;
    }
    return tex
        .replaceAll(r'\Box', '')
        .replaceAll(RegExp(r'[\\{}\[\]^]'), '')
        .trim();
  }

  String tokenLabel(String tex) {
    final mapped = tokenMappings[tex];
    if (mapped != null) return mapped;
    for (final (fragment, spoken) in functionMappings) {
      if (tex.contains(fragment)) return spoken;
    }
    return tex.replaceAll(RegExp(r'[\\{}\[\]^]'), '').trim();
  }

  static const MathKeyboardSemantics fallback = MathKeyboardSemantics(
    deleteLabel: 'Delete',
    submitLabel: 'Submit',
    showNumbersKeyboardLabel: 'Show numbers keyboard',
    showFunctionsKeyboardLabel: 'Show formula keyboard',
    keyboardGroupLabel: 'Math keyboard',
    variablesGroupLabel: 'Variables',
    functionsGroupLabel: 'Formula',
    numbersGroupLabel: 'Numbers',
    moveCursorLeftLabel: 'Move cursor left',
    moveCursorRightLabel: 'Move cursor right',
    mathFieldLabel: 'Math field',
    emptyLabel: 'empty',
    expressionContainerLabel: 'expression',
    numeratorLabel: 'numerator',
    denominatorLabel: 'denominator',
    exponentLabel: 'exponent',
    rootIndexLabel: 'root index',
    underRootLabel: 'under the root',
    underSquareRootLabel: 'under the square root',
    logBaseLabel: 'base',
    logArgumentLabel: 'argument',
    insideParenthesesLabel: 'inside parentheses',
    variableLabel: _defaultVariableLabel,
    beforeToken: _defaultBeforeToken,
    startOfContainer: _defaultStartOfContainer,
    endOfContainer: _defaultEndOfContainer,
    functionMappings: _defaultFunctionMappings,
    tokenMappings: _defaultTokenMappings,
  );

  static String _defaultVariableLabel(String name) => 'Variable $name';
  static String _defaultBeforeToken(String token) => 'before $token';
  static String _defaultStartOfContainer(String container) =>
      'start of $container';
  static String _defaultEndOfContainer(String container) => 'end of $container';

  static const List<(String, String)> _defaultFunctionMappings = [
    (r'\frac', 'fraction'),
    (r'\sqrt[', 'nth root'),
    (r'\sqrt', 'square root'),
    (r'\sin^{-1}', 'inverse sine'),
    (r'\sin', 'sine'),
    (r'\cos^{-1}', 'inverse cosine'),
    (r'\cos', 'cosine'),
    (r'\tan^{-1}', 'inverse tangent'),
    (r'\tan', 'tangent'),
    (r'\log', 'logarithm'),
    (r'\ln', 'natural logarithm'),
    (r'^2', 'square'),
    (r'^', 'power'),
  ];

  static const Map<String, String> _defaultTokenMappings = {
    '.': 'point',
    r'\cdot': 'times',
    r'\div': 'divided by',
    r'\frac': 'divided by',
    r'\pi': 'pi',
    '+': 'plus',
    '-': 'minus',
    '(': 'open parenthesis',
    ')': 'close parenthesis',
  };
}
