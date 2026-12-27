package calc

import (
	"strconv"
	"strings"
)

// Session tracks successful calculations separately from the editable entry.
// Its zero value starts in degrees with empty memory.
type Session struct {
	Context
	Committed bool
	Memory    float64
	Stored    bool
}

// Value never evaluates a committed expression twice, even if it uses Ans.
func (s Session) Value(entry string) (float64, error) {
	if s.Committed {
		return s.Ans, nil
	}
	return s.Eval(entry)
}

func (s *Session) Submit(entry string, store bool) error {
	v, err := s.Value(entry)
	if err != nil {
		return err
	}
	s.Ans = v
	s.Committed = true
	if store {
		s.Memory = v
		s.Stored = true
	}
	return nil
}

func (s *Session) Forget() {
	s.Stored = false
	s.Memory = 0
}

func (s Session) Recall() string {
	if !s.Stored {
		return ""
	}
	return "(" + strconv.FormatFloat(s.Memory, 'g', -1, 64) + ")"
}

// Prefix chooses the base of a new expression after a successful submission.
func Prefix(next rune) string {
	if strings.ContainsRune("+-−*×/÷^!", next) {
		return "Ans"
	}
	return ""
}

func Display(value float64) string {
	if value == 0 {
		return "0"
	}
	return strconv.FormatFloat(value, 'g', 12, 64)
}
