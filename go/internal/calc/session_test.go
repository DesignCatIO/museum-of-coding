package calc

import (
	"math"
	"testing"
)

func TestRecovery(t *testing.T) {
	var s Session
	if err := s.Submit("1/3", true); err != nil {
		t.Fatal(err)
	}
	if Display(s.Ans) != "0.333333333333" || s.Ans != 1.0/3 {
		t.Fatal(s)
	}
	s.Committed = false
	for _, input := range []string{"sqrt(-1)", "1/0", "exp(1000)"} {
		if s.Submit(input, true) == nil || s.Committed || s.Ans != 1.0/3 || s.Memory != s.Ans {
			t.Fatal(input, s)
		}
	}
	if err := s.Submit("Ans*3", false); err != nil || s.Ans != 1 {
		t.Fatal(s, err)
	}
	if err := s.Submit("Ans*3", false); err != nil || s.Ans != 1 {
		t.Fatal(s, err)
	}
	if Display(math.Copysign(0, -1)) != "0" || Display(1e100) != "1e+100" {
		t.Fatal("number format")
	}
}

func TestMemory(t *testing.T) {
	var s Session
	if err := s.Submit("-3", true); err != nil {
		t.Fatal(err)
	}
	s.Committed = false
	text := s.Recall() + "^2"
	s.Forget()
	if s.Stored || s.Recall() != "" {
		t.Fatal(s)
	}
	if err := s.Submit(text, false); err != nil || s.Ans != 9 {
		t.Fatal(text, s, err)
	}
	if Prefix('×') != "Ans" || Prefix('1') != "" {
		t.Fatal("continuation")
	}
}
