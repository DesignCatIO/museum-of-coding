import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fold_calc/calculator.dart';
import 'package:fold_calc/engine.dart';

void main() {
  late Calculator c;
  setUp(() => c = Calculator());
  tearDown(() => c.dispose());

  test('commit once, chain at full precision and start fresh with digits', () {
    c.insert('1/3');
    expect(c.answer, isNull);
    c.calculate();
    c.calculate();
    expect(c.history, hasLength(1));
    expect(c.result, '0.333333333333');
    c.insert('*');
    expect(c.editor.text, 'Ans*');
    c.insert('3');
    c.calculate();
    expect(c.answer, 1);
    c.insert('7');
    expect(c.editor.text, '7');
    c.clear();
    c.insert('Ans');
    c.calculate();
    expect(c.answer, 1);
    c.recall(c.history.last);
    expect(double.parse(c.editor.text), 1 / 3);
  });

  test('errors never replace the last answer or enter history', () {
    c.insert('6*7');
    c.calculate();
    for (final expression in ['sqrt(-1)', '1/0', 'exp(900)', '3+']) {
      c.clear();
      c.insert(expression);
      c.calculate();
      expect(c.editor.text, expression);
      expect(c.error, isNotNull);
      expect(c.answer, 42);
      expect(c.history, hasLength(1));
      c.backspace();
      expect(c.error, isNull);
    }
    c.insert('+Ans');
    c.calculate();
    expect(c.answer, 45);
  });

  test('editing selections and long input', () {
    c.insert('12+34');
    c.calculate();
    c.editor.selection = const TextSelection(baseOffset: 0, extentOffset: 2);
    c.insert('7');
    expect(c.editor.text, '7+34');
    c.backspace();
    expect(c.editor.text, '+34');
    c.insert('1' * 513);
    expect(c.error, isNotNull);
    expect(c.editor.text, '+34');
    c.clear();
    expect(c.error, isNull);
  });

  test('history includes mode and recall keeps negative values grouped', () {
    c.setAngle(Angle.rad);
    c.insert('cos(pi)');
    c.calculate();
    c.setAngle(Angle.deg);
    expect(c.history.single.angle, Angle.rad);
    c.recall(c.history.single);
    c.insert('^2');
    c.calculate();
    expect(c.answer, 1);
    c.clearHistory();
    expect(c.history, isEmpty);
    expect(c.answer, 1);
  });
}
