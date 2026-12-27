import 'package:flutter/widgets.dart';

import 'engine.dart';

typedef Entry = ({String expression, double result, Angle angle});

class Calculator extends ChangeNotifier {
  static const _limitError = 'Limit of $maxInput characters';
  final editor = TextEditingController();
  final focus = FocusNode(debugLabel: 'Expression');
  final history = <Entry>[];
  Angle angle = Angle.deg;
  bool expanded = false;
  bool committed = false;
  String? error;
  double? answer;

  String get result {
    if (committed) return display(answer!);
    if (editor.text.isEmpty) return '0';
    try {
      return display(evaluate(editor.text, angle: angle, ans: answer));
    } on CalculationError {
      return '—';
    }
  }

  void toggleKeys() {
    expanded = !expanded;
    notifyListeners();
  }

  void setAngle(Angle mode) {
    angle = mode;
    error = null;
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    notifyListeners();
  }

  void calculate() {
    if (committed || error == _limitError) return;
    try {
      final x = evaluate(editor.text, angle: angle, ans: answer);
      answer = x;
      history.insert(0, (expression: editor.text, result: x, angle: angle));
      if (history.length > 40) history.removeLast();
      committed = true;
      error = null;
      editor.selection = TextSelection.collapsed(offset: editor.text.length);
    } on CalculationError catch (e) {
      error = e.message;
    }
    notifyListeners();
  }

  // Both native text input and buttons pass through this edit policy. A
  // selection or a caret moved into an expression always permits correction.
  TextEditingValue formatEdit(TextEditingValue old, TextEditingValue next) {
    if (committed &&
        old.selection.isCollapsed &&
        old.selection.end == old.text.length &&
        next.text.startsWith(old.text) &&
        next.text.length > old.text.length) {
      final suffix = next.text.substring(old.text.length);
      final chain = '+-−*/×÷^!'.contains(suffix[0]);
      next = _value(chain ? 'Ans$suffix' : suffix);
      if (next.text == old.text) edited(next.text);
    }
    if (next.text.length > maxInput) {
      error = _limitError;
      notifyListeners();
      return old;
    }
    return next;
  }

  void edited(String _) {
    error = null;
    committed = false;
    notifyListeners();
  }

  void insert(String token) {
    final old = editor.value;
    final range = old.selection.isValid
        ? old.selection
        : TextSelection.collapsed(offset: old.text.length);
    final text = old.text.replaceRange(range.start, range.end, token);
    final next = formatEdit(old, _value(text, range.start + token.length));
    if (next == old && error != null) return;
    editor.value = next;
    edited(next.text);
  }

  void backspace() {
    final selection = editor.selection;
    if (!selection.isValid) return;
    if (selection.isCollapsed) {
      if (selection.start == 0) return;
      final before = selection.textBefore(editor.text);
      editor.selection = TextSelection(
        baseOffset: selection.start - before.characters.last.length,
        extentOffset: selection.end,
      );
    }
    insert('');
  }

  void recall(Entry item) {
    final x = item.result;
    final literal = x < 0 ? '($x)' : x.toString();
    editor.value = _value(literal);
    edited(literal);
  }

  void clear() {
    editor.clear();
    edited('');
  }

  TextEditingValue _value(String text, [int? caret]) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: caret ?? text.length),
  );

  @override
  void dispose() {
    editor.dispose();
    focus.dispose();
    super.dispose();
  }
}
