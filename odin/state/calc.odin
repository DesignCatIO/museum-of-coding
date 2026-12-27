package state

import "core:fmt"
import "core:math"
import "core:strconv"

Key :: enum {
	None,
	D0, D1, D2, D3, D4, D5, D6, D7, D8, D9, Point, Sign, Back, CE, AC,
	Add, Sub, Mul, Div, Pow, Equal,
	Sin, Cos, Tan, Asin, Acos, Atan, Square, Root, Recip, Fact, Ln, Log, Exp, Pi, Euler,
	MC, MR, MS, MSub, MAdd,
	Dial,
}

Mode :: enum { DEG, RAD }
Fault :: enum { OK, Divide, Domain, Pole, Factorial, Range, Angle, Full }

Trace :: struct {
	key: Key,
	a, b: f64,
	mode: Mode,
}

Calc :: struct {
	value, left: f64,
	pending:     Key,
	waiting:     bool, // No right operand yet. Another operator replaces the first.
	entry:       [16]byte,
	length:      int,
	mode:        Mode,
	memory:      f64,
	stored:      bool,
	fault:       Fault,
	last:        Trace,
}

number :: proc(x: f64) -> string {
	if x == 0 { return "0" }
	return fmt.tprintf("%.12g", x)
}

display :: proc(c: ^Calc) -> string {
	if c.length > 0 { return string(c.entry[:c.length]) }
	return number(c.value)
}

read_entry :: proc(c: ^Calc) {
	c.waiting = false
	c.last = {}
	c.value, _ = strconv.parse_f64(string(c.entry[:c.length]))
}

type_digit :: proc(c: ^Calc, key: Key) {
	sign := int(c.length > 0 && c.entry[0] == '-')
	if key == .Point {
		for ch in c.entry[:c.length] {
			if ch == '.' { return }
		}
		if c.length == 0 {
			c.entry[0] = '0'
			c.length = 1
		}
		c.entry[c.length] = '.'
	} else {
		if c.length == sign+1 && c.entry[sign] == '0' { c.length = sign }
		count := c.length - sign
		for ch in c.entry[:c.length] {
			if ch == '.' { count -= 1 }
		}
		if count >= 14 {
			c.fault = .Full
			return
		}
		c.entry[c.length] = '0' + byte(key) - byte(Key.D0)
	}
	c.length += 1
	read_entry(c)
}

binary :: proc(key: Key, x, y: f64) -> (f64, Fault) {
	#partial switch key {
	case .Add: return x+y, .OK
	case .Sub: return x-y, .OK
	case .Mul:
		v := x*y
		if x != 0 && y != 0 && v == 0 { return x, .Range }
		return v, .OK
	case .Div:
		if y == 0 { return x, .Divide }
		v := x/y
		if x != 0 && v == 0 { return x, .Range }
		return v, .OK
	case .Pow:
		if x == 0 && y <= 0 || x < 0 && y != math.trunc(y) { return x, .Domain }
		if x != 0 && abs(y * math.ln(abs(x))) > 691 { return x, .Range }
		return math.pow(x, y), .OK
	}
	unreachable()
}

unary :: proc(key: Key, x: f64, mode: Mode) -> (f64, Fault) {
	#partial switch key {
	case .Square: return binary(.Mul, x, x)
	case .Root:
		if x < 0 { return x, .Domain }
		return math.sqrt(x), .OK
	case .Recip: return binary(.Div, 1, x)
	case .Fact:
		if x < 0 || x != math.trunc(x) { return x, .Factorial }
		if x > 166 { return x, .Range }
		product := 1.0
		for i in 2 ..= int(x) { product *= f64(i) }
		return product, .OK
	case .Ln, .Log:
		if x <= 0 { return x, .Domain }
		if key == .Ln { return math.ln(x), .OK }
		return math.log10(x), .OK
	case .Exp:
		if abs(x) > 691 { return x, .Range }
		return math.exp(x), .OK
	case .Sin, .Cos, .Tan:
		quarter: f64 = 90 if mode == .DEG else math.PI/2
		turns := x / quarter
		if abs(turns) > 1e8 { return x, .Angle }
		// Detect exact axes before conversion, including multiples of pi/2.
		n := math.round(turns)
		if x == n * quarter {
			axis := int(n) %% 4
			if key == .Tan {
				if axis % 2 != 0 { return x, .Pole }
				return 0, .OK
			}
			if key == .Cos { axis = (axis + 1) % 4 }
			values := [4]f64{0, 1, 0, -1}
			return values[axis], .OK
		}
		r := x
		if mode == .DEG { r = math.remainder(x, 360) * math.RAD_PER_DEG }
		if key == .Sin { return math.sin(r), .OK }
		if key == .Cos { return math.cos(r), .OK }
		return math.tan(r), .OK
	case .Asin, .Acos, .Atan:
		if key != .Atan && abs(x) > 1 { return x, .Domain }
		factor: f64 = math.DEG_PER_RAD if mode == .DEG else 1
		if key == .Asin { return factor * math.asin(x), .OK }
		if key == .Acos { return factor * math.acos(x), .OK }
		return factor * math.atan(x), .OK
	}
	unreachable()
}

check :: proc(x: f64, fault: Fault) -> Fault {
	if fault != .OK { return fault }
	if math.is_nan(x) || math.is_inf(x) || abs(x) > 1e300 || (x != 0 && abs(x) < 1e-300) {
		return .Range
	}
	return .OK
}

// Only commit a successful calculation. The entry and pending operation
// remain editable if the attempted operation fails.
apply :: proc(c: ^Calc, key: Key) {
	previous := c.fault
	c.fault = .OK
	if key >= .D0 && key <= .Point {
		if previous != .OK && previous != .Full { c.length = 0 }
		type_digit(c, key)
		return
	}

	x := c.value
	#partial switch key {
	case .None: return
	case .AC: c^ = {mode = c.mode, memory = c.memory, stored = c.stored}
	case .CE:
		c.value, c.length, c.waiting, c.last = 0, 0, false, {}
	case .Back:
		if c.length > 0 {
			c.length -= 1
			if c.length == 1 && c.entry[0] == '-' { c.length = 0 }
			if c.length > 0 { read_entry(c) } else { c.value = 0 }
		}
	case .Sign:
		if c.waiting { c.value, c.waiting = 0, false }
		if c.length == 0 {
			if c.value != 0 {
				c.value = -c.value
				c.last = {}
				return
			}
			c.entry[0], c.length = '0', 1
		}
		if c.entry[0] == '-' {
			copy(c.entry[:], c.entry[1:c.length])
			c.length -= 1
		} else {
			copy(c.entry[1:], c.entry[:c.length])
			c.entry[0] = '-'
			c.length += 1
		}
		read_entry(c)
	case .Dial: c.mode = .RAD if c.mode == .DEG else .DEG
	case .MC: c.memory, c.stored = 0, false
	case .MS, .MAdd, .MSub:
		m := x
		if key == .MAdd { m = c.memory+x }
		if key == .MSub { m = c.memory-x }
		c.fault = check(m, .OK)
		if c.fault == .OK { c.memory, c.stored = m, true }
	case .Pi, .Euler, .MR:
		c.value = math.PI
		if key == .Euler { c.value = math.E }
		if key == .MR { c.value = c.memory }
		c.length, c.waiting, c.last = 0, false, {}
	case .Add, .Sub, .Mul, .Div, .Pow, .Equal:
		if c.waiting {
			if key != .Equal { c.pending = key }
			return
		}
		if c.pending != .None {
			v, fault := binary(c.pending, c.left, x)
			c.fault = check(v, fault)
			if c.fault != .OK { return }
			c.last = {c.pending, c.left, x, c.mode}
			c.value = v
		}
		c.length = 0
		c.pending = .None
		if key != .Equal {
			c.left, c.pending, c.waiting = c.value, key, true
		}
	case .Square, .Root, .Recip, .Fact, .Ln, .Log, .Exp,
	     .Sin, .Cos, .Tan, .Asin, .Acos, .Atan:
		v, fault := unary(key, x, c.mode)
		c.fault = check(v, fault)
		if c.fault != .OK { return }
		c.last = {key, x, 0, c.mode}
		c.value, c.length, c.waiting = v, 0, false
	}
}
