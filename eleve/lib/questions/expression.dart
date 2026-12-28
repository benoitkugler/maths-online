import 'package:eleve/questions/expression_bridge.dart';
import 'package:eleve/questions/expression_texnode.dart';
import 'package:eleve/questions/fields.dart';
import 'package:eleve/types/src_maths_questions_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';

/// All ASCII letters, so that any letter can be typed as a variable.
final _allLetters = <String>[
  ...'abcdefghijklmnopqrstuvwxyz'.split(''),
  ...'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''),
];

class ExpressionController extends FieldController {
  final MathFieldEditingController mathController;

  bool _isDirty = false;

  ExpressionController(super.onEditDone, {bool showFractionHelp = false})
    : mathController = MathFieldEditingController() {
    mathController.addListener(() {
      _isDirty = true;
    });
    if (showFractionHelp) {
      _setFractionHelp();
    }
  }

  /// Sets a fraction template with empty numerator and denominator, with the
  /// cursor in the numerator.
  void _setFractionHelp() {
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
    mathController.updateTree(root, cursorNode: numerator);
    _isDirty = false;
  }

  void submit() {
    _isDirty = false;
    onChange();
  }

  @override
  bool hasValidData() {
    if (_isDirty) return false;
    try {
      return getExpression().isNotEmpty;
    } on UnsupportedExpressionError {
      return false;
    }
  }

  /// Returns the current expression in the server's plain-text format.
  ///
  /// Throws [UnsupportedExpressionError] on incomplete or unsupported input;
  /// call [hasValidData] first (as the other field consumers do).
  String getExpression() {
    return teXNodeToCompound(mathController.root).serialize();
  }

  void setExpression(String expr) {
    final compound = parseServerCompound(expr);
    mathController.updateTree(compoundToTeXNode(compound));
    // cleanup the _isDirty flag (updateTree notifies listeners)
    _isDirty = false;
  }

  @override
  Answer getData() {
    return ExpressionAnswer(getExpression());
  }

  @override
  void setData(Answer answer) {
    setExpression((answer as ExpressionAnswer).expression);
  }
}

class ExpressionFieldW extends StatefulWidget {
  final Color color;
  final ExpressionController _controller;

  /// [maxWidthFactor] set the width of this widget
  /// to [maxWidthFactor] * size width, for a full width
  /// hint
  final double maxWidthFactor;

  /// [hintWidth] is a positive number enabling the field to
  /// have lower width than its normal full width.
  final int hintWidth;

  final bool autofocus;
  final void Function()? onSubmitted;

  // returns a float ratio between 0 and 1
  double get hintWidthRatio {
    // add some additional padding
    var clamped = hintWidth.clamp(10, 27) + 3;
    return clamped.toDouble() / 30.0;
  }

  const ExpressionFieldW(
    this.color,
    this._controller, {
    super.key,
    this.maxWidthFactor = 0.9,
    this.hintWidth = 30,
    this.autofocus = false,
    this.onSubmitted,
  });

  @override
  State<ExpressionFieldW> createState() => _ExpressionFieldWState();
}

class _ExpressionFieldWState extends State<ExpressionFieldW> {
  void _submit() {
    widget._controller.submit();
    if (widget.onSubmitted != null) widget.onSubmitted!();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget._controller.hasError ? Colors.red : widget.color;
    final width =
        MediaQuery.of(context).size.width *
        widget.maxWidthFactor *
        widget.hintWidthRatio;
    final field = MathField(
      controller: widget._controller.mathController,
      autofocus: widget.autofocus,
      variables: _allLetters,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.only(top: 10, bottom: 4),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: color),
        ),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: color),
        ),
      ),
      onSubmitted: (value) => _submit(),
    );
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: widget._controller.isEnabled
          ? field
          : ExcludeFocus(child: AbsorbPointer(child: field)),
    );
  }
}

/// [ExpressionCell] wraps an [ExpressionFieldW] in a [TableCell]
class ExpressionCell extends StatelessWidget {
  final Color color;
  final ExpressionController controller;
  final TableCellVerticalAlignment align;

  const ExpressionCell(this.color, this.controller, this.align, {super.key});

  @override
  Widget build(BuildContext context) {
    return TableCell(
      verticalAlignment: align,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: ExpressionFieldW(color, controller, maxWidthFactor: 0.2),
      ),
    );
  }
}
