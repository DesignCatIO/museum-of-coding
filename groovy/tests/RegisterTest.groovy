import ledger.Register

def calc = new Register()
def keys = { String line -> line.split(' ').each { calc.press(it) } }
keys('2 + 3 * 4 =')
assert calc.value == 20
assert calc.tape.size() == 2
keys('2 ^ 3 =')
assert calc.value == 8
keys('+ 1 =')
assert calc.value == 9
keys('0 . . 5 sign')
assert calc.display == '-0.5' && calc.value == -0.5d
keys('back')
assert calc.display == '0.'
keys('back back')
assert calc.display == '0'
keys('2 + * 3 =')
assert calc.value == 6
keys('3 + 9 CE')
assert calc.pending == '+' && calc.left == 3 && calc.value == 0
keys('4 square =')
assert calc.value == 19
keys('2 + = =')
assert calc.value == 6
keys('paper 1 0 + 2 =')
assert calc.value == 12
keys('=')
assert calc.value == 14
keys('=')
assert calc.value == 16
assert calc.tape.size() == 3
assert calc.tape.every { it.readLines()*.indexOf('.') == [11, 11, 11] }
keys('AC 7 =')
assert calc.value == 7 && calc.tape.size() == 3
['AC', 'CE', 'back', 'square', 'sign', 'pi', 'e', '9', '.'].each { interrupt ->
    keys('AC 2 + 3 =')
    calc.press(interrupt)
    assert !calc.repeatOp
}
keys('AC 6 + 3 = paper mode =')
assert calc.value == 12 && calc.tape.size() == 1
keys('pi cos')
assert calc.value == -1
keys('mode 3 0 sin')
assert Math.abs(calc.value - 0.5d) < 1e-12d
keys('1 / 3 =')
assert calc.display == '0.333333333333'
keys('* 3 =')
assert calc.value == 1

keys('paper 8 / 0 =')
assert calc.error && calc.left == 8 && calc.pending == '/' && calc.tape.empty
keys('+ =')
assert calc.error && calc.tape.empty
keys('2 =')
assert !calc.error && calc.value == 4
keys('4 sign sqrt')
assert calc.error && calc.value == -4
keys('sign sqrt')
assert !calc.error && calc.value == 2
keys('1 0 ^ 3 0 9 *')
assert calc.error == 'Overflow' && calc.left == 10 && calc.value == 309 && calc.pending == '^'
keys('CE 2 =')
assert !calc.error && calc.value == 100
keys('9 0 tan')
assert calc.error && calc.value == 90
keys('back tan')
assert !calc.error
keys('1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6')
assert calc.error && calc.display == '123456789012345'
keys('back')
assert !calc.error && calc.display == '12345678901234'
keys('AC 1 + 1 =')
105.times { calc.press('=') }
assert calc.tape.size() == 100 && calc.value == 107
println 'Register, repeat totals, paper and recovery passed'
