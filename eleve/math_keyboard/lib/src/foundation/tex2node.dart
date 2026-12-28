import 'package:math_keyboard/src/foundation/node.dart';

/// Parses a TeX string into a [TeXNode] tree.
///
/// This is a structural parser: it mirrors the TeX input as a tree of
/// [TeXNode], [TeXFunction] and [TeXLeaf] without evaluating or simplifying
/// anything. Function arguments are supported for `^`, `_`, `\frac`, `\sqrt`
/// (including the optional root degree) and `\log_`. Every other construct —
/// including `;`, `\{`, `\}`, `[`, `]`, `!` and `\infty` — is kept as plain
/// leaves, so sets, intervals and factorials survive the round trip.
///
/// Throws a [FormatException] on malformed input.
TeXNode parseTeXToNode(String tex) {
  final root = TeXNode(null);
  _TeXParser(tex).parseSequence(root);
  return root;
}

class _TeXParser {
  _TeXParser(this.input);

  final String input;
  int _pos = 0;

  /// Parses children into [into] until the end of the input or [closing]
  /// (which is consumed).
  void parseSequence(TeXNode into, {String? closing}) {
    final open = closing == ')' ? '(' : closing == ']' ? '[' : null;
    var nested = 0;
    while (_pos < input.length) {
      final c = input[_pos];
      if (closing != null && c == closing) {
        if (nested == 0) {
          _pos++;
          return;
        }
        nested--;
      } else if (open != null && c == open) {
        nested++;
      }
      if (c == ' ' || c == '\t' || c == '\n') {
        _pos++;
        continue;
      }
      if (c == '^' || c == '_') {
        _pos++;
        into.children.add(
          TeXFunction(c, into, [TeXArg.braces], [_parseArgument()]),
        );
        continue;
      }
      if (_startsWith(r'\frac')) {
        _pos += r'\frac'.length;
        into.children.add(
          TeXFunction(
            r'\frac',
            into,
            [TeXArg.braces, TeXArg.braces],
            [_parseArgument(), _parseArgument()],
          ),
        );
        continue;
      }
      if (_startsWith(r'\sqrt')) {
        _pos += r'\sqrt'.length;
        _skipWhitespace();
        if (_peek() == '[') {
          _pos++;
          final degreeNode = TeXNode(null);
          parseSequence(degreeNode, closing: ']');
          into.children.add(
            TeXFunction(
              r'\sqrt',
              into,
              [TeXArg.brackets, TeXArg.braces],
              [degreeNode, _parseArgument()],
            ),
          );
          continue;
        }
        into.children.add(
          TeXFunction(
            r'\sqrt',
            into,
            [TeXArg.braces],
            [_parseArgument()],
          ),
        );
        continue;
      }
      if (_startsWith(r'\log_')) {
        _pos += r'\log_'.length;
        final base = _parseArgument();
        _skipWhitespace();
        if (_peek() != '(') {
          throw FormatException(
            'Expected "(" after \\log_ base',
            input,
            _pos,
          );
        }
        _pos++;
        final argNode = TeXNode(null);
        parseSequence(argNode, closing: ')');
        into.children.add(
          TeXFunction(
            r'\log_',
            into,
            [TeXArg.braces, TeXArg.parentheses],
            [base, argNode],
          ),
        );
        continue;
      }
      if (c == '{') {
        // A group that is not the argument of a function: kept as a single
        // leaf with its raw TeX representation.
        into.children.add(TeXLeaf(_readGroup()));
        continue;
      }
      if (c == '\\') {
        into.children.add(TeXLeaf(_readCommand()));
        continue;
      }
      // Any other single character (digits, letters, operators, parentheses,
      // ';', '!', '[', ']', ...) becomes its own leaf.
      into.children.add(TeXLeaf(c));
      _pos++;
    }
    if (closing != null) {
      throw FormatException('Missing "$closing"', input, _pos);
    }
  }

  /// Parses the argument of a function: a balanced `{...}` group, a
  /// parenthesized `(...)` group, or a single token.
  TeXNode _parseArgument() {
    _skipWhitespace();
    if (_pos >= input.length) {
      throw FormatException('Missing function argument', input, _pos);
    }
    final c = input[_pos];
    if (c == '{') {
      _pos++;
      final node = TeXNode(null);
      parseSequence(node, closing: '}');
      return node;
    }
    if (c == '(') {
      _pos++;
      final node = TeXNode(null);
      parseSequence(node, closing: ')');
      return node;
    }
    final node = TeXNode(null);
    node.children.add(_parseSingleToken());
    return node;
  }

  /// Parses one token (a command, a group or a single character) as a leaf.
  TeX _parseSingleToken() {
    _skipWhitespace();
    if (_pos >= input.length) {
      throw FormatException('Missing token', input, _pos);
    }
    final c = input[_pos];
    if (c == '{') {
      return TeXLeaf(_readGroup());
    }
    if (c == '\\') {
      return TeXLeaf(_readCommand());
    }
    _pos++;
    return TeXLeaf(c);
  }

  /// Reads a balanced `{...}` group, including the braces, and returns its
  /// raw TeX representation.
  String _readGroup() {
    final start = _pos;
    var depth = 0;
    while (_pos < input.length) {
      final c = input[_pos];
      if (c == '{') {
        depth++;
      } else if (c == '}') {
        depth--;
        if (depth == 0) {
          _pos++;
          return input.substring(start, _pos);
        }
      }
      _pos++;
    }
    throw FormatException('Unbalanced braces', input, start);
  }

  /// Reads a `\command`: a backslash followed by letters (and `|`, as in
  /// `\left|`), or a backslash followed by a single non-letter character (a
  /// control symbol such as `\{`, `\}` or `\%`).
  String _readCommand() {
    final start = _pos;
    _pos++; // backslash
    if (_pos >= input.length) {
      return input.substring(start);
    }
    final c = input[_pos];
    if (_isLetter(c) || c == '|') {
      while (_pos < input.length) {
        final next = input[_pos];
        if (_isLetter(next) || next == '|') {
          _pos++;
          continue;
        }
        break;
      }
      return input.substring(start, _pos);
    }
    // Control symbol: backslash + one character.
    _pos++;
    return input.substring(start, _pos);
  }

  bool _startsWith(String pattern) => input.startsWith(pattern, _pos);

  String? _peek() => _pos < input.length ? input[_pos] : null;

  void _skipWhitespace() {
    while (_pos < input.length && ' \t\n'.contains(input[_pos])) {
      _pos++;
    }
  }

  static bool _isLetter(String c) =>
      (c.codeUnitAt(0) >= 65 && c.codeUnitAt(0) <= 90) ||
      (c.codeUnitAt(0) >= 97 && c.codeUnitAt(0) <= 122);
}
