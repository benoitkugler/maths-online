import 'package:math_keyboard/math_keyboard.dart';

export 'package:math_keyboard/src/widgets/math_keyboard.dart';

/// Builds a top symbol row from [variables].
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

/// Numbers-page fixture used by the package tests.
final defaultNumberPageKeys = <List<KeyboardButtonConfig>>[
  [
    digitButtons[7],
    digitButtons[8],
    digitButtons[9],
    const BasicKeyboardButtonConfig(
      label: '×',
      value: r'\cdot',
      keyboardCharacters: ['*'],
    ),
    const BasicKeyboardButtonConfig(
      label: '÷',
      value: r'\frac',
      keyboardCharacters: ['/'],
      args: [TeXArg.braces, TeXArg.braces],
    ),
  ],
  [
    digitButtons[4],
    digitButtons[5],
    digitButtons[6],
    const BasicKeyboardButtonConfig(
      label: '+',
      value: '+',
      keyboardCharacters: ['+'],
    ),
    const BasicKeyboardButtonConfig(
      label: '−',
      value: '-',
      keyboardCharacters: ['-'],
    ),
  ],
  [
    digitButtons[1],
    digitButtons[2],
    digitButtons[3],
    const BasicKeyboardButtonConfig(
      label: '.',
      value: '.',
      keyboardCharacters: ['.', ','],
    ),
    DeleteButtonConfig(),
  ],
  [
    const PageButtonConfig(),
    digitButtons[0],
    PreviousButtonConfig(),
    NextButtonConfig(),
    SubmitButtonConfig(),
  ],
];

/// Function-page fixture used by the package tests.
final defaultSymbolPageKeys = <List<KeyboardButtonConfig>>[
  [
    const BasicKeyboardButtonConfig(
      label: r'\Box^2',
      value: '^2',
      args: [TeXArg.braces],
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(
      label: r'\Box^{\Box}',
      value: '^',
      args: [TeXArg.braces],
      asTex: true,
      keyboardCharacters: ['^', 'Dead'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\sin',
      value: r'\sin(',
      asTex: true,
      keyboardCharacters: ['s'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\sin^{-1}',
      value: r'\sin^{-1}(',
      asTex: true,
    ),
  ],
  [
    const BasicKeyboardButtonConfig(
      label: r'\sqrt{\Box}',
      value: r'\sqrt',
      args: [TeXArg.braces],
      asTex: true,
      keyboardCharacters: ['r'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\sqrt[\Box]{\Box}',
      value: r'\sqrt',
      args: [TeXArg.brackets, TeXArg.braces],
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(
      label: r'\cos',
      value: r'\cos(',
      asTex: true,
      keyboardCharacters: ['c'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\cos^{-1}',
      value: r'\cos^{-1}(',
      asTex: true,
    ),
  ],
  [
    const BasicKeyboardButtonConfig(
      label: r'\log_{\Box}(\Box)',
      value: r'\log_',
      asTex: true,
      args: [TeXArg.braces, TeXArg.parentheses],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\ln(\Box)',
      value: r'\ln(',
      asTex: true,
      keyboardCharacters: ['l'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\tan',
      value: r'\tan(',
      asTex: true,
      keyboardCharacters: ['t'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\tan^{-1}',
      value: r'\tan^{-1}(',
      asTex: true,
    ),
  ],
  [
    const PageButtonConfig(flex: 3),
    const BasicKeyboardButtonConfig(
      label: '(',
      value: '(',
      keyboardCharacters: ['('],
    ),
    const BasicKeyboardButtonConfig(
      label: ')',
      value: ')',
      keyboardCharacters: [')'],
    ),
    PreviousButtonConfig(),
    NextButtonConfig(),
    DeleteButtonConfig(),
  ],
  [
    const BasicKeyboardButtonConfig(
      label: '!',
      value: '!',
      keyboardCharacters: ['!'],
    ),
    const BasicKeyboardButtonConfig(
      label: ';',
      value: ';',
      keyboardCharacters: [';'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\{',
      value: r'\{',
      keyboardCharacters: ['{'],
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(
      label: r'\}',
      value: r'\}',
      keyboardCharacters: ['}'],
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(
      label: r'\infty',
      value: r'\infty',
      asTex: true,
    ),
  ],
  [
    const BasicKeyboardButtonConfig(
      label: '[',
      value: '[',
      keyboardCharacters: ['['],
    ),
    const BasicKeyboardButtonConfig(
      label: ']',
      value: ']',
      keyboardCharacters: [']'],
    ),
    const BasicKeyboardButtonConfig(
      label: r'\pi',
      value: r'{\pi}',
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(label: 'e', value: '{e}'),
  ],
];
