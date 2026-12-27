package main

import (
	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/test"
	"strings"
	"testing"
)

func TestEdit(t *testing.T) {
	a := test.NewApp()
	defer a.Quit()
	var display, status string
	edit := newEditor(func(v, s string) { display, status = v, s })
	w := test.NewWindow(edit)
	defer w.Close()
	w.Canvas().Focus(edit)
	test.Type(edit, "1/3")
	edit.TypedKey(&fyne.KeyEvent{Name: fyne.KeyReturn})
	if display != "0.333333333333" || status != "RESULT" {
		t.Fatal(display, status)
	}
	test.Type(edit, "*3=")
	if display != "1" || edit.Text != "Ans*3" {
		t.Fatal(edit.Text, display)
	}
	test.Type(edit, "2/0=")
	if edit.Text != "2/0" || status != "ERROR" || edit.state.Ans != 1 {
		t.Fatal(edit.Text, status, edit.state)
	}
	edit.TypedKey(&fyne.KeyEvent{Name: fyne.KeyBackspace})
	test.Type(edit, "2=")
	if display != "1" || status != "RESULT" {
		t.Fatal(display, status)
	}
	edit.TypedShortcut(&fyne.ShortcutSelectAll{})
	edit.function("sqrt")
	if edit.Text != "sqrt(Ans)" {
		t.Fatal(edit.Text)
	}
	edit.TypedKey(&fyne.KeyEvent{Name: fyne.KeyEscape})
	test.Type(edit, "123")
	edit.TypedShortcut(&fyne.ShortcutSelectAll{})
	edit.function("inv")
	if edit.Text != "inv(123)" {
		t.Fatal(edit.Text)
	}
	edit.TypedKey(&fyne.KeyEvent{Name: fyne.KeyEscape})
	a.Clipboard().SetContent(strings.Repeat("9", 257))
	edit.TypedShortcut(&fyne.ShortcutPaste{Clipboard: a.Clipboard()})
	if edit.Text != "" || status != "ERROR" {
		t.Fatal(edit.Text, status)
	}
}
