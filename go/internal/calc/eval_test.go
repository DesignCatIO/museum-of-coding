package calc

import (
	"math"
	"strings"
	"testing"
)

func TestExpressions(t *testing.T) {
	for input, want := range map[string]float64{
		"2+3*4": 14, "(2+3)*4": 20, "2^3^2": 512, "-2^2": -4, "1e-3*1000": 1,
		"2^-2": .25, "-2^-2": -.25, "1. + +.5E+1": 6, "2 × 3 − 8 ÷ 4": 4,
		"sin(30)": .5, "asin(.5)": 30, "acos(.5)": 60, "atan(1)": 45, "cos(60)": .5, "tan(-45)": -1,
		"log10(1000)": 3, "ln(e)": 1, "exp(ln(4))": 4, "0!": 1, "5!": 120, "fact(3)": 6, "3!^2": 36,
		"SQ(-3)": 9, "sqrt(sq(3)+sq(4))": 5, "inv(2)": .5, "π/pi": 1, "ans+1": 4, "-0": 0,
	} {
		got, err := (Context{Ans: 3}).Eval(input)
		if err != nil || math.Abs(got-want) > 1e-12 || (want == 0 && math.Signbit(got)) {
			t.Errorf("%s = %v (%v), want %v", input, got, err, want)
		}
	}
}

func TestRadians(t *testing.T) {
	c := Context{Radians: true}
	for input, want := range map[string]float64{
		"cos(π)": -1, "sin(pi/6)": .5, "asin(.5)": math.Pi / 6, "acos(0)": math.Pi / 2, "atan(1)": math.Pi / 4,
	} {
		got, err := c.Eval(input)
		if err != nil || math.Abs(got-want) > 1e-12 {
			t.Errorf("%s = %v (%v), want %v", input, got, err, want)
		}
	}
	for _, s := range []string{"tan(pi/2)", "tan(-3*pi/2)", "tan(7*pi/2)"} {
		if _, err := c.Eval(s); err == nil {
			t.Errorf("accepted %q", s)
		}
	}
}

func TestReject(t *testing.T) {
	for _, s := range []string{"", " ", "1;3", "1\x00", "1+2abc", "(4", "1)", "2(3)", "3 4", "1.2.3", "1e+", "1e", "-", ".", "2+", "(1+)", "1//2", "sqrt()", "unknown(3)",
		"1/0", "inv(0)", "0^-1", "0^0", "(-1)^.5", "ln(0)", "log(-1)", "sqrt(-4)", "asin(2)", "acos(-2)",
		"(-2)!", "1.5!", "171!", "tan(90)", "tan(-270)", "sin(1e10)", "1e309", "1e-500", "1e308*10", "exp(1000)", "1/(1e308*10)", "1e400^0",
		strings.Repeat("1", MaxLength+1), strings.Repeat("-", maxDepth+1) + "1", strings.Repeat("1^", maxDepth+1) + "1", strings.Repeat("(", 60) + "1" + strings.Repeat(")", 60)} {
		if v, err := (Context{}).Eval(s); err == nil {
			t.Errorf("accepted %q = %v", s, v)
		}
	}
}
