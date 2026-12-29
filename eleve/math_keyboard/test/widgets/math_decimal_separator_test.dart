import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:math_keyboard/math_keyboard.dart';
import '../symbol_keys_helper.dart';

void main() {
  void pinPortrait(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget app({required Widget child, Locale locale = const Locale('en')}) {
    return MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Localizations.override(
            context: context,
            locale: locale,
            child: child,
          ),
        ),
      ),
    );
  }

  String decimalKeyLabel(WidgetTester tester) {
    final symbols = {
      for (final separator in DecimalSeparator.values) separator.symbol,
    };
    return tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data)
        .whereType<String>()
        .firstWhere(symbols.contains, orElse: () => 'NOT FOUND');
  }

  Future<void> typeOnePointFive(
    WidgetTester tester,
    MathFieldEditingController controller,
  ) async {
    controller
      ..addLeaf('1')
      ..addLeaf('.')
      ..addLeaf('5');
    await tester.pump();
  }

  test('locale maps to the expected separator', () {
    expect(
      DecimalSeparator.fromLocale(const Locale('fr')),
      DecimalSeparator.comma,
    );
    expect(
      DecimalSeparator.fromLocale(const Locale('en')),
      DecimalSeparator.dot,
    );
    expect(
      DecimalSeparator.fromLocale(const Locale('zz')),
      DecimalSeparator.dot,
    );
  });

  testWidgets('keyboard uses the locale separator', (tester) async {
    pinPortrait(tester);
    for (final (locale, symbol) in [
      (const Locale('fr'), ','),
      (const Locale('en'), '.'),
    ]) {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          locale: locale,
          child: MathKeyboard(
            controller: controller,
            symbolKeys: defaultSymbolKeys(),
            numberPageKeys: defaultNumberPageKeys,
            symbolPageKeys: defaultSymbolPageKeys,
          ),
        ),
      );
      expect(decimalKeyLabel(tester), symbol);
    }
  });

  testWidgets('field displays and speaks the locale separator', (tester) async {
    pinPortrait(tester);
    final handle = tester.ensureSemantics();

    for (final (locale, symbol) in [
      (const Locale('fr'), ','),
      (const Locale('en'), '.'),
    ]) {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          locale: locale,
          child: MathField(
            controller: controller,
            symbolKeys: defaultSymbolKeys(),
            numberPageKeys: defaultNumberPageKeys,
            symbolPageKeys: defaultSymbolPageKeys,
          ),
        ),
      );
      await typeOnePointFive(tester, controller);

      expect(
        tester
            .widgetList<RichText>(find.byType(RichText))
            .map((widget) => widget.text.toPlainText()),
        ['1', symbol, '5'],
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Math field')).value,
        '1${symbol}5',
      );
      expect(
        controller.currentEditingValue(placeholderWhenEmpty: false),
        '1.5',
      );
    }
    handle.dispose();
  });

  testWidgets('reported TeX remains canonical for French and English', (
    tester,
  ) async {
    pinPortrait(tester);
    for (final locale in [const Locale('fr'), const Locale('en')]) {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          locale: locale,
          child: MathField(
            controller: controller,
            symbolKeys: defaultSymbolKeys(),
            numberPageKeys: defaultNumberPageKeys,
            symbolPageKeys: defaultSymbolPageKeys,
          ),
        ),
      );
      await typeOnePointFive(tester, controller);
      expect(
        controller.currentEditingValue(placeholderWhenEmpty: false),
        '1.5',
      );
    }
  });

  group('spoken numbers', () {
    String spoken(
      MathFieldEditingController controller,
      DecimalSeparator separator,
    ) => controller.readableExpression(
      MathKeyboardSemantics.fallback,
      decimalSeparator: separator,
    );

    MathFieldEditingController typed(List<String> tokens) {
      final controller = MathFieldEditingController();
      addTearDown(controller.dispose);
      for (final token in tokens) {
        controller.addLeaf(token);
      }
      return controller;
    }

    test('reads a decimal as one number', () {
      final controller = typed(['1', '.', '5']);
      expect(spoken(controller, DecimalSeparator.comma), '1,5');
      expect(spoken(controller, DecimalSeparator.dot), '1.5');
    });

    test('joins digits and keeps operators separated', () {
      final controller = typed(['1', '.', '5', '+', '2', '3', r'\cdot', '4']);
      expect(spoken(controller, DecimalSeparator.comma), '1,5 plus 23 times 4');
    });

    test('is not broken up by the cursor inside a number', () {
      final controller = typed(['1', '.', '5'])..goBack();
      expect(spoken(controller, DecimalSeparator.comma), '1,5');
    });
  });
}
