import 'package:eleve/questions/expression.dart';
import 'package:eleve/questions/expression_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:math_keyboard/math_keyboard.dart';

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
}
