import ledger.Arithmetic

def calc = new Arithmetic()
def near = { double actual, double expected -> assert Math.abs(actual - expected) < 1e-12d }
def rejects = { Closure calculation ->
    try {
        calculation()
        assert false : 'Expected a numeric error'
    } catch (ArithmeticException e) {
        assert e.message
    }
}

near(calc.apply('sin', 30), 0.5)
near(calc.apply('cos', 60), 0.5)
near(calc.apply('tan', 45), 1)
near(calc.apply('asin', 0.5), 30)
near(calc.apply('acos', 0.5), 60)
near(calc.apply('atan', -1), -45)
[90, -90, 270, -450].each { x -> rejects { calc.apply('tan', x) } }
calc.degrees = false
near(calc.apply('cos', Math.PI), -1)
near(calc.apply('asin', 0.5), Math.PI / 6)
near(calc.apply('acos', -1), Math.PI)
near(calc.apply('atan', 1), Math.PI / 4)
rejects { calc.apply('tan', -3 * Math.PI / 2) }
rejects { calc.apply('sin', 1e13d) }

near(calc.apply('log', 1000), 3)
near(calc.apply('ln', Math.E), 1)
near(calc.apply('exp', 1), Math.E)
near(calc.apply('sqrt', 16), 4)
near(calc.apply('square', -3), 9)
near(calc.apply('recip', -4), -0.25)
near(calc.apply('fact', 0), 1)
near(calc.apply('fact', 5), 120)
assert calc.apply('fact', 170) > 1e306d
[ln:0, log:-1, sqrt:-1, recip:0, asin:-1.1, acos:2, exp:710, square:1e200d].each { op, x ->
    rejects { calc.apply(op, x) }
}
[-1, 0.5, 171].each { x -> rejects { calc.apply('fact', x) } }
rejects { calc.apply('/', 1, 0) }
rejects { calc.apply('^', 0, 0) }
rejects { calc.apply('^', -1, 0.5) }
rejects { calc.apply('^', 10, 309) }

assert Arithmetic.format(-0d) == '0'
assert Arithmetic.format(Math.PI) == '3.14159265359'
assert Arithmetic.format(1e-5d) == '1E-5'
assert Arithmetic.format(1e12d) == '1E12'
[-12345678, 10, 0.2, -0.0001, Math.PI, Double.MAX_VALUE, Double.MIN_VALUE].each {
    assert Arithmetic.format(it, true).indexOf('.') == 9
    assert Arithmetic.format(it, true).size() <= 22
}
println 'Arithmetic and decimal alignment passed'
