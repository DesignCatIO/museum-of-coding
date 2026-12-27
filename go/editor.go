package main

import (
	"strings"
	"unicode/utf8"

	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/driver/desktop"
	"fyne.io/fyne/v2/widget"

	"museum.local/field/internal/calc"
)

// Both physical keys and calculator buttons edit the same native Entry.
// Delegate selections, cursor motion, undo and clipboard commands to Fyne.
type editor struct {
	widget.Entry
	state     calc.Session
	shortcuts map[fyne.KeyName]func()
	show      func(value string, status string)
}

func newEditor(show func(string, string)) *editor {
	e := &editor{show: show}
	e.Wrapping = fyne.TextWrap(fyne.TextTruncateClip)
	e.TextStyle = fyne.TextStyle{Monospace: true}
	e.PlaceHolder = "Enter expression"
	e.ExtendBaseWidget(e)
	e.OnChanged = func(string) { e.preview() }
	e.OnSubmitted = func(string) { e.submit(false) }
	e.preview()
	return e
}

func (e *editor) preview() {
	e.state.Committed = false
	if e.Text == "" {
		e.show("0", "READY")
		return
	}
	v, err := e.state.Eval(e.Text)
	if err != nil {
		e.show("…", "EDIT")
		return
	}
	e.show(calc.Display(v), "PREVIEW")
}

func (e *editor) submit(store bool) {
	if err := e.state.Submit(e.Text, store); err != nil {
		e.show(err.Error(), "ERROR")
		return
	}
	e.show(calc.Display(e.state.Ans), "RESULT")
}

func (e *editor) TypedKey(k *fyne.KeyEvent) {
	if k.Name == fyne.KeyEscape {
		e.clear()
		return
	}
	e.Entry.TypedKey(k)
}

func (e *editor) clear() {
	if e.SelectedText() != "" {
		e.Entry.TypedKey(&fyne.KeyEvent{Name: fyne.KeyBackspace})
	}
	e.SetText("")
	e.preview()
}

func (e *editor) TypedRune(r rune) {
	if r == '=' {
		e.submit(false)
		return
	}
	e.insert(string(r))
}

func (e *editor) TypedShortcut(s fyne.Shortcut) {
	switch cmd := s.(type) {
	case *desktop.CustomShortcut:
		if action := e.shortcuts[cmd.KeyName]; cmd.Modifier == fyne.KeyModifierControl && action != nil {
			action()
			return
		}
	case *fyne.ShortcutPaste:
		if !e.prepare(cmd.Clipboard.Content()) {
			return
		}
	}
	e.Entry.TypedShortcut(s)
}

func (e *editor) prepare(text string) bool {
	if text == "" {
		return false
	}
	base := utf8.RuneCountInString(e.Text) - utf8.RuneCountInString(e.SelectedText())
	fresh := e.state.Committed && e.SelectedText() == "" && e.CursorColumn == base
	prefix := ""
	if fresh {
		first, _ := utf8.DecodeRuneInString(text)
		prefix = calc.Prefix(first)
		base = len(prefix)
	}
	if base+utf8.RuneCountInString(text) > calc.MaxLength {
		e.show("Limit of 256 characters", "ERROR")
		return false
	}
	if fresh {
		e.SetText(prefix)
		e.Entry.TypedKey(&fyne.KeyEvent{Name: fyne.KeyEnd})
	}
	return true
}

func (e *editor) insert(text string) {
	if e.prepare(text) {
		for _, r := range text {
			e.Entry.TypedRune(r)
		}
	}
}

func (e *editor) function(name string) {
	if e.state.Committed {
		e.clear()
		e.insert(name + "(Ans)")
		return
	}
	if selection := e.SelectedText(); selection != "" {
		e.insert(name + "(" + selection + ")")
		return
	}
	if name == "inv" && strings.TrimSpace(e.Text) != "" {
		if _, err := e.state.Eval(e.Text); err == nil {
			e.TypedShortcut(&fyne.ShortcutSelectAll{})
			e.insert(name + "(" + e.Text + ")")
			return
		}
	}
	e.insert(name + "(")
}
