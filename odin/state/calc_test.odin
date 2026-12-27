package state

import "core:math"
import "core:testing"

press :: proc(c: ^Calc, keys: ..Key) {
	for k in keys { apply(c, k) }
}

expect :: proc(t: ^testing.T, want: f64, keys: ..Key) {
	c: Calc
	press(&c, ..keys)
	testing.expect_value(t, c.fault, Fault.OK)
	testing.expect(t, abs(c.value-want) < 1e-12)
}

@(test)
execution :: proc(t: ^testing.T) {
	expect(t, 20, .D2, .Add, .D3, .Mul, .D4, .Equal)
	expect(t, 8, .D2, .Pow, .D3, .Equal)
	expect(t, -8, .D2, .Sign, .Pow, .D3, .Equal)
	expect(t, 4, .D2, .Add, .D3, .CE, .D2, .Equal)
	expect(t, 6, .D2, .Add, .Mul, .D3, .Equal, .Equal)
	expect(t, 12, .D2, .Mul, .D3, .Equal, .Add, .D6, .Equal)
	expect(t, 8, .D2, .Mul, .D3, .Equal, .D8)
	expect(t, 11, .D2, .Add, .D3, .Square, .Equal)
	expect(t, -0.5, .Point, .D5, .Sign)
	expect(t, -0.5, .Sign, .Point, .D5)
	expect(t, 1.23, .D1, .Point, .D2, .Point, .D4, .Back, .D3)
	c: Calc
	press(&c, .D1, .Point, .D0, .D0)
	testing.expect_value(t, display(&c), "1.00")
	press(&c, .AC, .D2, .Add, .D3, .CE)
	testing.expect_value(t, c.pending, Key.Add)
	press(&c, .D4, .Equal)
	testing.expect_value(t, c.value, 6.0)
}

@(test)
science :: proc(t: ^testing.T) {
	expect(t, 0.5, .D3, .D0, .Sin)
	expect(t, 0.5, .D6, .D0, .Cos)
	expect(t, 0, .D9, .D0, .Cos)
	expect(t, -1, .Dial, .Pi, .Cos)
	expect(t, 30, .Point, .D5, .Asin)
	expect(t, math.PI/3, .Dial, .Point, .D5, .Acos)
	expect(t, math.PI/4, .Dial, .D1, .Atan)
	expect(t, 1, .D4, .D5, .Tan)
	expect(t, 3, .D1, .D0, .D0, .D0, .Log)
	expect(t, 1, .Euler, .Ln)
	expect(t, math.E, .D1, .Exp)
	expect(t, 1, .D0, .Fact)
	expect(t, 120, .D5, .Fact)
	expect(t, 0.25, .D1, .D6, .Root, .Recip)
	c: Calc
	press(&c, .Pi, .MS, .AC, .MR)
	testing.expect_value(t, display(&c), "3.14159265359")
	testing.expect_value(t, c.value, f64(math.PI))
	press(&c, .D5, .MAdd, .Pi, .MSub, .MR)
	testing.expect_value(t, c.value, 5.0)
	press(&c, .MC, .MR)
	testing.expect(t, c.value == 0 && !c.stored)
}

reject :: proc(t: ^testing.T, want: Fault, key: Key, setup: ..Key) {
	c: Calc
	press(&c, ..setup)
	before := c
	apply(&c, key)
	testing.expect_value(t, c.fault, want)
	c.fault = .OK
	testing.expect(t, before == c)
}

@(test)
errors :: proc(t: ^testing.T) {
	reject(t, .Domain, .Root, .D4, .Sign)
	reject(t, .Domain, .Asin, .D2)
	reject(t, .Domain, .Acos, .D2, .Sign)
	reject(t, .Domain, .Ln, .D0)
	reject(t, .Domain, .Log, .D1, .Sign)
	reject(t, .Domain, .Equal, .D2, .Sign, .Pow, .Point, .D5)
	reject(t, .Divide, .Recip, .D0)
	reject(t, .Divide, .Equal, .D9, .Div, .D0)
	reject(t, .Pole, .Tan, .D9, .D0)
	reject(t, .Pole, .Tan, .D2, .D7, .D0, .Sign)
	reject(t, .Pole, .Tan, .Dial, .Pi, .Div, .D2, .Equal)
	reject(t, .Factorial, .Fact, .D2, .Sign)
	reject(t, .Factorial, .Fact, .Point, .D5)
	reject(t, .Range, .Fact, .D1, .D7, .D1)
	reject(t, .Range, .Exp, .D9, .D9, .D9)
	reject(t, .Range, .Equal, .D1, .D0, .Pow, .D3, .D0, .D9)
	reject(t, .Range, .Square, .D1, .D6, .D0, .Fact)
	expect(t, 3, .D9, .Div, .D0, .Equal, .D3, .Equal)
	expect(t, 2, .D4, .Sign, .Root, .Sign, .Root)
	expect(t, 6, .D9, .D9, .D9, .Exp, .D3, .Fact)
}

@(test)
limits :: proc(t: ^testing.T) {
	reject(t, .Range, .Square, .D1, .D6, .D0, .Fact, .Recip)
	reject(t, .Range, .Equal, .D1, .D6, .D0, .Fact, .Recip, .Div, .D1, .D6, .D0, .Fact)
	c: Calc
	apply(&c, .Sign)
	for i in 0 ..< 14 { apply(&c, .D8) }
	press(&c, .Point, .D7)
	testing.expect_value(t, c.fault, Fault.Full)
	testing.expect_value(t, display(&c), "-88888888888888.")
	press(&c, .Back, .Back, .D7, .Sign)
	testing.expect_value(t, display(&c), "88888888888887")
	press(&c, .AC, .D0, .Sign, .Equal)
	testing.expect_value(t, display(&c), "0")
	press(&c, .D1, .D0, .Pow, .D1, .D2, .Equal)
	testing.expect_value(t, display(&c), "1e+12")
}
