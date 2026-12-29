import 'package:eleve/questions/expression.dart';
import 'package:eleve/questions/expression_bridge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';
import 'package:math_keyboard/src/widgets/keyboard_button.dart';

void main() {
  late ExpressionController controller;
  setUp(() => controller = ExpressionController(() {}));
  tearDown(() => controller.mathController.dispose());

  group('ExpressionController', () {
    test('setExpression/getExpression round-trip', () {
      final cases = <String, String>{
        'x^2 + 1': 'x ^ 2 + 1',
        '4/8': '4/8',
        'sqrt(2)': 'sqrt(2)',
        '(n + 1)n!': '(n + 1)n!',
        'x*y': 'xy',
        'S_n + 1': 'S_n  + 1',
      };
      for (final MapEntry(key: input, value: expected) in cases.entries) {
        controller.setExpression(input);
        expect(controller.getExpression(), expected, reason: input);
      }
    });

    test('compounds round-trip', () {
      final cases = ['{ 1 ; 2 }', '( 1 ; 2 )', ']2;4[', '[ -inf ; 3 ['];
      for (final input in cases) {
        controller.setExpression(input);
        expect(
          controller.getExpression(),
          parseServerCompound(input).serialize(),
          reason: input,
        );
      }
    });

    test('hasValidData is false when empty or dirty', () {
      expect(controller.hasValidData(), isFalse);
      controller.setExpression('x');
      expect(controller.hasValidData(), isTrue);
      controller.mathController.addLeaf('+');
      expect(controller.hasValidData(), isFalse, reason: 'dirty after edit');
      controller.submit();
      expect(
        controller.hasValidData(),
        isFalse,
        reason: 'incomplete expression x+',
      );
    });

    test('getExpression throws on incomplete input', () {
      controller.mathController.addLeaf('(');
      expect(
        controller.getExpression,
        throwsA(isA<UnsupportedExpressionError>()),
      );
    });

    test('fraction help placeholder is a fraction template', () {
      final helpController = ExpressionController(
        () {},
        showFractionHelp: true,
      );
      addTearDown(helpController.mathController.dispose);
      // The placeholder is a \frac with empty numerator and denominator.
      final root = helpController.mathController.root;
      expect(root.children, hasLength(1));
      final frac = root.children.single;
      expect(frac, isA<TeXFunction>());
      expect((frac as TeXFunction).expression, r'\frac');
      // The cursor starts in the numerator.
      expect(helpController.mathController.currentNode, same(frac.argNodes[0]));
      // Empty arguments make it invalid until both sides are filled.
      expect(helpController.hasValidData(), isFalse);
    });

    test('submit notifies onChange and clears the dirty flag', () {
      var changes = 0;
      final ct = ExpressionController(() => changes++);
      addTearDown(ct.mathController.dispose);
      ct.setExpression('x');
      ct.mathController.addLeaf('+');
      ct.mathController.addLeaf('1');
      expect(ct.hasValidData(), isFalse);
      ct.submit();
      expect(changes, 1);
      expect(ct.hasValidData(), isTrue, reason: 'x+1 is valid after submit');
    });
  });

  group('expressionSymbolKeys', () {
    void tap(ExpressionController ct, BasicKeyboardButtonConfig config) {
      if (config.args == null) {
        if (config.baseTeX != null) ct.mathController.addLeaf(config.baseTeX!);
        ct.mathController.addLeaf(config.value);
      } else {
        ct.mathController.addFunction(
          config.value,
          config.args!,
          baseTeX: config.baseTeX,
        );
      }
    }

    test('key templates serialize to the expected server format', () {
      final expected = <String>[
        'x',
        'x ^ 2',
        'x ^ 3',
        '1/2',
        'sqrt(2)',
        'inf',
        'n',
        'u_n ',
        'exp(x)',
        'log(x)',
        'π',
        'x ^ 2',
        'x_i ',
      ];
      // Generic power/subscript templates moved to the second symbol-page row.
      final configs = [
        ...expressionSymbolKeys,
        ...expressionSymbolPageKeys[1]
            .whereType<BasicKeyboardButtonConfig>()
            .skip(2),
      ];
      expect(configs, hasLength(expected.length));
      for (var i = 0; i < configs.length; i++) {
        final config = configs[i];
        final ct = ExpressionController(() {});
        addTearDown(ct.mathController.dispose);
        // Generic power/subscript templates attach to a preceding variable.
        if (i == 11 || i == 12) ct.mathController.addLeaf('{x}');
        tap(ct, config);
        switch (i) {
          case 2: // x^{Box}
            ct.mathController.addLeaf('3');
          case 3: // ?/?
            ct.mathController.addLeaf('1');
            ct.mathController.goNext();
            ct.mathController.addLeaf('2');
          case 4: // sqrt(?)
            ct.mathController.addLeaf('2');
          case 7: // u_{Box}
            ct.mathController.addLeaf('n');
          case 8: // {e}^{Box}
            ct.mathController.addLeaf('{x}');
          case 9: // ln(?)
            ct.mathController
              ..addLeaf('{x}')
              ..addLeaf(')');
          case 11: // ?^?
            ct.mathController.addLeaf('2');
          case 12: // ?_?
            ct.mathController.addLeaf('i');
        }
        ct.submit();
        expect(ct.hasValidData(), isTrue, reason: config.label);
        expect(ct.getExpression(), expected[i], reason: config.label);
      }
    });
  });

  group('expression keyboard layouts', () {
    List<BasicKeyboardButtonConfig> basicKeys(
      Iterable<List<KeyboardButtonConfig>> rows,
    ) => rows
        .expand((row) => row)
        .whereType<BasicKeyboardButtonConfig>()
        .toList();

    void expectUnique(Iterable<BasicKeyboardButtonConfig> configs) {
      final identities = configs.map((config) => config.identity).toList();
      expect(identities.toSet(), hasLength(identities.length));
    }

    test('visible identities are unique on each page and in landscape', () {
      expectUnique([
        ...expressionSymbolKeys,
        ...basicKeys(expressionNumberPageKeys),
      ]);
      expectUnique(basicKeys(expressionSymbolPageKeys));
      expectUnique([
        ...expressionSymbolKeys,
        ...basicKeys(expressionNumberPageKeys),
        ...basicKeys(expressionSymbolPageKeys),
      ]);
    });

    test('symbol page groups functions, delimiters, and controls', () {
      expect(expressionSymbolPageKeys, hasLength(5));
      expect(expressionSymbolPageKeys.map((row) => row.length), [
        6,
        4,
        6,
        3,
        4,
      ]);

      List<String> values(int row) => expressionSymbolPageKeys[row]
          .whereType<BasicKeyboardButtonConfig>()
          .map((config) => config.value)
          .toList();

      expect(values(0), [
        r'\cos(',
        r'\sin(',
        r'\tan(',
        r'\cos^{-1}(',
        r'\sin^{-1}(',
        r'\tan^{-1}(',
      ]);
      expect(values(1), [r'\sqrt', r'\log_', '^', '_']);
      expect(values(2), ['(', ')', r'\{', r'\}', '[', ']']);
      expect(values(3), ['!', ';', '{e}']);

      final controls = expressionSymbolPageKeys[4];
      expect(controls[0], isA<PageButtonConfig>());
      expect(controls[1], isA<PreviousButtonConfig>());
      expect(controls[2], isA<NextButtonConfig>());
      expect(controls[3], isA<DeleteButtonConfig>());
    });

    testWidgets('symbols page keeps functions and parentheses reachable', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final mathController = MathFieldEditingController()..secondPage = true;
      addTearDown(mathController.dispose);

      Finder key(String semanticsLabel) => find.byWidgetPredicate(
        (widget) =>
            widget is KeyboardButton && widget.semanticsLabel == semanticsLabel,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathKeyboard(
              controller: mathController,
              variables: const ['x'],
              symbolKeys: expressionSymbolKeys,
              numberPageKeys: expressionNumberPageKeys,
              symbolPageKeys: expressionSymbolPageKeys,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final label in [
        'sine',
        'cosine',
        'tangent',
        'logarithm',
        'open parenthesis',
        'close parenthesis',
      ]) {
        expect(key(label), findsOneWidget, reason: label);
      }

      final trigRow = find.ancestor(
        of: key('cosine'),
        matching: find.byType(ListView),
      );
      expect(trigRow, findsOneWidget);
      expect(tester.widget<ListView>(trigRow).scrollDirection, Axis.horizontal);

      final delimiterRow = find.ancestor(
        of: key('open parenthesis'),
        matching: find.byType(ListView),
      );
      expect(delimiterRow, findsNothing);
    });

    testWidgets('expression keyboard supports two function rows in landscape', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 420);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final mathController = MathFieldEditingController();
      addTearDown(mathController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathKeyboard(
              controller: mathController,
              variables: const ['x'],
              symbolKeys: expressionSymbolKeys,
              numberPageKeys: expressionNumberPageKeys,
              symbolPageKeys: expressionSymbolPageKeys,
              landscapeFunctionRowCount: 2,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final openParenthesis = find.byWidgetPredicate(
        (widget) =>
            widget is KeyboardButton &&
            widget.semanticsLabel == 'open parenthesis',
      );
      expect(openParenthesis, findsOneWidget);
      final keyboardRect = tester.getRect(find.byType(MathKeyboard));
      expect(
        tester.getTopLeft(openParenthesis).dx,
        greaterThan(keyboardRect.center.dx),
      );
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    });

    testWidgets('alphabet omits e without changing physical input', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpressionFieldW(Colors.black, controller, autofocus: true),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final field = tester.widget<MathField>(find.byType(MathField));
      expect(field.variables, contains('e'));
      expect(field.variables, contains('E'));
      expect(field.keyboardVariables, isNot(contains('e')));
      expect(field.keyboardVariables, contains('E'));

      final keyboard = tester.widget<MathKeyboard>(find.byType(MathKeyboard));
      expect(keyboard.variables, isNot(contains('e')));
      expect(keyboard.variables, contains('E'));

      await tester.sendKeyEvent(LogicalKeyboardKey.keyE, character: 'e');
      await tester.pump();
      expect(
        controller.mathController.currentEditingValue(
          placeholderWhenEmpty: false,
        ),
        '{e}',
      );

      controller.mathController.clear();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyE, character: 'E');
      await tester.pump();
      expect(
        controller.mathController.currentEditingValue(
          placeholderWhenEmpty: false,
        ),
        '{E}',
      );
    });
  });
}
