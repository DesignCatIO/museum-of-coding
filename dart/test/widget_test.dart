import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fold_calc/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> resize(WidgetTester tester, double width, double height) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
  }

  TextField field(WidgetTester tester) => tester.widget(find.byType(TextField));
  String expression(WidgetTester tester) => field(tester).controller!.text;
  String result(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('answer'))).data!;
  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey('key-$key'));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'start narrow, unfold and finish wide without changing controller',
    (tester) async {
      await resize(tester, 400, 640);
      await tester.pumpWidget(const FoldApp());
      await tester.pumpAndSettle();
      final controller = field(tester).controller;
      await tester.enterText(find.byType(TextField), 'sin(30)');
      await enter(tester);
      expect(result(tester), '0.5');
      await tester.tap(find.byTooltip('History'));
      await tester.pumpAndSettle();
      expect(find.text('History'), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      for (final key in ['2', '+', '3']) {
        await tap(tester, key);
      }
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(find.text('cos⁻¹'), findsOneWidget);
      await resize(tester, 960, 808);
      expect(field(tester).controller, same(controller));
      expect(expression(tester), '2+3');
      expect(field(tester).focusNode!.hasFocus, isTrue);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '2+3*4',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      await enter(tester);
      expect(result(tester), '14');
      expect(find.text('History'), findsOneWidget);
      expect(find.text('sin(30)'), findsOneWidget);
      expect(find.text('DEG'), findsNWidgets(3));
      expect(find.text('2+3*4'), findsNWidgets(2));
      expect(find.text('cos⁻¹'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(expression(tester), isEmpty);
    },
  );

  testWidgets('mode, pointer trig, correction, clear, and continued typing', (
    tester,
  ) async {
    await resize(tester, 960, 808);
    await tester.pumpWidget(const FoldApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('RAD'));
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    for (final key in ['cos', 'π', ')', '=']) {
      await tap(tester, key);
    }
    expect(result(tester), '-1');
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'cos(π)*',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    await tester.pumpAndSettle();
    expect(expression(tester), 'Ans*');
    await tap(tester, '5');
    await enter(tester);
    expect(result(tester), '-5');
    await tap(tester, '1');
    await tap(tester, '÷');
    await tap(tester, '0');
    final correction = find.byKey(const ValueKey('key-⌫'));
    final beforeError = tester.getCenter(correction);
    await enter(tester);
    expect(result(tester), contains('zero'));
    expect(tester.getCenter(correction), beforeError);
    await tap(tester, '⌫');
    await tap(tester, '4');
    await tap(tester, '=');
    expect(result(tester), '0.25');
    await tap(tester, 'AC');
    await tap(tester, 'Ans');
    await enter(tester);
    expect(result(tester), '0.25');
  });

  testWidgets('small window and large text keep controls available', (
    tester,
  ) async {
    await resize(tester, 360, 540);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const FoldApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tap(tester, 'sin⁻¹');
    await tap(tester, '1');
    await tap(tester, ')');
    await tap(tester, '=');
    expect(result(tester), '90');
    expect(tester.takeException(), isNull);
  });
}
