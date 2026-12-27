package main

import (
	"testing"

	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/driver/desktop"
	"fyne.io/fyne/v2/test"
)

func TestPanel(t *testing.T) {
	a := test.NewApp()
	defer a.Quit()
	a.Settings().SetTheme(palette("", 16))
	w := a.NewWindow("Transit")
	defer w.Close()
	p := newPanel(w)
	w.Resize(minimum)
	w.Show()
	test.LaidOutObjects(w.Content())
	for label, button := range p.keys {
		pos := a.Driver().AbsolutePositionForObject(button)
		size := button.Size()
		if size.Width < button.MinSize().Width || size.Height < button.MinSize().Height || pos.X+size.Width > minimum.Width || pos.Y+size.Height > minimum.Height {
			t.Errorf("key %s needs %v in %v", label, button.MinSize(), size)
		}
	}
	tap := func(labels ...string) {
		t.Helper()
		for _, label := range labels {
			test.Tap(p.keys[label])
			if w.Canvas().Focused() != p.entry {
				t.Fatalf("focus lost on %q", label)
			}
		}
	}
	check := func(value string) {
		t.Helper()
		if p.result.Text != value || p.status.Text != "RESULT" {
			t.Fatalf("%q = %q (%s), want %s", p.entry.Text, p.result.Text, p.status.Text, value)
		}
		if m := w.Content().MinSize(); m.Width > minimum.Width || m.Height > minimum.Height {
			t.Errorf("%s minimum %v exceeds %v", value, m, minimum)
		}
	}
	tap("−", "3", "MS", "CE", "MR", "x²", "=")
	check("9")
	expandedKeyHeight := p.keys["0"].Size().Height
	tap("Scientific", "MC")
	test.LaidOutObjects(w.Content())
	if p.keys["0"].Size().Height <= expandedKeyHeight {
		t.Error("keypad did not expand")
	}
	if p.entry.Text != "(-3)^2" || p.memory.Text != "Empty" {
		t.Fatal(p.entry.Text, p.memory.Text)
	}
	tap("RAD", "Scientific", "CE", "cos", "π", ")", "=")
	check("-1")
	tap("DEG", "CE", "asin", ".", "5", ")", "=")
	check("30")
	tap("CE", "1", "÷", "0", "=")
	if p.status.Text != "ERROR" {
		t.Fatal(p.status.Text)
	}
	tap("Backspace", "2", "=")
	check("0.5")
	ctrl := func(name fyne.KeyName) {
		p.entry.TypedShortcut(&desktop.CustomShortcut{KeyName: name, Modifier: fyne.KeyModifierControl})
	}
	test.Type(p.entry, "3")
	p.entry.TypedKey(&fyne.KeyEvent{Name: fyne.KeyEscape})
	test.Type(p.entry, "-3")
	ctrl(fyne.KeyM)
	p.entry.TypedKey(&fyne.KeyEvent{Name: fyne.KeyEscape})
	ctrl(fyne.KeyR)
	test.Type(p.entry, "^2=")
	check("9")
	ctrl(fyne.KeyK)
	if p.entry.Text != "(-3)^2" {
		t.Fatal(p.entry.Text)
	}
	p.entry.TypedKey(&fyne.KeyEvent{Name: fyne.KeyEscape})
	test.Type(p.entry, "-1.23456789012e+300")
	ctrl(fyne.KeyM)
	check("-1.23456789012e+300")
}
