import 'dart:io';

import 'package:eleve/questions/expression_bridge.dart';
import 'package:eleve/questions/expression_texnode.dart';
import 'package:math_keyboard/math_keyboard.dart';
import 'package:test/test.dart';

void main() {
  group('server format parsing and serialization', () {
    test('basic arithmetic and implicit multiplication', () {
      expect(parseServerExpression('4 / (2x)').serialize(), '4/(2x)');
      expect(parseServerExpression('x^2 + 4 /8 ').serialize(), 'x ^ 2 + 4/8');
      expect(parseServerExpression('2x').serialize(), '2x');
      expect(parseServerExpression('(x+3)(x-1)').serialize(), '(x + 3)(x - 1)');
      expect(parseServerExpression('x^-3').serialize(), 'x ^ (-3)');
      expect(parseServerExpression('-(x+1)').serialize(), '-(x + 1)');
      expect(parseServerExpression('2*(1+3)').serialize(), '2(1 + 3)');
    });

    test('numbers, constants and variables', () {
      expect(parseServerExpression('3,14').serialize(), '3,14');
      expect(parseServerExpression('3.14').serialize(), '3,14');
      expect(parseServerExpression('inf').serialize(), 'inf');
      expect(parseServerExpression('πe').serialize(), 'πe');
      expect(parseServerExpression('x_1').serialize(), 'x_1 ');
      expect(parseServerExpression('x_AB + y').serialize(), 'x_AB  + y');
    });

    test('functions', () {
      expect(parseServerExpression('sqrt(2)').serialize(), 'sqrt(2)');
      expect(parseServerExpression('abs(x)').serialize(), 'abs(x)');
      expect(parseServerExpression('ln(x)').serialize(), 'log(x)');
      expect(parseServerExpression('arcsin(x)').serialize(), 'asin(x)');
      expect(parseServerExpression('exp(y)').serialize(), 'exp(y)');
      expect(parseServerExpression('2log(x)').serialize(), '2log(x)');
    });

    test('implicit multiplication and postfix factorial', () {
      expect(parseServerExpression('xy').serialize(), 'xy');
      expect(parseServerExpression('xx').serialize(), 'xx');
      expect(parseServerExpression('2xe ^ x ^ 2').serialize(), '2xe ^ x ^ 2');
      expect(parseServerExpression('Ésaïe').serialize(), 'Ésaïe');
      expect(parseServerExpression('(n + 1)n!').serialize(), '(n + 1)n!');
      expect(parseServerExpression('range * 7').serialize(), 'range * 7');
    });

    test('compounds mirror the Go String format', () {
      final simple = parseServerCompound('2x + y');
      expect(simple, isA<Expr>());
      expect(simple.serialize(), '2x + y');
      expect(simple.toString(), '2x + y');
      expect(simple.expressions(), [simple]);

      final exprWithPar = parseServerCompound('(2x + y)(a+b)');
      expect(exprWithPar, isA<Expr>());
      expect(exprWithPar.serialize(), '(2x + y)(a + b)');

      final vec = parseServerCompound('(2; a; b)');
      expect(vec, isA<MathVector>());
      expect(vec.serialize(), '( 2 ; a ; b )');
      expect(vec.toString(), '( 2 ; a ; b )');
      expect(vec.expressions().map((e) => e.serialize()).toList(), [
        '2',
        'a',
        'b',
      ]);

      final complexVec = parseServerCompound('(2x+y; (a+b)(a-b); 1.2; (y))');
      expect(complexVec, isA<MathVector>());
      expect(complexVec.serialize(), '( 2x + y ; (a + b)(a - b) ; 1,2 ; y )');

      final oneDim = parseServerCompound('(2;)');
      expect(oneDim, isA<MathVector>());
      expect(oneDim.serialize(), '( 2 )');
      expect(oneDim.expressions().length, 1);

      final set = parseServerCompound('{2; a; b}');
      expect(set, isA<MathSet>());
      expect(set.serialize(), '{ 2 ; a ; b }');
      expect(set.toString(), '{ 2 ; a ; b }');
      expect(set.expressions().map((e) => e.serialize()).toList(), [
        '2',
        'a',
        'b',
      ]);

      final emptySet = parseServerCompound('{}');
      expect(emptySet, isA<MathSet>());
      expect(emptySet.serialize(), '{}');
      expect(emptySet.expressions(), isEmpty);
      expect(parseServerCompound(emptySet.serialize()).serialize(), '{}');

      final indexedSet = parseServerCompound('{a_1;b_2}');
      expect(indexedSet.serialize(), '{ a_1  ; b_2  }');

      final closedInterval = parseServerCompound(']2; +inf]') as MathInterval;
      expect(closedInterval.leftOpen, isTrue);
      expect(closedInterval.rightOpen, isFalse);
      expect(closedInterval.serialize(), '] 2 ; inf ]');
      expect(closedInterval.expressions().map((e) => e.serialize()).toList(), [
        '2',
        'inf',
      ]);

      final openInterval = parseServerCompound('[-inf; a[') as MathInterval;
      expect(openInterval.leftOpen, isFalse);
      expect(openInterval.rightOpen, isTrue);
      expect(openInterval.serialize(), '[ -inf ; a [');

      final complexInterval =
          parseServerCompound(']2x+y; (a+b)(a-b)[') as MathInterval;
      expect(complexInterval.leftOpen, isTrue);
      expect(complexInterval.rightOpen, isTrue);
      expect(complexInterval.serialize(), '] 2x + y ; (a + b)(a - b) [');
    });

    test('invalid compounds are rejected', () {
      for (final input in [
        '(2 + a',
        '(2; a',
        '{2; a',
        '[2; a',
        '[2; a; c]',
        '{ {a; b} ; {c; d}}',
        '[[1; 2]; [3; 4]]',
      ]) {
        expect(
          () => parseServerCompound(input),
          throwsA(isA<UnsupportedExpressionError>()),
          reason: input,
        );
      }
    });

    test('unsupported syntax is rejected with a useful error', () {
      for (final input in [
        'randInt(1; 5)',
        'sum(k; 1; 3; k)',
        'round(x; 2)',
        'x == 2',
        'A ∪ B',
        'x_{1}',
        '"sym"',
        '[[1; 2]; [3; 4]]',
        '{1; 2}',
        'floor(x)',
        'sgn(x)',
        'isPrime(x)',
        'forceDecimal(x)',
        'det(A)',
        'trace(A)',
        'inv(A)',
        'trans(A)',
      ]) {
        expect(
          () => parseServerExpression(input),
          throwsA(isA<UnsupportedExpressionError>()),
          reason: input,
        );
      }
    });
  });

  group('TeXNode conversion', () {
    String build(TeXNode node) =>
        node.buildTeXString(cursorColor: null, placeholderWhenEmpty: false);

    TeXNode toTeX(String input) =>
        compoundToTeXNode(parseServerCompound(input));

    test('expressions map to their TeXNode counterparts', () {
      final cases = <String, String>{
        '2x + 3': r'2\cdot{x}+3',
        '4/8': r'\frac{4}{8}',
        'x^2': '{x}^{2}',
        'sqrt(2)': r'\sqrt{2}',
        'ln(x)': r'\ln({x})',
        'exp(x)': r'{e}^{{x}}',
        'sin(x)': r'\sin({x})',
        'arcsin(x)': r'\sin^{-1}({x})',
        'abs(x)': r'\left|{x}\right|',
        'π + e': r'{\pi}+{e}',
      };
      for (final MapEntry(key: input, value: expected) in cases.entries) {
        expect(build(toTeX(input)), expected, reason: input);
      }
    });

    test('server format round-trips through TeXNode', () {
      final cases = <String, String>{
        '2x + 3': '2x + 3',
        '-e^(-x)': '-exp(-x)',
        '4/8': '4/8',
        'x^2': 'x ^ 2',
        'sqrt(2)': 'sqrt(2)',
        'abs(x)': 'abs(x)',
        'ln(x)': 'log(x)',
        'arcsin(x)': 'asin(x)',
        'sin(x)+cos(y)': 'sin(x) + cos(y)',
        'π + e': 'π + e',
        'x*y': 'xy',
        '(n + 1)n!': '(n + 1)n!',
        'S_n + 1': 'S_n  + 1',
      };
      for (final MapEntry(key: input, value: expected) in cases.entries) {
        final back = teXNodeToCompound(toTeX(input));
        expect(back.serialize(), expected, reason: input);
      }
    });

    test('free subscripts round-trip through TeXNode', () {
      final cases = <String, String>{
        'u_n': 'u_n ',
        'u_i': 'u_i ',
        'u_1': 'u_1 ',
        'u_n1 + 2': 'u_n1  + 2',
        'x_k': 'x_k ',
        'u_α': 'u_α ',
      };
      for (final MapEntry(key: input, value: expected) in cases.entries) {
        expect(teXNodeToCompound(toTeX(input)).serialize(), expected,
            reason: input);
      }
    });

    test('compounds round-trip through TeXNode', () {
      final cases = [
        '{}',
        '{ 1 ; x^2 }',
        '( 1 ; 2 ; 3 )',
        ']2;4[',
        '[ -inf ; 3 [',
      ];
      for (final input in cases) {
        final back = teXNodeToCompound(toTeX(input));
        expect(
          parseServerCompound(back.serialize()).serialize(),
          parseServerCompound(input).serialize(),
          reason: input,
        );
      }
    });

    test('empty vectors remain unsupported in the TeX reader', () {
      expect(
        () => teXNodeToCompound(toTeX('()')),
        throwsA(isA<UnsupportedExpressionError>()),
      );
    });

    test('unsupported constructs are rejected', () {
      TeXNode leafNode(String expression) =>
          TeXNode(null)..children.add(TeXLeaf(expression));

      TeXNode functionRoot(
        String expression,
        List<TeXArg> args,
        List<TeXNode> argNodes,
      ) {
        final root = TeXNode(null);
        root.children.add(TeXFunction(expression, root, args, argNodes));
        return root;
      }

      final cubeRoot = functionRoot(
        r'\sqrt',
        [.brackets, .braces],
        [leafNode('3'), leafNode('x')],
      );
      final unsupportedLog = functionRoot(
        r'\log_',
        [.braces, .parentheses],
        [
          TeXNode(null)..children.addAll(const [TeXLeaf('1'), TeXLeaf('0')]),
          leafNode('x'),
        ],
      );
      final invalidVariable = TeXNode(null)
        ..children.add(const TeXLeaf('{xy}'));

      expect(
        () => teXNodeToCompound(cubeRoot),
        throwsA(isA<UnsupportedExpressionError>()),
      );
      expect(
        () => teXNodeToCompound(unsupportedLog),
        throwsA(isA<UnsupportedExpressionError>()),
      );
      expect(
        () => teXNodeToCompound(invalidVariable),
        throwsA(isA<UnsupportedExpressionError>()),
      );
    });
  });

  group('expression samples', () {
    test('all production samples parse and round-trip', () {
      final lines = File(
        'test/expr_samples.txt',
      ).readAsLinesSync().where((line) => line.isNotEmpty).toList();
      expect(lines, isNotEmpty);

      var vectors = 0, sets = 0, intervals = 0, exprs = 0;
      for (final line in lines) {
        final compound = parseServerCompound(line);
        final serialized = compound.serialize();
        expect(
          parseServerCompound(serialized).serialize(),
          serialized,
          reason: line,
        );
        final node = compoundToTeXNode(compound);
        final back = teXNodeToCompound(node);
        final node2 = compoundToTeXNode(back);
        expect(
          node2.buildTeXString(cursorColor: null, placeholderWhenEmpty: false),
          node.buildTeXString(cursorColor: null, placeholderWhenEmpty: false),
          reason: line,
        );
        parseServerCompound(back.serialize());
        switch (compound) {
          case MathVector():
            vectors++;
          case MathSet():
            sets++;
          case MathInterval():
            intervals++;
          case Expr():
            exprs++;
        }
      }
      expect(vectors, greaterThan(0));
      expect(sets, greaterThan(0));
      expect(intervals, greaterThan(0));
      expect(exprs, greaterThan(0));
    });
  });
}
