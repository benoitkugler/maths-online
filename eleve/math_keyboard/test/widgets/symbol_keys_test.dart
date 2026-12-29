import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';
import 'package:math_keyboard/src/custom_key_icons/custom_key_icons.dart';
import 'package:math_keyboard/src/widgets/keyboard_button.dart';
import 'package:math_keyboard/src/widgets/math_keyboard.dart';

/// Verifies the configurable top symbol row on both pages and in both
/// orientations, and that the alphabet stays reachable on the symbols page.
void main() {
  final symbolKeys = <BasicKeyboardButtonConfig>[
    const BasicKeyboardButtonConfig(label: 'x', value: '{x}', asTex: true),
    const BasicKeyboardButtonConfig(
      label: r'\frac{\Box}{\Box}',
      value: r'\frac',
      args: [TeXArg.braces, TeXArg.braces],
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(
      label: r'u_{\Box}',
      value: 'u_',
      args: [TeXArg.braces],
      asTex: true,
    ),
    const BasicKeyboardButtonConfig(
      label: r'\infty',
      value: r'\infty',
      asTex: true,
    ),
  ];

  String value(MathFieldEditingController controller) =>
      controller.currentEditingValue(placeholderWhenEmpty: false);

  Finder key(String semanticsLabel) => find.byWidgetPredicate(
    (widget) =>
        widget is KeyboardButton && widget.semanticsLabel == semanticsLabel,
  );

  Widget keyboard(MathFieldEditingController controller) => MaterialApp(
    home: Scaffold(
      body: MathKeyboard(
        controller: controller,
        symbolKeys: symbolKeys,
        numberPageKeys: const [
          [PageButtonConfig()],
        ],
        symbolPageKeys: const [],
        variables: const ['a', 'b', 'c'],
      ),
    ),
  );

  testWidgets('portrait swaps the custom row for the alphabet on page 2', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = MathFieldEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(keyboard(controller));
    expect(tester.takeException(), isNull);
    expect(key('Variable x'), findsOneWidget);
    expect(key('fraction'), findsOneWidget);
    expect(key('Variable a'), findsNothing);

    await tester.tap(key('Variable x'));
    await tester.pump();
    expect(value(controller), '{x}');

    // Switch to the symbols page: the custom row is replaced by the alphabet
    // above the function keys.
    await tester.tap(find.byIcon(CustomKeyIcons.key_symbols));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(key('Variable x'), findsNothing);
    expect(key('fraction'), findsNothing);
    expect(key('Variable a'), findsOneWidget);

    await tester.tap(key('Variable a'));
    await tester.pump();
    expect(value(controller), '{x}{a}');
  });

  testWidgets('landscape renders the symbol row without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = MathFieldEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(keyboard(controller));
    expect(tester.takeException(), isNull);
    expect(key('Variable x'), findsOneWidget);
    expect(key('fraction'), findsOneWidget);
    expect(key('Variable a'), findsNothing);
  });

  testWidgets('landscape derives its extra keys from consumer rows', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = MathFieldEditingController();
    addTearDown(controller.dispose);
    final numberPageKeys = <List<KeyboardButtonConfig>>[
      [const BasicKeyboardButtonConfig(label: '1', value: '1')],
      [const BasicKeyboardButtonConfig(label: '2', value: '2')],
      [const BasicKeyboardButtonConfig(label: '3', value: '3')],
      [
        const BasicKeyboardButtonConfig(label: '0', value: '0'),
        PreviousButtonConfig(),
        NextButtonConfig(),
      ],
    ];
    final symbolPageKeys = <List<KeyboardButtonConfig>>[
      [const BasicKeyboardButtonConfig(label: 'f1', value: 'f1')],
      [const BasicKeyboardButtonConfig(label: 'f2', value: 'f2')],
      [const BasicKeyboardButtonConfig(label: 'f3', value: 'f3')],
      [
        const BasicKeyboardButtonConfig(label: '(', value: '('),
        const BasicKeyboardButtonConfig(label: ')', value: ')'),
      ],
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathKeyboard(
            controller: controller,
            symbolKeys: const [],
            numberPageKeys: numberPageKeys,
            symbolPageKeys: symbolPageKeys,
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(key('0'), findsOneWidget);
    expect(key('open parenthesis'), findsOneWidget);
    expect(key('close parenthesis'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
  });
}
