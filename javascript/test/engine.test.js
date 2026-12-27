import test from 'node:test';
import assert from 'node:assert/strict';
import { evaluate, format, CalculationError, MAX_LENGTH } from '../engine.js';

test('precedence, grouping, signed numbers and scientific notation', () => {
  for (const [text, expected] of [
    ['2+3*4', 14], ['(2+3)*4', 20], ['2^3^2', 512], ['-2^2', -4],
    ['1e-3*1000', 1], ['  +.5E+1 × (−3.) ÷ 2 ', -7.5], ['-2^-2', -0.25],
    ['2^3!', 64], ['8/4/2', 1], ['1--3', 4], ['sqr(sqrt(16))', 16],
    ['inv(4)', .25], ['0!', 1], ['5!', 120], ['fact(4)', 24],
    ['Ans * 2', 18], ['-0', 0]
  ]) assert.equal(evaluate(text, 'DEG', 9), expected, text);
});

test('trigonometry, inverses, logs and constants', () => {
  for (const [text, mode, expected] of [
    ['sin(30)', 'DEG', .5], ['cos(π)', 'RAD', -1], ['asin(.5)', 'DEG', 30],
    ['acos(0)', 'DEG', 90], ['atan(1)', 'DEG', 45], ['tan(45)', 'DEG', 1],
    ['sin(pi/6)', 'RAD', .5], ['asin(1)', 'RAD', Math.PI / 2],
    ['acos(-1)', 'RAD', Math.PI], ['atan(1)', 'RAD', Math.PI / 4],
    ['log10(1000)', 'RAD', 3], ['ln(e)', 'RAD', 1], ['exp(ln(12))', 'DEG', 12]
  ]) assert.ok(Math.abs(evaluate(text, mode) - expected) < 1e-12, text);
  assert.equal(evaluate('sin(180)'), 0);
  assert.ok(evaluate('tan(89.999)') > 1000);
});

test('invalid expressions and bounded work', () => {
  for (const text of ['', '2.3.4', '1e-', '1e', '4foo', '(1', '1)', '1+',
    '2 3', '2(3)', 'sin()', 'foo(1)', 'Ans', 'Math.sin(0)', '<img src=x>',
    '2'.repeat(MAX_LENGTH + 1), '('.repeat(60) + '0' + ')'.repeat(60),
    '-'.repeat(60) + '1', '1^'.repeat(60) + '1']) {
    assert.throws(() => evaluate(text), CalculationError, text);
  }
});

test('bad domains, singularities and intermediate overflow fail', () => {
  for (const text of ['1/0', 'inv(0)', '0^-1', '0^0', '(-1)^.5', 'sqrt(-2)',
    'ln(0)', 'log10(-1)', 'asin(2)', 'acos(-2)', '(-1)!', '1.2!', '171!',
    'tan(90)', 'tan(-270)', 'tan(450)', 'tan(1e99)', 'exp(999)', '1e999',
    '1/(1e308*2)', '10^309']) assert.throws(() => evaluate(text), CalculationError, text);
  for (const text of ['tan(pi/2)', 'tan(-3*pi/2)', 'tan(5*pi/2)']) {
    assert.throws(() => evaluate(text, 'RAD'), /undefined/);
  }
});

test('twelve significant digits and no displayed negative zero', () => {
  assert.equal(format(-0), '0');
  assert.equal(format(1 / 3), '0.333333333333');
  assert.equal(format(1e-12), '1e-12');
  assert.equal(format(1e23), '1e+23');
  assert.equal(format(Number.MAX_VALUE), '1.79769313486e+308');
});
