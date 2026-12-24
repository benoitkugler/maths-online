import 'dart:math' as math;

import 'package:math_expressions/math_expressions.dart';

/// Signals that an expression uses a construct which cannot be represented by
/// the math keyboard / [math_expressions] subset.
///
/// The Go counterpart is `expression.Expr.IsDartSupported`; both must stay in
/// sync. [portion] is the offending input fragment, when known.
class UnsupportedExpressionError implements Exception {
  const UnsupportedExpressionError(this.message, {this.portion});

  final String message;
  final String? portion;

  @override
  String toString() => portion == null
      ? 'UnsupportedExpressionError: $message'
      : 'UnsupportedExpressionError: $message (at "$portion")';
}

enum MathConstant { pi, e }

/// The operators editable with the math keyboard, ordered by parsing
/// precedence (lowest first). This is the editable subset of the Go
/// `operator` enum; the relative order is what `_needParenthesis` relies on.
enum MathOperator {
  plus,
  minus,
  mult,
  div,
  pow;

  String get text => switch (this) {
    MathOperator.plus => '+',
    MathOperator.minus => '-',
    MathOperator.mult => '*',
    MathOperator.div => '/',
    MathOperator.pow => '^',
  };
}

enum MathFunctionName {
  log,
  exp,
  sin,
  cos,
  tan,
  asin,
  acos,
  atan,
  abs,
  sqrt;

  String get text => switch (this) {
    MathFunctionName.log => 'log',
    MathFunctionName.exp => 'exp',
    MathFunctionName.sin => 'sin',
    MathFunctionName.cos => 'cos',
    MathFunctionName.tan => 'tan',
    MathFunctionName.asin => 'asin',
    MathFunctionName.acos => 'acos',
    MathFunctionName.atan => 'atan',
    MathFunctionName.abs => 'abs',
    MathFunctionName.sqrt => 'sqrt',
  };
}

/// Accepted spellings for regular functions. Regular functions are
/// case-sensitive in the Go parser; the extra spellings below are the aliases
/// it explicitly supports.
const Map<String, MathFunctionName> mathFunctionAliases = {
  'log': MathFunctionName.log,
  'ln': MathFunctionName.log,
  'exp': MathFunctionName.exp,
  'sin': MathFunctionName.sin,
  'cos': MathFunctionName.cos,
  'tan': MathFunctionName.tan,
  'asin': MathFunctionName.asin,
  'arcsin': MathFunctionName.asin,
  'acos': MathFunctionName.acos,
  'arccos': MathFunctionName.acos,
  'atan': MathFunctionName.atan,
  'arctan': MathFunctionName.atan,
  'abs': MathFunctionName.abs,
  'sqrt': MathFunctionName.sqrt,
};

/// Compound open delimiters and their closing counterpart.
const Map<String, String> _compoundOpenClose = {'{': '}', '[': ']', '(': ')'};

/// A complex math object built on [Expr]s, such as a vector, a set, or an
/// interval.
/// Mirrors `expression.Compound` in the Go server; [Expr] itself is also a
/// [Compound], for compatibility.
sealed class Compound {
  const Compound();

  /// Serializes to the plain-text format understood by the Go server.
  /// Equivalent to Go's `Compound.String`.
  String serialize();

  /// Returns the sub-expressions of this object (Go's `Compound.Expressions`).
  List<Expr> expressions();

  @override
  String toString() => serialize();
}

/// An n-uplet of expressions, such as `(1;2;3)`.
class MathVector extends Compound {
  const MathVector(this.items);

  final List<Expr> items;

  @override
  String serialize() => '( ${items.map((e) => e.serialize()).join(' ; ')} )';

  @override
  List<Expr> expressions() => items;
}

/// A set of expressions, such as `{1; x^2; x^4}`.
class MathSet extends Compound {
  const MathSet(this.items);

  final List<Expr> items;

  @override
  String serialize() => '{ ${items.map((e) => e.serialize()).join(' ; ')} }';

  @override
  List<Expr> expressions() => items;
}

/// A math interval (range), such as `[2;4]` or `]2;4[`.
class MathInterval extends Compound {
  const MathInterval(
    this.left,
    this.right, {
    this.leftOpen = false,
    this.rightOpen = false,
  });

  final Expr left;
  final Expr right;

  /// Open means reject the boundary.
  final bool leftOpen;
  final bool rightOpen;

  @override
  String serialize() =>
      '${leftOpen ? ']' : '['} ${left.serialize()} ; ${right.serialize()} ${rightOpen ? '[' : ']'}';

  @override
  List<Expr> expressions() => [left, right];
}

sealed class MathAtom {
  const MathAtom();
}

class NumberAtom extends MathAtom {
  const NumberAtom(this.value);
  final double value;
}

class ConstantAtom extends MathAtom {
  const ConstantAtom(this.constant);
  final MathConstant constant;
}

class OperatorAtom extends MathAtom {
  const OperatorAtom(this.op);
  final MathOperator op;
}

class VariableAtom extends MathAtom {
  const VariableAtom(this.name, [this.indice = '']);
  final String name;
  final String indice;
}

class FunctionAtom extends MathAtom {
  const FunctionAtom(this.function);
  final MathFunctionName function;
}

/// Postfix factorial (`n!`), which cannot be edited with the math keyboard.
class FactorialAtom extends MathAtom {
  const FactorialAtom();
}

/// A mathematical expression node of the Go server's `expression.Expr`.
/// Only nodes in the keyboard-editable subset can be converted with
/// [toMathExpression].
class Expr extends Compound {
  const Expr(this.atom, {this.left, this.right});

  final MathAtom atom;
  final Expr? left;
  final Expr? right;

  @override
  List<Expr> expressions() => [this];

  /// Serializes to the plain-text format understood by the Go server.
  @override
  String serialize() {
    switch (atom) {
      case NumberAtom(:final value):
        return _formatNumber(value);
      case ConstantAtom(:final constant):
        return constant == MathConstant.pi ? 'π' : 'e';
      case VariableAtom(:final name, :final indice):
        // The Go Variable.String adds a trailing space after a short index to
        // avoid ambiguities such as x_Ay_A.
        return indice.isEmpty ? name : '${name}_$indice ';
      case OperatorAtom(:final op):
        return _serializeOperator(op);
      case FunctionAtom(:final function):
        return '${function.text}(${right?.serialize() ?? ''})';
      case FactorialAtom():
        return '${left!.serialize()}!';
    }
  }

  /// Converts to a `math_expressions` expression, suitable for
  /// `MathFieldEditingController.updateValue`.
  Expression toMathExpression() {
    switch (atom) {
      case NumberAtom(:final value):
        return Number(value);
      case ConstantAtom(:final constant):
        return Number(constant == MathConstant.pi ? math.pi : math.e);
      case VariableAtom(:final name, :final indice):
        if (indice.isNotEmpty || name.length != 1 || !_isAsciiLetter(name)) {
          throw UnsupportedExpressionError(
            'Only single ASCII-letter variables are supported',
            portion: name,
          );
        }
        return Variable(name);
      case OperatorAtom(:final op):
        switch (op) {
          case MathOperator.plus:
            return Plus(left!.toMathExpression(), right!.toMathExpression());
          case MathOperator.minus:
            final rhs = right!.toMathExpression();
            return left == null
                ? UnaryMinus(rhs)
                : Minus(left!.toMathExpression(), rhs);
          case MathOperator.mult:
            return Times(left!.toMathExpression(), right!.toMathExpression());
          case MathOperator.div:
            return Divide(left!.toMathExpression(), right!.toMathExpression());
          case MathOperator.pow:
            return Power(left!.toMathExpression(), right!.toMathExpression());
        }
      case FunctionAtom(:final function):
        final arg = right!.toMathExpression();
        return switch (function) {
          MathFunctionName.log => Ln(arg),
          MathFunctionName.exp => Exponential(arg),
          MathFunctionName.sin => Sin(arg),
          MathFunctionName.cos => Cos(arg),
          MathFunctionName.tan => Tan(arg),
          MathFunctionName.asin => Asin(arg),
          MathFunctionName.acos => Acos(arg),
          MathFunctionName.atan => Atan(arg),
          MathFunctionName.abs => Abs(arg),
          MathFunctionName.sqrt => Sqrt(arg),
        };
      case FactorialAtom():
        throw const UnsupportedExpressionError('Factorials are not supported');
    }
  }

  String _serializeOperator(MathOperator op) {
    // Unary minus is a `minus` node without a left operand.
    if (left == null) return '-${_parenthesize(right, op, false)}';

    final leftCode = _parenthesize(left, op, true);
    final rightCode = _parenthesize(right, op, false);
    switch (op) {
      case MathOperator.plus:
        if (rightCode.startsWith('-')) {
          return '$leftCode - ${rightCode.substring(1)}';
        }
        return '$leftCode + $rightCode';
      case MathOperator.minus:
        return '$leftCode - $rightCode';
      case MathOperator.mult:
        if (_shouldOmitTimes(left, rightCode, right)) {
          return '$leftCode$rightCode';
        }
        return '$leftCode * $rightCode';
      case MathOperator.div:
        return '$leftCode/$rightCode';
      case MathOperator.pow:
        return '$leftCode ${op.text} $rightCode';
    }
  }

  static String _parenthesize(Expr? expr, MathOperator op, bool isLeft) {
    if (expr == null) return '';
    final code = expr.serialize();
    if (!_needParenthesis(expr, op, isLeft)) return code;
    return '($code)';
  }

  static bool _needParenthesis(Expr expr, MathOperator op, bool isLeft) {
    if (expr.atom case OperatorAtom(op: final childOp)) {
      switch (op) {
        case MathOperator.minus:
          return !isLeft && childOp.index <= MathOperator.minus.index;
        case MathOperator.pow:
          return childOp == MathOperator.pow
              ? isLeft
              : childOp.index < MathOperator.pow.index;
        case MathOperator.mult:
          if (!isLeft && childOp == MathOperator.div) return true;
          return op.index > childOp.index;
        case MathOperator.plus:
        case MathOperator.div:
          return op.index > childOp.index;
      }
    }
    return false;
  }

  static bool _shouldOmitTimes(Expr? left, String rightCode, Expr? right) {
    if (rightCode.startsWith('(')) return true;
    if (right == null) return false;
    switch (right.atom) {
      case VariableAtom():
      case ConstantAtom():
      case FunctionAtom():
        return true;
      case NumberAtom():
        return false;
      case OperatorAtom():
        return right.left != null && right.left!.atom is! NumberAtom;
      case FactorialAtom():
        return right.left != null && right.left!.atom is! NumberAtom;
    }
  }
}

String _formatNumber(double value) {
  if (value.isInfinite) return value.isNegative ? '-inf' : 'inf';
  if (value.isNaN) throw const UnsupportedExpressionError('NaN is not valid');
  var out = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
  if (out.contains('e') || out.contains('E')) {
    out = value
        .toStringAsFixed(12)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
  // The server prefers the French decimal separator, but accepts both.
  return out.replaceAll('.', ',');
}

bool _isAsciiLetter(String s) =>
    s.length == 1 &&
    ((s.codeUnitAt(0) >= 65 && s.codeUnitAt(0) <= 90) ||
        (s.codeUnitAt(0) >= 97 && s.codeUnitAt(0) <= 122));

bool _isAsciiAlnum(String s) =>
    s.isNotEmpty &&
    s.codeUnits.every(
      (c) =>
          (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122),
    );

// ---------------------------------------------------------------------------
// Parsing of the server's plain-text format
// ---------------------------------------------------------------------------

enum _TokenKind {
  number,
  name,
  op,
  lpar,
  rpar,
  under,
  semicolon,
  lbracket,
  rbracket,
  lbrace,
  rbrace,
  factorial,
  end,
}

class _Token {
  const _Token(this.kind, this.text, [this.number]);

  final _TokenKind kind;
  final String text;
  final double? number;
}

const Map<String, String> _superDigits = {
  '⁰': '0',
  '¹': '1',
  '²': '2',
  '³': '3',
  '⁴': '4',
  '⁵': '5',
  '⁶': '6',
  '⁷': '7',
  '⁸': '8',
  '⁹': '9',
};

/// Constructs of the server syntax that the math keyboard cannot represent.
/// They are rejected with a readable message instead of being modeled in the
/// AST.
const Map<String, String> _unsupportedOperators = {
  '==': 'Equality tests',
  '>=': 'Comparisons',
  '<=': 'Comparisons',
  '//': 'Integer quotients',
};

const Map<String, String> _unsupportedSyntax = {
  '>': 'Comparisons',
  '<': 'Comparisons',
  '%': 'Modulo',
  '∪': 'Set unions',
  '∩': 'Set intersections',
  '¬': 'Set complements',
  '"': 'Custom symbols',
  ',': 'Comma-separated arguments',
};

/// Go function and special-function names that the client bridge does not
/// model. They are rejected as whole words so that they are not silently
/// reinterpreted as implicit products of single-letter variables.
const Set<String> _unsupportedKeywords = {
  'round',
  'randint',
  'randprime',
  'randmatrix',
  'randchoice',
  'choicefrom',
  'randdecden',
  'min',
  'max',
  'sum',
  'prod',
  'union',
  'inter',
  'coeff',
  'set',
  'binom',
  'floor',
  'sgn',
  'isprime',
  'forcedecimal',
  'det',
  'trace',
  'trans',
  'transpose',
  'inv',
  'inverse',
};

class _Lexer {
  _Lexer(this.input);

  final String input;
  int _pos = 0;

  List<_Token> tokenize() {
    final out = <_Token>[];
    while (_pos < input.length) {
      final c = input[_pos];
      if (c == ' ' || c == '\t' || c == '\n' || c == '\r') {
        _pos++;
        continue;
      }
      if (_isDigit(c) ||
          (c == '.' && _pos + 1 < input.length && _isDigit(input[_pos + 1]))) {
        out.add(_readNumber());
        continue;
      }
      if (_isLetter(c)) {
        if (_isAsciiLetter(c)) {
          final start = _pos;
          while (_pos < input.length && _isAsciiLetter(input[_pos])) {
            _pos++;
          }
          final word = input.substring(start, _pos);
          if (mathFunctionAliases.containsKey(word) ||
              word.toLowerCase() == 'inf' ||
              word == 'pi') {
            out.add(_Token(_TokenKind.name, word));
          } else if (_unsupportedKeywords.contains(word.toLowerCase())) {
            throw UnsupportedExpressionError(
              '$word is not supported',
              portion: word,
            );
          } else {
            // Like the Go tokenizer, unknown letter runs are single-letter
            // variables separated by implicit multiplication (e.g. "xy").
            _pos = start + 1;
            out.add(_Token(_TokenKind.name, c));
          }
        } else {
          // Non-ASCII letters are single-letter variables (or π), never
          // function names, so they are always their own token.
          out.add(_Token(_TokenKind.name, c));
          _pos++;
        }
        continue;
      }
      if (_superDigits.containsKey(c)) {
        out
          ..add(const _Token(_TokenKind.op, '^'))
          ..add(
            _Token(
              _TokenKind.number,
              _superDigits[c]!,
              double.parse(_superDigits[c]!),
            ),
          );
        _pos++;
        continue;
      }
      final twoChars = input.substring(_pos, math.min(_pos + 2, input.length));
      final twoCharReason = _unsupportedOperators[twoChars];
      if (twoCharReason != null) {
        throw UnsupportedExpressionError(
          '$twoCharReason are not supported',
          portion: twoChars,
        );
      }
      final singleReason = _unsupportedSyntax[c];
      if (singleReason != null) {
        throw UnsupportedExpressionError(
          '$singleReason are not supported',
          portion: c,
        );
      }
      const singleOperators = {'+', '-', '*', '/', '^'};
      if (singleOperators.contains(c)) {
        out.add(_Token(_TokenKind.op, c));
        _pos++;
        continue;
      }
      const delimiters = {
        '(': _TokenKind.lpar,
        ')': _TokenKind.rpar,
        '_': _TokenKind.under,
        ';': _TokenKind.semicolon,
        '[': _TokenKind.lbracket,
        ']': _TokenKind.rbracket,
        '{': _TokenKind.lbrace,
        '}': _TokenKind.rbrace,
        '!': _TokenKind.factorial,
      };
      final kind = delimiters[c];
      if (kind != null) {
        out.add(_Token(kind, c));
        _pos++;
        continue;
      }
      throw UnsupportedExpressionError('Unknown character "$c"', portion: c);
    }
    out.add(const _Token(_TokenKind.end, ''));
    return out;
  }

  _Token _readNumber() {
    final start = _pos;
    while (_pos < input.length && _isDigit(input[_pos])) {
      _pos++;
    }
    if (_pos < input.length && (input[_pos] == '.' || input[_pos] == ',')) {
      _pos++;
      while (_pos < input.length && _isDigit(input[_pos])) {
        _pos++;
      }
    }
    final text = input.substring(start, _pos);
    final value = double.tryParse(text.replaceAll(',', '.'));
    if (value == null) {
      throw UnsupportedExpressionError('Invalid number "$text"', portion: text);
    }
    return _Token(_TokenKind.number, text, value);
  }

  static bool _isDigit(String c) =>
      c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

  static bool _isLetter(String c) {
    final runes = c.runes.toList();
    if (runes.length != 1) return false;
    final r = runes.first;
    if ((r >= 65 && r <= 90) || (r >= 97 && r <= 122)) return true;
    return _unicodeLetter(r);
  }

  static bool _unicodeLetter(int r) =>
      (r >= 0x00C0 && r <= 0x02FF) ||
      (r >= 0x0370 && r <= 0x1FFF) ||
      (r >= 0x3040 && r <= 0x30FF) ||
      (r >= 0x4E00 && r <= 0x9FFF);
}

class _Parser {
  _Parser(this.tokens);

  final List<_Token> tokens;
  int _pos = 0;

  _Token get _peek => tokens[_pos];
  _Token _next() => tokens[_pos++];

  Expr parse() {
    final expr = _additive();
    if (_peek.kind != _TokenKind.end) {
      throw UnsupportedExpressionError(
        'Unexpected "${_peek.text}"',
        portion: _peek.text,
      );
    }
    return expr;
  }

  /// Parses a compound expression, mirroring Go's `ParseCompound`.
  Compound parseCompound() {
    switch (_peek.kind) {
      case _TokenKind.lbracket:
      case _TokenKind.rbracket:
        return _parseInterval();
      case _TokenKind.lbrace:
        return _parseSet();
      case _TokenKind.lpar:
        // Either an expression or a vector: try as an expression first,
        // then fall back to a vector.
        try {
          return _Parser(tokens).parse();
        } on UnsupportedExpressionError {
          return _parseVector();
        }
      default:
        return parse();
    }
  }

  MathVector _parseVector() {
    final opening = _next(); // consume '('
    final (args, _) = _parseExpressionList(
      (kind) => kind == _TokenKind.rpar,
      expectedCloser: _compoundOpenClose[opening.text]!,
    );
    return MathVector(args);
  }

  MathSet _parseSet() {
    final opening = _next(); // consume '{'
    final (args, _) = _parseExpressionList(
      (kind) => kind == _TokenKind.rbrace,
      expectedCloser: _compoundOpenClose[opening.text]!,
    );
    return MathSet(args);
  }

  MathInterval _parseInterval() {
    final opening = _next(); // consume '[' or ']'
    final leftOpen = opening.kind == _TokenKind.rbracket;
    final (args, closer) = _parseExpressionList(
      (kind) => kind == _TokenKind.lbracket || kind == _TokenKind.rbracket,
      expectedCloser: leftOpen ? '[' : ']',
    );
    if (args.length != 2) {
      throw const UnsupportedExpressionError(
        'Deux expressions sont attendues pour un intervalle.',
      );
    }
    return MathInterval(
      args[0],
      args[1],
      leftOpen: leftOpen,
      rightOpen: closer == _TokenKind.lbracket,
    );
  }

  /// Parses a `;`-separated list of expressions followed by a closing
  /// delimiter, mirroring Go's `parser.parseExpressionList`.
  (List<Expr>, _TokenKind) _parseExpressionList(
    bool Function(_TokenKind) isCloser, {
    required String expectedCloser,
  }) {
    final args = <Expr>[];
    while (!isCloser(_peek.kind) && _peek.kind != _TokenKind.end) {
      args.add(_additive());

      final next = _peek;
      if (isCloser(next.kind) || next.kind == _TokenKind.end) {
        continue; // closer is consumed after the loop
      }
      if (next.kind == _TokenKind.semicolon) {
        _next();
        continue;
      }
      throw UnsupportedExpressionError(
        "Expected ';' or '$expectedCloser'",
        portion: next.text,
      );
    }

    final closer = _next();
    if (!isCloser(closer.kind)) {
      throw UnsupportedExpressionError(
        "Missing '$expectedCloser'",
        portion: closer.text,
      );
    }
    return (args, closer.kind);
  }

  Expr _additive() {
    var left = _multiplicative();
    while (_peek.kind == _TokenKind.op &&
        (_peek.text == '+' || _peek.text == '-')) {
      final op = _next().text;
      left = Expr(
        OperatorAtom(_operatorFromText(op)),
        left: left,
        right: _multiplicative(),
      );
    }
    return left;
  }

  Expr _multiplicative() {
    var left = _unary();
    while (true) {
      if (_peek.kind == _TokenKind.op &&
          (_peek.text == '*' || _peek.text == '/')) {
        final op = _next().text;
        left = Expr(
          OperatorAtom(_operatorFromText(op)),
          left: left,
          right: _unary(),
        );
        continue;
      }
      if (_startsMultiplicand(left)) {
        left = Expr(
          const OperatorAtom(MathOperator.mult),
          left: left,
          right: _unary(),
        );
        continue;
      }
      break;
    }
    return left;
  }

  bool _startsMultiplicand(Expr left) {
    if (_peek.kind == _TokenKind.number) {
      // Go rejects x4: no implicit multiplication between a variable and a
      // following digit.
      if (left.atom is VariableAtom) {
        throw UnsupportedExpressionError(
          'Invalid implicit multiplication',
          portion: _peek.text,
        );
      }
      return true;
    }
    if (_peek.kind == _TokenKind.name || _peek.kind == _TokenKind.lpar) {
      return true;
    }
    return false;
  }

  Expr _unary() {
    if (_peek.kind == _TokenKind.op &&
        (_peek.text == '+' || _peek.text == '-')) {
      final op = _next().text;
      // Unary signs bind looser than * and /, as in the Go parser:
      // -3/2 is -(3/2), not (-3)/2.
      final operand = _multiplicative();
      return op == '-'
          ? Expr(const OperatorAtom(MathOperator.minus), right: operand)
          : operand;
    }
    return _power();
  }

  Expr _power() {
    final base = _postfix();
    if (_peek.kind == _TokenKind.op && _peek.text == '^') {
      _next();
      return Expr(
        const OperatorAtom(MathOperator.pow),
        left: base,
        right: _unary(),
      );
    }
    return base;
  }

  Expr _postfix() {
    var expr = _primary();
    while (_peek.kind == _TokenKind.factorial) {
      _next();
      expr = Expr(const FactorialAtom(), left: expr);
    }
    return expr;
  }

  Expr _primary() {
    final token = _next();
    switch (token.kind) {
      case _TokenKind.number:
        return Expr(NumberAtom(token.number!));
      case _TokenKind.lpar:
        final inner = _additive();
        if (_peek.kind != _TokenKind.rpar) {
          throw UnsupportedExpressionError('Missing ")"', portion: _peek.text);
        }
        _next();
        return inner;
      case _TokenKind.name:
        return _name(token);
      default:
        throw UnsupportedExpressionError(
          'Unexpected "${token.text}"',
          portion: token.text,
        );
    }
  }

  Expr _name(_Token token) {
    final name = token.text;
    if (name == 'pi' || name == 'π') {
      return Expr(const ConstantAtom(MathConstant.pi));
    }
    if (name == 'e') {
      return Expr(const ConstantAtom(MathConstant.e));
    }
    if (name == 'inf' || name == 'Inf' || name == 'INF') {
      return Expr(NumberAtom(double.infinity));
    }
    final function = mathFunctionAliases[name];
    if (function != null) {
      if (_peek.kind != _TokenKind.lpar) {
        throw UnsupportedExpressionError(
          'Function $name needs parentheses',
          portion: name,
        );
      }
      _next();
      final arg = _additive();
      if (_peek.kind != _TokenKind.rpar) {
        throw UnsupportedExpressionError(
          'Missing ")" after $name',
          portion: _peek.text,
        );
      }
      _next();
      return Expr(FunctionAtom(function), right: arg);
    }
    if (!_Lexer._isLetter(name)) {
      throw UnsupportedExpressionError(
        'Only single-letter variables are supported',
        portion: name,
      );
    }
    var atom = VariableAtom(name);
    if (_peek.kind == _TokenKind.under) {
      _next();
      final buffer = StringBuffer();
      while (_peek.kind == _TokenKind.number ||
          (_peek.kind == _TokenKind.name && _isAsciiAlnum(_peek.text))) {
        buffer.write(_next().text);
      }
      if (buffer.isEmpty) {
        throw UnsupportedExpressionError('Empty index', portion: name);
      }
      atom = VariableAtom(name, buffer.toString());
    }
    return Expr(atom);
  }

  MathOperator _operatorFromText(String text) {
    switch (text) {
      case '+':
        return MathOperator.plus;
      case '-':
        return MathOperator.minus;
      case '*':
        return MathOperator.mult;
      case '/':
        return MathOperator.div;
      case '^':
        return MathOperator.pow;
      default:
        throw UnsupportedExpressionError(
          'Unknown operator "$text"',
          portion: text,
        );
    }
  }
}

/// Parses the plain-text format used by the Go server.
Expr parseServerExpression(String input) =>
    _Parser(_Lexer(input).tokenize()).parse();

/// Parses a compound expression (a vector, set, interval, or simple
/// expression) in the plain-text format used by the Go server.
/// Mirrors `expression.ParseCompound`.
Compound parseServerCompound(String input) =>
    _Parser(_Lexer(input).tokenize()).parseCompound();

/// Converts a server expression to a `math_expressions` expression, suitable
/// for `MathFieldEditingController.updateValue`.
Expression serverFormatToMathExpression(String input) =>
    parseServerExpression(input).toMathExpression();

/// Converts a `math_expressions` expression (e.g. obtained from
/// `TeXParser(tex).parse()`) to the plain-text format of the Go server.
String expressionToServerFormat(Expression expression) =>
    _exprFromMath(expression).serialize();

Expr _exprFromMath(Expression expression) {
  if (expression is BoundVariable) {
    return _exprFromMath(expression.value as Expression);
  }
  if (expression is Number) {
    if (expression.value == math.pi) {
      return Expr(const ConstantAtom(MathConstant.pi));
    }
    if (expression.value == math.e) {
      return Expr(const ConstantAtom(MathConstant.e));
    }
    return Expr(NumberAtom(expression.value as double));
  }
  if (expression is Variable) {
    if (!_isAsciiLetter(expression.name)) {
      throw UnsupportedExpressionError(
        'Only single ASCII-letter variables are supported',
        portion: expression.name,
      );
    }
    return Expr(VariableAtom(expression.name));
  }
  if (expression is Plus) {
    return Expr(
      const OperatorAtom(MathOperator.plus),
      left: _exprFromMath(expression.first),
      right: _exprFromMath(expression.second),
    );
  }
  if (expression is Minus) {
    return Expr(
      const OperatorAtom(MathOperator.minus),
      left: _exprFromMath(expression.first),
      right: _exprFromMath(expression.second),
    );
  }
  if (expression is Times) {
    return Expr(
      const OperatorAtom(MathOperator.mult),
      left: _exprFromMath(expression.first),
      right: _exprFromMath(expression.second),
    );
  }
  if (expression is Divide) {
    return Expr(
      const OperatorAtom(MathOperator.div),
      left: _exprFromMath(expression.first),
      right: _exprFromMath(expression.second),
    );
  }
  if (expression is Power) {
    final left = _exprFromMath(expression.first);
    if (left.atom case ConstantAtom(:final constant))
      if (constant == MathConstant.e) {
        // math_keyboard renders exp(x) as {e}^{x}.
        return Expr(
          const FunctionAtom(MathFunctionName.exp),
          right: _exprFromMath(expression.second),
        );
      }
    return Expr(
      const OperatorAtom(MathOperator.pow),
      left: left,
      right: _exprFromMath(expression.second),
    );
  }
  if (expression is UnaryMinus) {
    return Expr(
      const OperatorAtom(MathOperator.minus),
      right: _exprFromMath(expression.exp),
    );
  }
  if (expression is UnaryPlus) {
    return _exprFromMath(expression.exp);
  }
  if (expression is Ln) {
    return Expr(
      const FunctionAtom(MathFunctionName.log),
      right: _exprFromMath(expression.arg),
    );
  }
  if (expression is Log) {
    final base = _exprFromMath(expression.base);
    if (base.atom case ConstantAtom(:final constant))
      if (constant == MathConstant.e) {
        return Expr(
          const FunctionAtom(MathFunctionName.log),
          right: _exprFromMath(expression.arg),
        );
      }
    throw UnsupportedExpressionError('Only natural logarithms are supported');
  }
  if (expression is Exponential) {
    return Expr(
      const FunctionAtom(MathFunctionName.exp),
      right: _exprFromMath(expression.args.first),
    );
  }
  if (expression is Sin || expression is Cos || expression is Tan) {
    final name = switch (expression) {
      Sin() => MathFunctionName.sin,
      Cos() => MathFunctionName.cos,
      Tan() => MathFunctionName.tan,
      _ => throw UnsupportedExpressionError('Unreachable'),
    };
    return Expr(
      FunctionAtom(name),
      right: _exprFromMath((expression as DefaultFunction).args.first),
    );
  }
  if (expression is Asin || expression is Acos || expression is Atan) {
    final name = switch (expression) {
      Asin() => MathFunctionName.asin,
      Acos() => MathFunctionName.acos,
      Atan() => MathFunctionName.atan,
      _ => throw UnsupportedExpressionError('Unreachable'),
    };
    return Expr(
      FunctionAtom(name),
      right: _exprFromMath((expression as DefaultFunction).args.first),
    );
  }
  if (expression is Abs) {
    return Expr(
      const FunctionAtom(MathFunctionName.abs),
      right: _exprFromMath(expression.arg),
    );
  }
  if (expression is Sqrt || expression is Root) {
    final root = expression as Root;
    final degree = _exprFromMath(root.n);
    if (degree.atom case NumberAtom(:final value))
      if (value == 2) {
        return Expr(
          const FunctionAtom(MathFunctionName.sqrt),
          right: _exprFromMath(root.arg),
        );
      }
    throw UnsupportedExpressionError('Only square roots are supported');
  }
  throw UnsupportedExpressionError(
    'Expression of type ${expression.runtimeType} is not supported',
  );
}
