import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';
import 'package:math_keyboard/src/custom_key_icons/custom_key_icons.dart';
import 'package:math_keyboard/src/widgets/keyboard_button.dart';
import '../symbol_keys_helper.dart';

/// Tests for the extended input surface: the symbolic `!`, `;`, set braces,
/// interval brackets, `\infty`, `π` and `e` keys, the `updateTree` cursor
/// placement, and the variable/constant precedence of physical typing.
void main() {
  String value(MathFieldEditingController controller) =>
      controller.currentEditingValue(placeholderWhenEmpty: false);

  group('extended symbol keys configuration', () {
    final configs = functionKeyboard
        .expand((row) => row)
        .whereType<BasicKeyboardButtonConfig>()
        .toList();

    test('all extended keys are configured with their characters', () {
      expect(
        configs.any(
          (c) => c.value == '!' && c.keyboardCharacters.contains('!'),
        ),
        isTrue,
      );
      expect(
        configs.any(
          (c) => c.value == ';' && c.keyboardCharacters.contains(';'),
        ),
        isTrue,
      );
      expect(
        configs.any(
          (c) => c.value == r'\{' && c.keyboardCharacters.contains('{'),
        ),
        isTrue,
      );
      expect(
        configs.any(
          (c) => c.value == r'\}' && c.keyboardCharacters.contains('}'),
        ),
        isTrue,
      );
      expect(
        configs.any(
          (c) => c.value == '[' && c.keyboardCharacters.contains('['),
        ),
        isTrue,
      );
      expect(
        configs.any(
          (c) => c.value == ']' && c.keyboardCharacters.contains(']'),
        ),
        isTrue,
      );
      expect(configs.any((c) => c.value == r'\infty'), isTrue);
      expect(configs.any((c) => c.value == r'{\pi}'), isTrue);
      expect(configs.any((c) => c.value == '{e}'), isTrue);
    });
  });

  group('updateTree', () {
    test('places the cursor at the requested position', () {
      final controller = MathFieldEditingController();
      final root = TeXNode(null)
        ..children.addAll(const [TeXLeaf('a'), TeXLeaf('b'), TeXLeaf('c')]);
      controller.updateTree(root, cursorPosition: 1);
      expect(controller.currentNode.courserPosition, 1);
      expect(controller.currentNode.children.whereType<Cursor>().length, 1);
      controller.dispose();
    });

    test('defaults to the end of the root', () {
      final controller = MathFieldEditingController();
      final root = TeXNode(null)
        ..children.addAll(const [TeXLeaf('a'), TeXLeaf('b')]);
      controller.updateTree(root);
      expect(controller.currentNode.courserPosition, 2);
      controller.dispose();
    });

    test('places the cursor in a given node', () {
      final controller = MathFieldEditingController();
      final numerator = TeXNode(null);
      final denominator = TeXNode(null);
      final root = TeXNode(null);
      root.children.add(
        TeXFunction(
          r'\frac',
          root,
          [TeXArg.braces, TeXArg.braces],
          [numerator, denominator],
        ),
      );
      controller.updateTree(root, cursorNode: numerator);
      expect(controller.currentNode, same(numerator));
      expect(controller.currentNode.courserPosition, 0);
      expect(controller.currentNode.children.whereType<Cursor>().length, 1);
      controller.dispose();
    });
  });

  group('extended symbol keys', () {
    Future<void> pumpFunctionPage(
      WidgetTester tester,
      MathFieldEditingController controller,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathKeyboard(
              controller: controller,
              symbolKeys: defaultSymbolKeys(),
              numberPageKeys: defaultNumberPageKeys,
              symbolPageKeys: defaultSymbolPageKeys,
            ),
          ),
        ),
      );
      // Switch to the function page where the extended keys live.
      await tester.tap(find.byIcon(CustomKeyIcons.key_symbols));
      await tester.pump();
    }

    testWidgets('tapping ! inserts a factorial leaf', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFunctionPage(tester, controller);
      await tester.tap(find.widgetWithText(KeyboardButton, '!'));
      await tester.pump();
      expect(value(controller), '!');
    });

    testWidgets('tapping ; inserts a separator leaf', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFunctionPage(tester, controller);
      await tester.tap(find.widgetWithText(KeyboardButton, ';'));
      await tester.pump();
      expect(value(controller), ';');
    });

    testWidgets('tapping [ and ] insert bracket leaves', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFunctionPage(tester, controller);
      await tester.tap(find.widgetWithText(KeyboardButton, '['));
      await tester.pump();
      await tester.tap(find.widgetWithText(KeyboardButton, ']'));
      await tester.pump();
      expect(value(controller), '[]');
    });

    testWidgets('tapping e inserts the e constant leaf', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFunctionPage(tester, controller);
      await tester.tap(find.widgetWithText(KeyboardButton, 'e'));
      await tester.pump();
      expect(value(controller), '{e}');
    });
  });

  group('physical keyboard input', () {
    Future<void> pumpFocusedField(
      WidgetTester tester,
      MathFieldEditingController controller, {
      List<String> variables = const ['x'],
    }) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathField(
              autofocus: true,
              controller: controller,
              variables: variables,
              symbolKeys: defaultSymbolKeys(variables),
              numberPageKeys: defaultNumberPageKeys,
              symbolPageKeys: defaultSymbolPageKeys,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('! inserts a factorial leaf', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller);
      // The test binding has no physical key for '!', so simulate Shift+1.
      await tester.sendKeyEvent(
        LogicalKeyboardKey.digit1,
        character: '!',
        physicalKey: PhysicalKeyboardKey.digit1,
      );
      await tester.pump();
      expect(value(controller), '!');
    });

    testWidgets('; inserts a separator leaf', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller);
      await tester.sendKeyEvent(LogicalKeyboardKey.semicolon);
      await tester.pump();
      expect(value(controller), ';');
    });

    testWidgets('[ and ] insert bracket leaves', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller);
      await tester.sendKeyEvent(LogicalKeyboardKey.bracketLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.bracketRight);
      await tester.pump();
      expect(value(controller), '[]');
    });

    testWidgets('an explicit p variable wins over the pi constant', (
      tester,
    ) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller, variables: ['p']);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.pump();
      expect(value(controller), '{p}');
    });

    testWidgets('p inserts pi when no p variable is provided', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller, variables: ['x']);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.pump();
      expect(value(controller), r'{\pi}');
    });

    testWidgets('exact case match wins over case-insensitive fallback', (
      tester,
    ) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller, variables: ['P', 'p']);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.pump();
      expect(value(controller), '{p}');
    });

    testWidgets('case-insensitive fallback inserts the configured case', (
      tester,
    ) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpFocusedField(tester, controller, variables: ['P']);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.pump();
      expect(value(controller), '{P}');
    });
  });
}
