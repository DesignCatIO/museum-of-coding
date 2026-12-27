import 'package:material_ui/material_ui.dart';

import 'calculator.dart';

const _basic = [
  'AC',
  '(',
  ')',
  '⌫',
  '7',
  '8',
  '9',
  '÷',
  '4',
  '5',
  '6',
  '×',
  '1',
  '2',
  '3',
  '−',
  '0',
  '.',
  '=',
  '+',
];

const _science = [
  'sin',
  'cos',
  'tan',
  'π',
  'sin⁻¹',
  'cos⁻¹',
  'tan⁻¹',
  'e',
  'ln',
  'log',
  'exp',
  'EE',
  'x²',
  '√x',
  '1/x',
  '10ˣ',
];

const _tokens = {
  'sin': 'sin(',
  'cos': 'cos(',
  'tan': 'tan(',
  'sin⁻¹': 'asin(',
  'cos⁻¹': 'acos(',
  'tan⁻¹': 'atan(',
  'ln': 'ln(',
  'log': 'log10(',
  'exp': 'exp(',
  'EE': 'E',
  'x²': '^2',
  '√x': 'sqrt(',
  '1/x': 'inv(',
  '10ˣ': '10^',
  'xʸ': '^',
  'x!': '!',
};

const _labels = {
  'AC': 'Clear expression',
  '⌫': 'Backspace',
  '÷': 'Divide',
  '×': 'Multiply',
  '−': 'Subtract',
  '+': 'Add',
  '=': 'Calculate',
  '.': 'Decimal point',
  '(': 'Open parenthesis',
  ')': 'Close parenthesis',
  'Ans': 'Previous answer',
  'sin': 'Sine',
  'cos': 'Cosine',
  'tan': 'Tangent',
  'π': 'Pi',
  'sin⁻¹': 'Inverse sine',
  'cos⁻¹': 'Inverse cosine',
  'tan⁻¹': 'Inverse tangent',
  'e': 'Euler’s number',
  'ln': 'Natural logarithm',
  'log': 'Base ten logarithm',
  'exp': 'Exponential',
  'EE': 'Scientific notation exponent',
  'x²': 'Square',
  '√x': 'Square root',
  '1/x': 'Reciprocal',
  '10ˣ': 'Ten to the power',
  'xʸ': 'Power',
  'x!': 'Factorial',
};

class Keypad extends StatelessWidget {
  const Keypad(this.calc, {super.key});
  final Calculator calc;

  void press(String key) {
    switch (key) {
      case 'AC':
        calc.clear();
      case '⌫':
        calc.backspace();
      case '=':
        calc.calculate();
      default:
        calc.insert(_tokens[key] ?? key);
    }
    calc.focus.requestFocus();
  }

  Widget button(String key, {bool science = false}) {
    final label = _labels[key] ?? key;
    const ink = Color(0xff222347);
    const violet = Color(0xff5142be);
    final (fill, foreground) = switch (key) {
      '=' => (violet, Colors.white),
      'AC' => (const Color(0xffffd9d1), const Color(0xff842715)),
      '÷' ||
      '×' ||
      '−' ||
      '+' => (const Color(0xffd7d1ff), const Color(0xff382587)),
      '(' || ')' || '⌫' => (const Color(0xffe1e3f1), ink),
      _ when science => (const Color(0xffdbeaec), const Color(0xff15474f)),
      _ => (Colors.white, ink),
    };
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: FilledButton(
        key: ValueKey('key-$key'),
        style: FilledButton.styleFrom(
          foregroundColor: foreground,
          backgroundColor: fill,
          minimumSize: Size.zero,
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(science ? 14 : 22),
          ),
        ),
        onPressed: () => press(key),
        child: key == '⌫'
            ? const Icon(
                Icons.backspace_outlined,
                semanticLabel: 'Backspace',
                size: 22,
              )
            : Text(
                key,
                semanticsLabel: label,
                style: TextStyle(
                  fontSize: science ? 17 : 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(18) / 18;
      final keys = [if (calc.expanded) ..._science, ..._basic];
      final cols = box.maxWidth < 252 * scale ? 2 : 4;
      final rows = keys.length ~/ cols;
      final strip = 48 * scale.clamp(1.0, double.infinity);
      final wrap = box.maxWidth < 325 * scale;
      final space = box.maxHeight - strip * (wrap ? 2 : 1);
      final height = (space / rows).clamp(50 * scale, 110 * scale);
      final toggle = TextButton.icon(
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () {
          calc.toggleKeys();
          calc.focus.requestFocus();
        },
        icon: Icon(calc.expanded ? Icons.expand_less : Icons.expand_more),
        label: const Text('Advanced'),
      );
      return SingleChildScrollView(
        child: Column(
          children: [
            if (wrap) SizedBox(height: strip, child: toggle),
            SizedBox(
              height: strip,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!wrap) Expanded(flex: 2, child: toggle),
                  for (final key in ['Ans', 'xʸ', 'x!'])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: button(key, science: true),
                      ),
                    ),
                ],
              ),
            ),
            for (int i = 0; i < keys.length; i += cols)
              SizedBox(
                height: height,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final key in keys.skip(i).take(cols))
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: button(key, science: _science.contains(key)),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}
