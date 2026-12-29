// `containsSemantics` is deprecated after Flutter 3.40 in favour of
// `isSemantics`, which does not exist on this package's Flutter floor.
// ignore_for_file: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:large_content_viewer/large_content_viewer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';
import 'package:math_keyboard/src/custom_key_icons/custom_key_icons.dart';
import 'package:math_keyboard/src/widgets/keyboard_button.dart';
import 'package:math_keyboard/src/widgets/math_keyboard_theme.dart';
import '../symbol_keys_helper.dart';

void main() {
  String value(MathFieldEditingController controller) =>
      controller.currentEditingValue(placeholderWhenEmpty: false);

  Future<void> pumpKeyboard(
    WidgetTester tester, {
    required MathFieldEditingController controller,
    TextScaler textScaler = TextScaler.noScaling,
    List<String> variables = const [],
    bool accessibleNavigation = false,
    Size viewSize = const Size(400, 800),
  }) async {
    tester.view.physicalSize = viewSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final keyboard = MathKeyboard(
      controller: controller,
      variables: variables,
      symbolKeys: defaultSymbolKeys(variables),
      numberPageKeys: defaultNumberPageKeys,
      symbolPageKeys: defaultSymbolPageKeys,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: textScaler,
                accessibleNavigation: accessibleNavigation,
              ),
              child: keyboard,
            ),
          ),
        ),
      ),
    );
  }

  group('keyboard activation', () {
    testWidgets('a focused key activates with Enter and Space', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpKeyboard(tester, controller: controller);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(value(controller), '7');

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(value(controller), '77');
    });
  });

  testWidgets('key height stays fixed with a larger text scale', (
    tester,
  ) async {
    final controller = MathFieldEditingController();
    addTearDown(controller.dispose);
    await pumpKeyboard(
      tester,
      controller: controller,
      textScaler: const TextScaler.linear(2),
    );

    expect(
      tester.getSize(find.widgetWithText(KeyboardButton, '7')).height,
      MathKeyboardStyle.fallback.keyHeight,
    );
  });

  group('semantics', () {
    testWidgets('keys expose useful button labels', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      final handle = tester.ensureSemantics();
      await pumpKeyboard(tester, controller: controller);

      expect(
        tester.getSemantics(find.byIcon(Icons.keyboard_return)),
        containsSemantics(isButton: true, label: 'Submit'),
      );
      expect(
        tester.getSemantics(find.byIcon(Icons.backspace)),
        containsSemantics(isButton: true, label: 'Delete'),
      );
      expect(find.bySemanticsLabel('7'), findsOneWidget);
      expect(find.bySemanticsLabel('times'), findsOneWidget);
      expect(find.bySemanticsLabel('divided by'), findsOneWidget);
      expect(find.bySemanticsLabel('plus'), findsOneWidget);
      expect(find.bySemanticsLabel('minus'), findsOneWidget);

      handle.dispose();
    });

    testWidgets('variable and function keys have spoken labels', (
      tester,
    ) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      final handle = tester.ensureSemantics();
      await pumpKeyboard(tester, controller: controller, variables: ['x']);
      expect(find.bySemanticsLabel('Variable x'), findsOneWidget);

      await tester.tap(find.byIcon(CustomKeyIcons.key_symbols));
      await tester.pump();
      expect(find.bySemanticsLabel('sine'), findsOneWidget);
      expect(find.bySemanticsLabel('square root'), findsOneWidget);

      handle.dispose();
    });
  });

  group('math field semantics', () {
    testWidgets('the field exposes its value and decoration error', (
      tester,
    ) async {
      final controller = MathFieldEditingController()
        ..addLeaf('7')
        ..addLeaf('+')
        ..addLeaf('8');
      addTearDown(controller.dispose);
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathField(
              controller: controller,
              symbolKeys: defaultSymbolKeys(),
              numberPageKeys: defaultNumberPageKeys,
              symbolPageKeys: defaultSymbolPageKeys,
              decoration: const InputDecoration(errorText: 'Required'),
            ),
          ),
        ),
      );
      await tester.pump();

      final semantics = tester.getSemantics(
        find.bySemanticsLabel('Math field'),
      );
      expect(
        semantics,
        containsSemantics(
          isTextField: true,
          isReadOnly: true,
          value: '7 plus 8',
          hint: 'Required',
        ),
      );

      handle.dispose();
    });

    testWidgets('a trig function reads as a word', (tester) async {
      final controller = MathFieldEditingController()
        ..addLeaf(r'\cos(')
        ..addLeaf('3')
        ..addLeaf(')');
      addTearDown(controller.dispose);
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MathField(
              controller: controller,
              symbolKeys: defaultSymbolKeys(),
              numberPageKeys: defaultNumberPageKeys,
              symbolPageKeys: defaultSymbolPageKeys,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Math field')),
        containsSemantics(value: 'cosine 3 close parenthesis'),
      );

      handle.dispose();
    });
  });

  testWidgets('navigation keys expose cursor context', (tester) async {
    final controller = MathFieldEditingController()..addLeaf('7');
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();
    await pumpKeyboard(tester, controller: controller);

    expect(
      tester.getSemantics(find.byIcon(Icons.chevron_left_rounded)),
      containsSemantics(
        isButton: true,
        label: 'Move cursor left',
        value: 'end of expression',
      ),
    );

    handle.dispose();
  });

  group('large content viewer', () {
    testWidgets('content keys are magnified but icon keys are not', (
      tester,
    ) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await pumpKeyboard(tester, controller: controller);

      expect(
        find.descendant(
          of: find.widgetWithText(KeyboardButton, '7'),
          matching: find.byType(LargeContentViewer),
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          of: find.byIcon(Icons.keyboard_return),
          matching: find.byType(LargeContentViewer),
        ),
        findsNothing,
      );
    });

    testWidgets('page toggle magnifier follows screen-reader mode', (
      tester,
    ) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);

      Finder toggleMagnifier() => find.descendant(
        of: find.widgetWithText(KeyboardButton, '123'),
        matching: find.byType(LargeContentViewer),
      );

      await pumpKeyboard(tester, controller: controller);
      controller.togglePage();
      await tester.pump();
      expect(toggleMagnifier(), findsOneWidget);

      await pumpKeyboard(
        tester,
        controller: controller,
        accessibleNavigation: true,
      );
      expect(toggleMagnifier(), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('landscape shows functions and numbers together', (tester) async {
    final controller = MathFieldEditingController();
    addTearDown(controller.dispose);
    final handle = tester.ensureSemantics();
    await pumpKeyboard(
      tester,
      controller: controller,
      viewSize: const Size(800, 400),
    );

    expect(find.byIcon(CustomKeyIcons.key_symbols), findsNothing);
    expect(find.byIcon(Icons.keyboard_return), findsOneWidget);
    expect(find.widgetWithText(KeyboardButton, '7'), findsOneWidget);
    expect(find.bySemanticsLabel('sine'), findsOneWidget);

    handle.dispose();
  });

  group('focus reporting', () {
    testWidgets('a key reports focus in touch highlight mode', (tester) async {
      final previous = FocusManager.instance.highlightStrategy;
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      addTearDown(() => FocusManager.instance.highlightStrategy = previous);

      const style = MathKeyboardStyle.fallback;
      var focused = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KeyboardButton(
              autofocus: true,
              keyStyle: style.neutralKey,
              borderRadius: style.keyBorderRadius,
              padding: style.keyPadding,
              focusColor: style.focusBorderColor,
              focusWidth: style.focusBorderWidth,
              onFocusChange: (value) => focused = value,
              child: const Text('7'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(focused, isTrue);
    });

    testWidgets('a focused key exposes focus semantics', (tester) async {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      final handle = tester.ensureSemantics();
      await pumpKeyboard(tester, controller: controller);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(
        tester.getSemantics(find.bySemanticsLabel('7')),
        containsSemantics(isButton: true, isFocusable: true, isFocused: true),
      );

      handle.dispose();
    });
  });
}
