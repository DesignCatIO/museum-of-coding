assert = require 'node:assert/strict'
test = require 'node:test'
{Calculator, format} = require '../src/engine'

run = (sequence, calc = new Calculator) ->
  for key in sequence.split ' '
    if /^[\d.]+$/.test key
      calc.press digit for digit in key
    else
      calc.press key
  calc

check = (sequence, expected, calc) ->
  calc = run sequence, calc
  assert.equal calc.error, null, sequence
  assert.ok Math.abs(calc.value - expected) <= 1e-12 * Math.max(1, Math.abs expected), "#{sequence} got #{calc.value}"
  calc

test 'left to right, operator replacement, CE and equals', ->
  check '2 + 3 * 4 =', 20
  check '2 ^ 3 =', 8
  check '5 + * 4 = = - 1 =', 19
  check '12 + 9 CE 2 =', 14
  check '2 + 3 = 8', 8
  check '2 + 3 square =', 11
  check '3 + 5 AC 4 =', 4
  check '2 + =', 2

test 'editable decimals and normalized zero', ->
  check '..5. sign', -0.5
  check '0.5 sign 2 back', -0.5
  assert.equal run('0 sign').readout(), '0'
  assert.equal run('0.5 sign back').readout(), '0.'
  assert.equal run('12.00').readout(), '12.00'
  assert.equal run('1234567890123456').error, '15 digit limit'
  assert.equal run('1234567890123456 back').readout(), '12345678901234'

test 'working precision survives display formatting', ->
  c = check '1 / 3 =', 1/3
  assert.equal c.readout(), '0.333333333333'
  assert.equal run('* 3 =', c).value, 1
  assert.match format(Number.MAX_VALUE), /e\+308$/
  assert.equal format(1e-12), '1e-12'

test 'angles in both directions and units', ->
  check '30 sin', 0.5
  check '30 sin asin', 30
  check 'angle pi cos', -1
  check 'angle 0 acos', Math.PI/2
  check '0.5 asin', 30
  check '1 atan', 45
  check '45 tan', 1
  check '180 sin', 0

test 'constants, logs, powers and factorials', ->
  check '1000 log', 3
  check 'e ln', 1
  check '1 exp', Math.E
  check '4 root reciprocal', 0.5
  check '0 factorial', 1
  check '5 factorial', 120
  check '170 factorial', 7.257415615307999e306

test 'failed operations preserve operands for correction', ->
  c = run '7 / 0 ='
  assert.match c.error, /zero/
  assert.deepEqual c.pending, {op: '/', left: 7}
  assert.equal c.value, 0
  check '2 =', 3.5, c
  c = run '10 ^ 400 ='
  assert.match c.error, /Overflow/
  check 'CE 2 =', 100, c
  c = run '9 sign root'
  assert.equal c.value, -9
  assert.match c.error, /domain/
  check 'sign root', 3, c

test 'reject singularities, fractional factorials and overflow', ->
  for sequence in [
    '0 reciprocal', '0 ln', '1 sign log', '2 asin', '2 sign acos'
    '0 ^ 0 =', '2 sign ^ .5 =', '90 tan', '270 sign tan', 'angle pi / 2 = tan'
    '1 sign factorial', '3.5 factorial', '171 factorial', '710 exp'
  ]
    c = run sequence
    assert.ok c.error, sequence
    assert.ok Number.isFinite c.value
    check '4 root', 2, c
