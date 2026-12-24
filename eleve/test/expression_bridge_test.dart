import 'dart:io';

import 'package:eleve/questions/expression_bridge.dart';
import 'package:math_expressions/math_expressions.dart';
import 'package:test/test.dart';

void main() {
  group('server format parsing and serialization', () {
    test('basic arithmetic and implicit multiplication', () {
      expect(parseServerExpression('4 / (2x)').serialize(), '4/(2x)');
      expect(parseServerExpression('x^2 + 4 /8 ').serialize(), 'x ^ 2 + 4/8');
      expect(parseServerExpression('2x').serialize(), '2x');
      expect(parseServerExpression('(x+3)(x-1)').serialize(),
          '(x + 3)(x - 1)');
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
        expect(() => parseServerExpression(input),
            throwsA(isA<UnsupportedExpressionError>()),
            reason: input);
      }
    });
  });

  group('conversion to math_expressions', () {
    test('operators and literals', () {
      final expr = serverFormatToMathExpression('2x + 3');
      expect(expr, isA<Plus>());
      expect(expr.toString(), '((2.0 * x) + 3.0)');
      expect(serverFormatToMathExpression('-e^(-x)'), isA<UnaryMinus>());
      expect(serverFormatToMathExpression('4/8'), isA<Divide>());
      expect(serverFormatToMathExpression('x^2'), isA<Power>());
    });

    test('functions map to their math_expressions counterparts', () {
      expect(serverFormatToMathExpression('sqrt(2)'), isA<Sqrt>());
      expect(serverFormatToMathExpression('abs(x)'), isA<Abs>());
      expect(serverFormatToMathExpression('log(x)'), isA<Ln>());
      expect(serverFormatToMathExpression('exp(x)'), isA<Exponential>());
      expect(serverFormatToMathExpression('sin(x)'), isA<Sin>());
      expect(serverFormatToMathExpression('arcsin(x)'), isA<Asin>());
      expect(serverFormatToMathExpression('cos(x)'), isA<Cos>());
      expect(serverFormatToMathExpression('tan(x)'), isA<Tan>());
      expect(serverFormatToMathExpression('acos(x)'), isA<Acos>());
      expect(serverFormatToMathExpression('atan(x)'), isA<Atan>());
    });

    test('indexed variables are not editable', () {
      expect(
        () => serverFormatToMathExpression('x_1'),
        throwsA(isA<UnsupportedExpressionError>()),
      );
      expect(
        () => serverFormatToMathExpression('n!'),
        throwsA(isA<UnsupportedExpressionError>()),
      );
      expect(
        () => serverFormatToMathExpression('Ésaïe'),
        throwsA(isA<UnsupportedExpressionError>()),
      );
    });
  });

  group('conversion from math_expressions', () {
    test('round trips through the server format', () {
      final cases = {
        '2x + 3': '2x + 3',
        '4 / (2x)': '4/(2x)',
        'x^2 + 4 /8 ': 'x ^ 2 + 4/8',
        '-e^(-x)': '-exp(-x)',
        'sqrt(2)': 'sqrt(2)',
        'abs(x)': 'abs(x)',
        'ln(x)': 'log(x)',
        'arcsin(x)': 'asin(x)',
        'sin(x)+cos(y)': 'sin(x) + cos(y)',
        'π + e': 'π + e',
        'x*y': 'xy',
      };
      for (final MapEntry(key: input, value: expected) in cases.entries) {
        final converted = expressionToServerFormat(
            serverFormatToMathExpression(input));
        expect(converted, expected, reason: input);
      }
    });

    test('BoundVariable arguments are unwrapped', () {
      final expression = Sin(Variable('x') + Number(1));
      expect(expressionToServerFormat(expression), 'sin(x + 1)');
    });

    test('exponentials written as powers round trip to exp', () {
      final expression = Power(Number(2.718281828459045), Variable('x'));
      expect(expressionToServerFormat(expression), 'exp(x)');
    });

    test('unsupported expression types are rejected', () {
      expect(() => expressionToServerFormat(Floor(Variable('x'))),
          throwsA(isA<UnsupportedExpressionError>()));
      expect(() => expressionToServerFormat(Variable('xy')),
          throwsA(isA<UnsupportedExpressionError>()));
      expect(() => expressionToServerFormat(Root(Number(3), Variable('x'))),
          throwsA(isA<UnsupportedExpressionError>()));
      expect(() => expressionToServerFormat(Log(Number(10), Variable('x'))),
          throwsA(isA<UnsupportedExpressionError>()));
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
