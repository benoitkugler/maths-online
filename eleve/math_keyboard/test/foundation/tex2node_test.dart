import 'package:flutter_test/flutter_test.dart';
import 'package:math_keyboard/math_keyboard.dart';

String build(TeXNode node) => node.buildTeXString(placeholderWhenEmpty: false);

void main() {
  group('parseTeXToNode', () {
    test('variables and numbers round-trip', () {
      expect(build(parseTeXToNode('x+23')), 'x+23');
    });

    test('power', () {
      expect(build(parseTeXToNode('x^2')), 'x^{2}');
      expect(build(parseTeXToNode('x^(n+1)')), 'x^{n+1}');
    });

    test('fraction', () {
      expect(build(parseTeXToNode(r'\frac{a}{b}')), r'\frac{a}{b}');
    });

    test('sqrt', () {
      expect(build(parseTeXToNode(r'\sqrt{x}')), r'\sqrt{x}');
      expect(build(parseTeXToNode(r'\sqrt[3]{x}')), r'\sqrt[3]{x}');
    });

    test('factorial stays symbolic', () {
      expect(build(parseTeXToNode('n!')), 'n!');
      expect(build(parseTeXToNode('(n+1)n!')), '(n+1)n!');
    });

    test('infinity', () {
      expect(build(parseTeXToNode(r'\infty')), r'\infty');
      expect(build(parseTeXToNode(r'-\infty')), r'-\infty');
    });

    test('set and interval leaves', () {
      expect(build(parseTeXToNode(r'\{a;b\}')), r'\{a;b\}');
      expect(build(parseTeXToNode(']a;b[')), ']a;b[');
    });

    test('subscript', () {
      expect(build(parseTeXToNode('S_{n}')), 'S_{n}');
    });

    test('log', () {
      expect(build(parseTeXToNode(r'\log_{e}(x)')), r'\log_{e}(x)');
    });

    test('malformed input throws', () {
      expect(() => parseTeXToNode(r'\frac{a}'), throwsFormatException);
    });
  });
}
