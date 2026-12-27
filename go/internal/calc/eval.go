// Package calc evaluates bounded real-valued expressions without UI dependencies.
package calc

import (
	"errors"
	"fmt"
	"math"
	"strconv"
	"strings"
	"unicode"
	"unicode/utf8"
)

const (
	MaxLength = 256
	maxDepth  = 48
)

type Context struct {
	Radians bool
	Ans     float64
}

type parser struct {
	Context
	text []rune
	pos  int
	err  error
}

func (c Context) Eval(input string) (float64, error) {
	if utf8.RuneCountInString(input) > MaxLength {
		return 0, fmt.Errorf("Limit of %d characters", MaxLength)
	}
	p := parser{Context: c, text: []rune(input)}
	v := p.expr(1, 0)
	if p.next() != 0 || p.pos != len(p.text) {
		p.fail("Unexpected input")
	}
	if p.err != nil {
		return 0, p.err
	}
	if v == 0 {
		return 0, nil
	}
	return v, nil
}

func (p *parser) fail(message string) float64 {
	if p.err == nil {
		p.err = errors.New(message)
	}
	return 0
}

func (p *parser) peek() rune {
	if p.pos >= len(p.text) {
		return 0
	}
	return p.text[p.pos]
}

func (p *parser) next() rune {
	for unicode.IsSpace(p.peek()) {
		p.pos++
	}
	return p.peek()
}

func (p *parser) check(v float64) float64 {
	if math.IsInf(v, 0) {
		return p.fail("Numeric overflow")
	}
	if math.IsNaN(v) {
		return p.fail("Outside real domain")
	}
	return v
}

// A sign consumes a complete power. Only powers recurse at their own
// precedence so 2^3^2 groups to the right, and 2^-3 also works.
func (p *parser) expr(minPrec, depth int) float64 {
	if depth > maxDepth {
		return p.fail("Nesting limit reached")
	}
	var v float64
	switch ch := p.next(); ch {
	case '+', '-', '−':
		p.pos++
		v = p.expr(3, depth+1)
		if ch != '+' {
			v = -v
		}
	default:
		v = p.atom(depth)
	}
	for p.err == nil {
		op := p.next()
		var prec int
		switch op {
		case '+', '-', '−':
			prec = 1
		case '*', '×', '/', '÷':
			prec = 2
		case '^':
			prec = 3
		case '!':
			p.pos++
			v = p.factorial(v)
			continue
		default:
			return v
		}
		if prec < minPrec {
			return v
		}
		p.pos++
		if op != '^' {
			prec++
		}
		right := p.expr(prec, depth+1)
		switch op {
		case '+':
			v += right
		case '-', '−':
			v -= right
		case '*', '×':
			v *= right
		case '/', '÷':
			if right == 0 {
				return p.fail("Division by zero")
			}
			v /= right
		case '^':
			if v == 0 && right < 0 {
				return p.fail("Division by zero")
			}
			if v == 0 && right == 0 {
				return p.fail("Undefined power")
			}
			v = math.Pow(v, right)
		}
		v = p.check(v)
	}
	return v
}

func digit(r rune) bool { return r >= '0' && r <= '9' }

func (p *parser) number() float64 {
	start := p.pos
	for digit(p.peek()) {
		p.pos++
	}
	if p.peek() == '.' {
		p.pos++
		for digit(p.peek()) {
			p.pos++
		}
	}
	mantissa := string(p.text[start:p.pos])
	if p.peek() == 'e' || p.peek() == 'E' {
		p.pos++
		if p.peek() == '+' || p.peek() == '-' || p.peek() == '−' {
			p.pos++
		}
		if !digit(p.peek()) {
			return p.fail("Exponent needs digits")
		}
		for digit(p.peek()) {
			p.pos++
		}
	}
	literal := strings.ReplaceAll(string(p.text[start:p.pos]), "−", "-")
	v, err := strconv.ParseFloat(literal, 64)
	if math.IsInf(v, 0) {
		return p.fail("Numeric overflow")
	}
	if err != nil {
		return p.fail("Invalid number")
	}
	if v == 0 && strings.Trim(mantissa, "0.") != "" {
		return p.fail("Number too small")
	}
	return v
}

func (p *parser) atom(depth int) float64 {
	ch := p.next()
	if digit(ch) || ch == '.' {
		return p.number()
	}
	name := ""
	if unicode.IsLetter(ch) {
		start := p.pos
		for unicode.IsLetter(p.peek()) || digit(p.peek()) {
			p.pos++
		}
		name = strings.ToLower(string(p.text[start:p.pos]))
		switch name {
		case "pi", "π":
			return math.Pi
		case "e":
			return math.E
		case "ans":
			return p.Ans
		}
	}
	if p.next() != '(' {
		return p.fail("Expected a value or (")
	}
	p.pos++
	v := p.expr(1, depth+1)
	if p.next() != ')' {
		return p.fail("Missing closing )")
	}
	p.pos++
	if name == "" {
		return v
	}
	return p.check(p.call(name, v))
}

func (p *parser) factorial(v float64) float64 {
	if v < 0 || math.Trunc(v) != v {
		return p.fail("Use a whole number ≥ 0")
	}
	if v > 170 {
		return p.fail("Factorial limit is 170")
	}
	product := 1.0
	for n := 2.0; n <= v; n++ {
		product *= n
	}
	return product
}

func (p *parser) call(name string, v float64) float64 {
	factor := 1.0
	if !p.Radians {
		factor = math.Pi / 180
	}
	switch name {
	case "sq":
		return v * v
	case "sqrt":
		return math.Sqrt(v)
	case "inv":
		if v == 0 {
			return p.fail("Division by zero")
		}
		return 1 / v
	case "fact":
		return p.factorial(v)
	case "exp":
		return math.Exp(v)
	case "ln", "log", "log10":
		if v <= 0 {
			return p.fail("Logs require x > 0")
		}
		if name == "ln" {
			return math.Log(v)
		}
		return math.Log10(v)
	case "sin", "cos", "tan":
		if math.Abs(v) > 1e9 {
			return p.fail("Angle out of range")
		}
		x := v * factor
		if name == "sin" {
			return math.Sin(x)
		}
		if name == "cos" {
			return math.Cos(x)
		}
		// Measure the distance from an odd quarter-turn in the input unit.
		halfTurn := 180.0
		if p.Radians {
			halfTurn = math.Pi
		}
		if halfTurn/2-math.Abs(math.Remainder(v, halfTurn)) <= 1e-15*math.Max(1, math.Abs(v)) {
			return p.fail("Tangent undefined")
		}
		return math.Tan(x)
	case "asin":
		return math.Asin(v) / factor
	case "acos":
		return math.Acos(v) / factor
	case "atan":
		return math.Atan(v) / factor
	}
	return p.fail("Unknown function")
}
