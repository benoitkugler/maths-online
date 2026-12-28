import 'package:math_keyboard/math_keyboard.dart';

import 'expression_bridge.dart';

// ---------------------------------------------------------------------------
// Compound -> TeXNode
// ---------------------------------------------------------------------------

/// Converts a [Compound] to a [TeXNode] tree editable with the math keyboard.
///
/// The produced tree mirrors the structures the keyboard itself produces:
/// `\frac`, `\sqrt`, `^`, `_` and `\log_` as [TeXFunction] nodes, variables as
/// `{x}` leaves, and the other functions as plain leaves. Operator children
/// are parenthesized following the same precedence rules as [Expr.serialize].
TeXNode compoundToTeXNode(Compound compound) {
  final root = TeXNode(null);
  root.children.addAll(_compoundToTeX(compound, root));
  return root;
}

List<TeX> _compoundToTeX(Compound compound, TeXNode parent) {
  if (compound is MathSet) {
    return [
      const TeXLeaf(r'\{'),
      ..._itemsToTeX(compound.items, parent),
      const TeXLeaf(r'\}'),
    ];
  }
  if (compound is MathVector) {
    return [
      const TeXLeaf('('),
      ..._itemsToTeX(compound.items, parent),
      const TeXLeaf(')'),
    ];
  }
  if (compound is MathInterval) {
    return [
      TeXLeaf(compound.leftOpen ? ']' : '['),
      ..._exprToTeX(compound.left, null, parent, false),
      const TeXLeaf(';'),
      ..._exprToTeX(compound.right, null, parent, false),
      TeXLeaf(compound.rightOpen ? '[' : ']'),
    ];
  }
  return _exprToTeX(compound as Expr, null, parent, false);
}

List<TeX> _itemsToTeX(List<Expr> items, TeXNode parent) => [
  for (var i = 0; i < items.length; i++) ...[
    if (i > 0) const TeXLeaf(';'),
    ..._exprToTeX(items[i], null, parent, false),
  ],
];

/// Converts [expr], wrapping it in parentheses when [parentOp] requires it
/// (same precedence rules as [Expr.serialize]). A null [parentOp] means the
/// expression is delimited by its context (function argument, collection
/// item) and needs no outer parentheses.
List<TeX> _exprToTeX(
  Expr expr,
  MathOperator? parentOp,
  TeXNode parent,
  bool isLeft,
) {
  final content = _exprContent(expr, parent);
  // A power base rendered as {e}^{x} (exp) would produce a double
  // superscript, so it needs parentheses just like a power base does.
  final needsParens =
      parentOp != null &&
      (Expr.needsParenthesis(expr, parentOp, isLeft) ||
          (parentOp == MathOperator.pow && isLeft && _isExp(expr)));
  if (needsParens) {
    return [const TeXLeaf('('), ...content, const TeXLeaf(')')];
  }
  return content;
}

bool _isExp(Expr expr) =>
    expr.atom is FunctionAtom &&
    (expr.atom as FunctionAtom).function == MathFunctionName.exp;

List<TeX> _exprContent(Expr expr, TeXNode parent) {
  final atom = expr.atom;
  switch (atom) {
    case NumberAtom(:final value):
      if (value.isInfinite) {
        return [TeXLeaf(value.isNegative ? '-\\infty' : r'\infty')];
      }
      return [for (final c in formatNumberTeX(value).split('')) TeXLeaf(c)];
    case ConstantAtom(:final constant):
      return [TeXLeaf(constant == MathConstant.pi ? r'{\pi}' : '{e}')];
    case VariableAtom(:final name, :final indice):
      if (indice.isEmpty) {
        return [TeXLeaf('{$name}')];
      }
      final argNode = TeXNode(null)..children.add(TeXLeaf(indice));
      return [
        TeXLeaf('{$name}'),
        TeXFunction('_', parent, [TeXArg.braces], [argNode]),
      ];
    case OperatorAtom(:final op):
      return _operatorToTeX(expr, op, parent);
    case FunctionAtom(:final function):
      return _functionToTeX(expr, function, parent);
    case FactorialAtom():
      // Factorial binds tighter than any operator: a power context
      // parenthesizes every operator child, which is exactly what is needed.
      return [
        ..._exprToTeX(expr.left!, MathOperator.pow, parent, true),
        const TeXLeaf('!'),
      ];
  }
}

List<TeX> _operatorToTeX(Expr expr, MathOperator op, TeXNode parent) {
  if (op == MathOperator.minus && expr.left == null) {
    return [const TeXLeaf('-'), ..._exprToTeX(expr.right!, op, parent, false)];
  }
  switch (op) {
    case MathOperator.div:
      // A structural fraction: its arguments are delimited, so no
      // parentheses are needed around the operands.
      final numerator = TeXNode(null)
        ..children.addAll(_exprToTeX(expr.left!, null, parent, false));
      final denominator = TeXNode(null)
        ..children.addAll(_exprToTeX(expr.right!, null, parent, false));
      return [
        TeXFunction(
          r'\frac',
          parent,
          [TeXArg.braces, TeXArg.braces],
          [numerator, denominator],
        ),
      ];
    case MathOperator.pow:
      // The exponent is delimited by ^{}, the base follows the usual
      // precedence rules.
      final base = _exprToTeX(expr.left!, op, parent, true);
      final exponent = TeXNode(null)
        ..children.addAll(_exprToTeX(expr.right!, null, parent, false));
      return [
        ...base,
        TeXFunction('^', parent, [TeXArg.braces], [exponent]),
      ];
    default:
      final left = _exprToTeX(expr.left!, op, parent, true);
      final right = _exprToTeX(expr.right!, op, parent, false);
      final operator = switch (op) {
        MathOperator.plus => '+',
        MathOperator.minus => '-',
        MathOperator.mult => r'\cdot',
        MathOperator.div || MathOperator.pow => throw StateError('Unreachable'),
      };
      return [...left, TeXLeaf(operator), ...right];
  }
}

List<TeX> _functionToTeX(Expr expr, MathFunctionName function, TeXNode parent) {
  final arg = expr.right!;
  switch (function) {
    case MathFunctionName.sqrt:
      final argNode = TeXNode(null)
        ..children.addAll(_exprToTeX(arg, null, parent, false));
      return [
        TeXFunction(r'\sqrt', parent, [TeXArg.braces], [argNode]),
      ];
    case MathFunctionName.exp:
      // exp(x) is rendered as {e}^{x}, matching the keyboard and the server
      // normalization of e^x.
      final exponent = TeXNode(null)
        ..children.addAll(_exprToTeX(arg, null, parent, false));
      return [
        const TeXLeaf('{e}'),
        TeXFunction('^', parent, [TeXArg.braces], [exponent]),
      ];
    case MathFunctionName.abs:
      return [
        const TeXLeaf(r'\left|'),
        ..._exprToTeX(arg, null, parent, false),
        const TeXLeaf(r'\right|'),
      ];
    default:
      final opener = switch (function) {
        MathFunctionName.log => r'\ln(',
        MathFunctionName.sin => r'\sin(',
        MathFunctionName.cos => r'\cos(',
        MathFunctionName.tan => r'\tan(',
        MathFunctionName.asin => r'\sin^{-1}(',
        MathFunctionName.acos => r'\cos^{-1}(',
        MathFunctionName.atan => r'\tan^{-1}(',
        MathFunctionName.sqrt ||
        MathFunctionName.exp ||
        MathFunctionName.abs => throw StateError('Unreachable'),
      };
      return [
        TeXLeaf(opener),
        ..._exprToTeX(arg, null, parent, false),
        const TeXLeaf(')'),
      ];
  }
}

// ---------------------------------------------------------------------------
// TeXNode -> Compound
// ---------------------------------------------------------------------------

/// Converts a [TeXNode] tree (e.g. `MathFieldEditingController.root`) back to
/// a [Compound].
///
/// [Cursor] nodes are ignored. Throws [UnsupportedExpressionError] on
/// constructs outside the editable subset or on incomplete input (such as
/// empty function arguments while the user is still typing).
Compound teXNodeToCompound(TeXNode node) {
  final items = node.children.where((t) => t is! Cursor).toList();
  return _Reader(items).parseCompound();
}

/// Flat leaves opening a function argument, up to their matching `)` leaf.
const _functionOpeners = <String, MathFunctionName>{
  r'\sin(': MathFunctionName.sin,
  r'\cos(': MathFunctionName.cos,
  r'\tan(': MathFunctionName.tan,
  r'\ln(': MathFunctionName.log,
  r'\sin^{-1}(': MathFunctionName.asin,
  r'\cos^{-1}(': MathFunctionName.acos,
  r'\tan^{-1}(': MathFunctionName.atan,
};

bool _isDigitString(String s) =>
    s.length == 1 && s.codeUnitAt(0) >= 48 && s.codeUnitAt(0) <= 57;

bool _isDecimalSeparator(String s) => s == '.' || s == ',' || s == '{,}';

bool _isVariableLeaf(String s) {
  if (s.length < 3 || !s.startsWith('{') || !s.endsWith('}')) return false;
  final inner = s.substring(1, s.length - 1);
  return inner.runes.length == 1;
}

class _Reader {
  _Reader(this.items);

  final List<TeX> items;
  int _pos = 0;

  TeX? get _peek => _pos < items.length ? items[_pos] : null;

  Compound parseCompound() {
    final first = _peek;
    Compound? compound;
    if (first is TeXLeaf) {
      if (first.expression == r'\{') {
        compound = _parseSet();
      } else if (first.expression == '[' || first.expression == ']') {
        compound = _parseInterval();
      } else if (first.expression == '(' && _hasTopLevelSemicolon()) {
        compound = _parseVector();
      }
    }
    if (compound != null) {
      _expectEnd();
      return compound;
    }
    final expr = _parseAdditive();
    _expectEnd();
    return expr;
  }

  void _expectEnd() {
    final rest = _peek;
    if (rest != null) {
      throw UnsupportedExpressionError(
        'Unexpected "${rest.expression}"',
        portion: rest.expression,
      );
    }
  }

  MathSet _parseSet() {
    _pos++; // consume \{
    final items = <Expr>[];
    while (true) {
      final t = _peek;
      if (t == null) {
        throw const UnsupportedExpressionError("Missing '\\}'");
      }
      if (t is TeXLeaf && t.expression == r'\}') {
        _pos++;
        break;
      }
      if (t is TeXLeaf && t.expression == ';') {
        _pos++;
        continue;
      }
      items.add(_parseAdditive());
    }
    if (items.isEmpty) {
      throw const UnsupportedExpressionError('Empty set');
    }
    return MathSet(items);
  }

  MathInterval _parseInterval() {
    final opening = _peek as TeXLeaf;
    final leftOpen = opening.expression == ']';
    _pos++;
    final left = _parseAdditive();
    _expectLeaf(';');
    final right = _parseAdditive();
    final closer = _peek;
    if (closer is! TeXLeaf ||
        (closer.expression != '[' && closer.expression != ']')) {
      throw const UnsupportedExpressionError(
        'Missing interval closing bracket',
      );
    }
    final rightOpen = closer.expression == '[';
    _pos++;
    return MathInterval(left, right, leftOpen: leftOpen, rightOpen: rightOpen);
  }

  MathVector _parseVector() {
    _pos++; // consume (
    final items = <Expr>[];
    while (true) {
      final t = _peek;
      if (t == null) {
        throw const UnsupportedExpressionError('Missing ")"');
      }
      if (t is TeXLeaf && t.expression == ')') {
        _pos++;
        break;
      }
      if (t is TeXLeaf && t.expression == ';') {
        _pos++;
        continue;
      }
      items.add(_parseAdditive());
    }
    if (items.isEmpty) {
      throw const UnsupportedExpressionError('Empty vector');
    }
    return MathVector(items);
  }

  /// Whether a top-level `;` appears before the `)` matching the opening `(`
  /// at [_pos]. Function openers and groups count towards the nesting depth.
  bool _hasTopLevelSemicolon() {
    var depth = 0;
    for (var i = _pos; i < items.length; i++) {
      final t = items[i];
      if (t is TeXFunction) continue;
      if (t is! TeXLeaf) continue;
      final e = t.expression;
      if (e == '(' || _functionOpeners.containsKey(e)) {
        depth++;
        continue;
      }
      if (e == ')') {
        depth--;
        if (depth == 0) return false;
        continue;
      }
      if (e == ';' && depth == 1) return true;
    }
    return false;
  }

  Expr _parseAdditive() {
    var left = _parseMultiplicative();
    while (true) {
      final t = _peek;
      if (t is! TeXLeaf || (t.expression != '+' && t.expression != '-')) {
        return left;
      }
      _pos++;
      final op = t.expression == '+' ? MathOperator.plus : MathOperator.minus;
      left = Expr(OperatorAtom(op), left: left, right: _parseMultiplicative());
    }
  }

  Expr _parseMultiplicative() {
    var left = _parseUnary();
    while (true) {
      final t = _peek;
      if (t is TeXLeaf) {
        if (t.expression == r'\cdot' || t.expression == '*') {
          _pos++;
          left = Expr(
            const OperatorAtom(MathOperator.mult),
            left: left,
            right: _parseUnary(),
          );
          continue;
        }
        if (t.expression == '/' || t.expression == r'\div') {
          _pos++;
          left = Expr(
            const OperatorAtom(MathOperator.div),
            left: left,
            right: _parseUnary(),
          );
          continue;
        }
      }
      if (_startsMultiplicand(left)) {
        left = Expr(
          const OperatorAtom(MathOperator.mult),
          left: left,
          right: _parseUnary(),
        );
        continue;
      }
      return left;
    }
  }

  bool _startsMultiplicand(Expr left) {
    final t = _peek;
    if (t == null) return false;
    if (t is TeXFunction) {
      return t.expression == r'\frac' || t.expression == r'\sqrt';
    }
    if (t is! TeXLeaf) return false;
    final e = t.expression;
    if (e == ')' ||
        e == ';' ||
        e == '[' ||
        e == ']' ||
        e == '!' ||
        e == r'\}' ||
        e == r'\right|') {
      return false;
    }
    if (_isDigitString(e) || _isDecimalSeparator(e)) {
      // Like the Go parser, a variable directly followed by a digit is
      // rejected (x4 is invalid).
      if (left.atom is VariableAtom) {
        throw UnsupportedExpressionError(
          'Invalid implicit multiplication',
          portion: e,
        );
      }
      return true;
    }
    return e == '(' ||
        e == r'\infty' ||
        e == '{e}' ||
        e == r'{\pi}' ||
        e == r'\left|' ||
        _functionOpeners.containsKey(e) ||
        _isVariableLeaf(e);
  }

  Expr _parseUnary() {
    final t = _peek;
    if (t is TeXLeaf && (t.expression == '-' || t.expression == '+')) {
      _pos++;
      // Unary signs bind looser than * and /, as in the Go parser.
      final operand = _parseMultiplicative();
      if (t.expression == '-') {
        return Expr(const OperatorAtom(MathOperator.minus), right: operand);
      }
      return operand;
    }
    return _parsePower();
  }

  Expr _parsePower() {
    var result = _parsePostfix();
    while (true) {
      final t = _peek;
      if (t is! TeXFunction || t.expression != '^') {
        return result;
      }
      _pos++;
      final arg = _parseNodeExpr(t.argNodes.single);
      // {e}^{x} is the keyboard representation of exp(x); the server
      // normalizes e^x to exp(x) as well.
      if (result.atom case ConstantAtom(
        :final constant,
      ) when constant == MathConstant.e) {
        result = Expr(const FunctionAtom(MathFunctionName.exp), right: arg);
        continue;
      }
      result = Expr(
        const OperatorAtom(MathOperator.pow),
        left: result,
        right: arg,
      );
    }
  }

  Expr _parsePostfix() {
    var expr = _parsePrimary();
    while (true) {
      final t = _peek;
      if (t is TeXFunction && t.expression == '_') {
        _pos++;
        final atom = expr.atom;
        if (atom is! VariableAtom || atom.indice.isNotEmpty) {
          throw UnsupportedExpressionError(
            'Subscript only valid on a plain variable',
            portion: '_',
          );
        }
        final indice = _nodeText(t.argNodes.single);
        if (indice.isEmpty ||
            !indice.runes.every(
              (c) =>
                  (c >= 48 && c <= 57) ||
                  (c >= 65 && c <= 90) ||
                  (c >= 97 && c <= 122),
            )) {
          throw UnsupportedExpressionError('Invalid index', portion: indice);
        }
        expr = Expr(VariableAtom(atom.name, indice));
        continue;
      }
      if (t is TeXLeaf && t.expression == '!') {
        _pos++;
        expr = Expr(const FactorialAtom(), left: expr);
        continue;
      }
      return expr;
    }
  }

  Expr _parsePrimary() {
    final t = _peek;
    if (t == null) {
      throw const UnsupportedExpressionError('Unexpected end of expression');
    }
    if (t is TeXFunction) {
      return _parseFunction(t);
    }
    if (t is! TeXLeaf) {
      throw UnsupportedExpressionError(
        'Unexpected "${t.expression}"',
        portion: t.expression,
      );
    }
    final e = t.expression;
    _pos++;
    if (e == '(') {
      final inner = _parseAdditive();
      _expectLeaf(')');
      return inner;
    }
    final function = _functionOpeners[e];
    if (function != null) {
      final arg = _parseAdditive();
      _expectLeaf(')');
      return Expr(FunctionAtom(function), right: arg);
    }
    if (e == r'\left|') {
      final arg = _parseAdditive();
      _expectLeaf(r'\right|');
      return Expr(const FunctionAtom(MathFunctionName.abs), right: arg);
    }
    if (e == r'\infty') {
      return Expr(NumberAtom(double.infinity));
    }
    if (e == '{e}') {
      return Expr(const ConstantAtom(MathConstant.e));
    }
    if (e == r'{\pi}') {
      return Expr(const ConstantAtom(MathConstant.pi));
    }
    if (_isVariableLeaf(e)) {
      return Expr(VariableAtom(e.substring(1, e.length - 1)));
    }
    if (_isDigitString(e) || _isDecimalSeparator(e)) {
      final buffer = StringBuffer(e);
      while (true) {
        final next = _peek;
        if (next is TeXLeaf &&
            (_isDigitString(next.expression) ||
                _isDecimalSeparator(next.expression))) {
          buffer.write(next.expression);
          _pos++;
          continue;
        }
        break;
      }
      final text = buffer
          .toString()
          .replaceAll('{,}', '.')
          .replaceAll(',', '.');
      final value = double.tryParse(text);
      if (value == null) {
        throw UnsupportedExpressionError(
          'Invalid number "$text"',
          portion: text,
        );
      }
      return Expr(NumberAtom(value));
    }
    throw UnsupportedExpressionError('Unexpected "$e"', portion: e);
  }

  Expr _parseFunction(TeXFunction function) {
    switch (function.expression) {
      case r'\frac':
        _pos++;
        return Expr(
          const OperatorAtom(MathOperator.div),
          left: _parseNodeExpr(function.argNodes[0]),
          right: _parseNodeExpr(function.argNodes[1]),
        );
      case r'\sqrt':
        _pos++;
        if (function.args.length == 2 && function.args[0] == TeXArg.brackets) {
          final degree = _parseNodeExpr(function.argNodes[0]);
          if (degree.atom case NumberAtom(:final value) when value == 2) {
            return Expr(
              const FunctionAtom(MathFunctionName.sqrt),
              right: _parseNodeExpr(function.argNodes[1]),
            );
          }
          throw const UnsupportedExpressionError(
            'Only square roots are supported',
          );
        }
        return Expr(
          const FunctionAtom(MathFunctionName.sqrt),
          right: _parseNodeExpr(function.argNodes[0]),
        );
      case r'\log_':
        _pos++;
        final base = _parseNodeExpr(function.argNodes[0]);
        if (base.atom case ConstantAtom(
          :final constant,
        ) when constant == MathConstant.e) {
          return Expr(
            const FunctionAtom(MathFunctionName.log),
            right: _parseNodeExpr(function.argNodes[1]),
          );
        }
        throw const UnsupportedExpressionError(
          'Only natural logarithms are supported',
        );
      default:
        throw UnsupportedExpressionError(
          'Unsupported function "${function.expression}"',
          portion: function.expression,
        );
    }
  }

  /// Parses a complete expression from a function argument node.
  Expr _parseNodeExpr(TeXNode node) {
    final items = node.children.where((t) => t is! Cursor).toList();
    if (items.isEmpty) {
      throw const UnsupportedExpressionError('Empty function argument');
    }
    final reader = _Reader(items);
    final expr = reader._parseAdditive();
    reader._expectEnd();
    return expr;
  }

  /// Concatenates the leaf texts of a node (used for subscript indices).
  String _nodeText(TeXNode node) {
    final buffer = StringBuffer();
    for (final child in node.children) {
      if (child is! TeXLeaf) {
        throw const UnsupportedExpressionError('Invalid subscript');
      }
      buffer.write(child.expression);
    }
    return buffer.toString();
  }

  void _expectLeaf(String expression) {
    final t = _peek;
    if (t is! TeXLeaf || t.expression != expression) {
      throw UnsupportedExpressionError(
        'Expected "$expression"',
        portion: t?.expression,
      );
    }
    _pos++;
  }
}
