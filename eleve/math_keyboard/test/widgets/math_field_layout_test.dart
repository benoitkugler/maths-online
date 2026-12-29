import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';
import '../symbol_keys_helper.dart';

/// Verifies that tall expressions such as fractions stay above the field's
/// bottom border in a dense [InputDecoration].
void main() {
  testWidgets('fraction preview leaves room below the denominator', (
    WidgetTester tester,
  ) async {
    final controller = MathFieldEditingController();
    addTearDown(controller.dispose);
    final numerator = TeXNode(null);
    final denominator = TeXNode(null);
    final root = TeXNode(null);
    root.children.add(
      TeXFunction(r'\frac', root, [.braces, .braces], [numerator, denominator]),
    );
    controller.updateTree(root);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: MathField(
              controller: controller,
              symbolKeys: defaultSymbolKeys(),
              numberPageKeys: defaultNumberPageKeys,
              symbolPageKeys: defaultSymbolPageKeys,
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.only(top: 10, bottom: 4),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final fieldRect = tester.getRect(find.byType(MathField));
    final texRect = tester.getRect(find.byType(Math).first);
    // The extra bottom padding in the preview plus contentPadding.bottom must
    // keep the typeset expression clear of the field's bottom border.
    expect(fieldRect.bottom - texRect.bottom, greaterThanOrEqualTo(12));
    expect(tester.takeException(), isNull);
  });
}
