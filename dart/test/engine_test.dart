import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:fold_calc/engine.dart';

void main() {
  test('precedence, associativity, signed operands and constants', () {
    for (final entry in {
      '2+3*4': 14,
      '(2+3)*4': 20,
      '2^3^2': 512,
      '-2^2': -4,
      '(-2)^2': 4,
      '2^-3': 0.125,
      '1e-3*1000': 1,
      '-.5E+2': -50,
      '10 − 6 ÷ 3 × 2': 6,
      'sqrt(square(-4))': 4,
      'inv(5)': .2,
      'exp(ln(e))': math.e,
      '0!': 1,
      '5!': 120,
      '2^3!': 64,
      'fact(3)': 6,
      'log10(1000)': 3,
      'ln(e)': 1,
      'Ans/π': 2,
    }.entries) {
      expect(
        evaluate(entry.key, ans: 2 * math.pi),
        closeTo(entry.value, 1e-12),
        reason: entry.key,
      );
    }
  });

  test('direct and inverse trig use the requested units', () {
    expect(evaluate('sin(30)'), closeTo(.5, 1e-12));
    expect(evaluate('cos(pi)', angle: Angle.rad), closeTo(-1, 1e-12));
    expect(evaluate('tan(45)'), closeTo(1, 1e-12));
    expect(evaluate('asin(.5)'), closeTo(30, 1e-12));
    expect(evaluate('acos(0)'), closeTo(90, 1e-12));
    expect(evaluate('atan(-1)'), closeTo(-45, 1e-12));
    expect(evaluate('asin(.5)', angle: Angle.rad), closeTo(math.pi / 6, 1e-12));
    expect(evaluate('sin(180)'), 0);
  });

  test('malformed expressions, unsafe domains and overflow are rejected', () {
    for (final expression in [
      '',
      '1abc',
      '(2+3',
      '2+3)',
      '1.2.3',
      '1e',
      '2**3',
      '3-',
      '2^',
      'a(2)',
      '1 2',
      'sin()',
      'Ans',
      '1/0',
      'inv(0)',
      '(-1)!',
      '.5!',
      '171!',
      'sqrt(-2)',
      'ln(0)',
      'log(-1)',
      'asin(2)',
      'acos(-2)',
      'tan(90)',
      'tan(-270)',
      '0^-1',
      '(-3)^.5',
      '1e999',
      '1e300*1e300',
      'exp(1000)',
      '9^999',
      '0^0',
      '1' * 513,
      '${'(' * 49}1${')' * 49}',
      '${'-' * 49}1',
      '${'2^' * 49}1',
    ]) {
      expect(
        () => evaluate(expression),
        throwsA(isA<CalculationError>()),
        reason: expression,
      );
    }
    expect(
      () => evaluate('tan(3*pi/2)', angle: Angle.rad),
      throwsA(isA<CalculationError>()),
    );
  });

  test('display is compact and suppresses negative zero', () {
    expect(display(-0.0), '0');
    expect(display(1 / 3), '0.333333333333');
    expect(display(1e100), '1e+100');
    expect(display(1200), '1200');
    expect(display(1e-10), '1e-10');
  });
}
