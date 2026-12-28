import 'package:eleve/main_shared.dart';
import 'package:eleve/questions/expression.dart';
import 'package:eleve/questions/expression_bridge.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const _ExpressionTestApp());
}

class _ExpressionTestApp extends StatelessWidget {
  const _ExpressionTestApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Isyro',
      theme: theme,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: localizations,
      supportedLocales: locales,
      home: const _ExpressionTestPage(),
    );
  }
}

/// Manual harness for [ExpressionFieldW] scenarios.
class _ExpressionTestPage extends StatefulWidget {
  const _ExpressionTestPage();

  @override
  State<_ExpressionTestPage> createState() => _ExpressionTestPageState();
}

class _ExpressionTestPageState extends State<_ExpressionTestPage> {
  late final _controllers = <String, ExpressionController>{
    'Empty field': ExpressionController(() {}),
    'Fraction help': ExpressionController(() {}, showFractionHelp: true),
    'Pre-filled': ExpressionController(() {})..setExpression('x^2 + 4/8'),
    'Error state': ExpressionController(() {})..setError(true),
  };
  final _statuses = <String, String>{};

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.mathController.dispose();
    }
    super.dispose();
  }

  void _onSubmitted(String label, ExpressionController controller) {
    final valid = controller.hasValidData();
    String expression;
    try {
      expression = controller.getExpression();
    } on UnsupportedExpressionError catch (e) {
      expression = '<error: ${e.message}>';
    }
    final status = 'hasValidData: $valid | getExpression: "$expression"';
    debugPrint('$label: $status');
    setState(() => _statuses[label] = status);
  }

  Widget _scenario(String label) {
    final controller = _controllers[label]!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          ExpressionFieldW(
            Colors.white,
            controller,
            maxWidthFactor: 0.6,
            onSubmitted: () => _onSubmitted(label, controller),
          ),
          const SizedBox(height: 8),
          Text(
            _statuses[label] ?? 'Press Enter to submit',
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final label in _controllers.keys) _scenario(label),
          ],
        ),
      ),
    );
  }
}
