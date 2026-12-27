package main

import (
	"image/color"

	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/canvas"
	"fyne.io/fyne/v2/container"
	"fyne.io/fyne/v2/layout"
	"fyne.io/fyne/v2/theme"
	"fyne.io/fyne/v2/widget"

	"museum.local/field/internal/calc"
)

var minimum = fyne.NewSize(464, 692)

type panel struct {
	window         fyne.Window
	entry          *editor
	result, status *canvas.Text
	memory         *widget.Label
	keys           map[string]*widget.Button
}

func (p *panel) key(label string, action func()) *widget.Button {
	key := widget.NewButton(label, func() {
		action()
		p.window.Canvas().Focus(p.entry)
	})
	p.keys[label] = key
	return key
}

func (p *panel) display() fyne.CanvasObject {
	back := canvas.NewRectangle(rgb(0x0b3335))
	back.CornerRadius = 12
	back.SetMinSize(fyne.NewSize(0, 72))
	p.status = canvas.NewText("", rgb(0x8dd6c9))
	p.status.TextSize = 12
	p.status.TextStyle = fyne.TextStyle{Bold: true}
	p.result = canvas.NewText("", rgb(0xf0fffa))
	p.result.Alignment = fyne.TextAlignTrailing
	p.result.TextStyle = fyne.TextStyle{Monospace: true}
	p.entry = newEditor(func(value, status string) {
		p.status.Text = status
		p.result.Text = value
		p.result.TextSize = 38
		p.result.Color = rgb(0xf0fffa)
		if status == "ERROR" {
			p.result.Color = rgb(0xffc29a)
			p.result.TextSize = 19
		}
		for p.result.MinSize().Width > 300 && p.result.TextSize > 16 {
			p.result.TextSize -= 1
		}
		p.status.Refresh()
		p.result.Refresh()
	})
	line := container.NewBorder(nil, nil, p.status, nil, p.result)
	output := container.NewStack(back, container.New(layout.NewCustomPaddedLayout(0, 0, 16, 16), line))
	clear := container.NewThemeOverride(p.key("CE", p.entry.clear), palette("clear", 19))
	erase := p.key("Backspace", func() { p.entry.TypedKey(&fyne.KeyEvent{Name: fyne.KeyBackspace}) })
	erase.SetText("")
	erase.SetIcon(theme.NavigateBackIcon())
	input := container.NewBorder(nil, nil, nil, container.NewHBox(clear, erase), container.NewThemeOverride(p.entry, palette("", 19)))
	return container.NewVBox(input, output)
}

func (p *panel) science() fyne.CanvasObject {
	grid := container.NewGridWithColumns(5)
	for _, key := range []struct{ label, call, insert string }{
		{"sin", "sin", ""}, {"cos", "cos", ""}, {"tan", "tan", ""}, {"π", "", "π"}, {"e", "", "e"},
		{"asin", "asin", ""}, {"acos", "acos", ""}, {"atan", "atan", ""}, {"ln", "ln", ""}, {"log₁₀", "log10", ""},
		{"x²", "", "^2"}, {"√x", "sqrt", ""}, {"1/x", "inv", ""}, {"x!", "", "!"}, {"exp", "exp", ""},
	} {
		grid.Add(p.key(key.label, func() {
			if key.call != "" {
				p.entry.function(key.call)
			} else {
				p.entry.insert(key.insert)
			}
		}))
	}
	return container.NewThemeOverride(grid, palette("science", 17))
}

func (p *panel) keypad() fyne.CanvasObject {
	grid := container.NewGridWithColumns(4)
	for i, label := range []string{
		"(", ")", "xʸ", "÷",
		"7", "8", "9", "×",
		"4", "5", "6", "−",
		"1", "2", "3", "+",
		"Ans", "0", ".", "=",
	} {
		b := p.key(label, func() {
			switch label {
			case "=":
				p.entry.submit(false)
			case "xʸ":
				p.entry.insert("^")
			default:
				p.entry.insert(label)
			}
		})
		group := "number"
		size := float32(22)
		switch {
		case label == "=":
			b.Importance = widget.HighImportance
		case i%4 == 3:
			group = "operators"
		case i < 3 || label == "Ans":
			group = "science"
			size = 18
		}
		grid.Add(container.NewThemeOverride(b, palette(group, size)))
	}
	return grid
}

func (p *panel) header(science fyne.CanvasObject) fyne.CanvasObject {
	title := widget.NewLabelWithStyle("Transit", fyne.TextAlignLeading, fyne.TextStyle{Bold: true})
	title.SizeName = theme.SizeNameHeadingText
	degree := p.key("DEG", func() { p.angle(false) })
	degree.Importance = widget.HighImportance
	radian := p.key("RAD", func() { p.angle(true) })
	flip := p.key("Scientific", func() {
		b := p.keys["Scientific"]
		if science.Visible() {
			science.Hide()
			b.SetIcon(theme.MenuDropDownIcon())
		} else {
			science.Show()
			b.SetIcon(theme.MenuDropUpIcon())
		}
		p.window.Content().Refresh()
	})
	flip.SetIcon(theme.MenuDropUpIcon())
	flip.IconPlacement = widget.ButtonIconTrailingText
	return container.NewHBox(title, layout.NewSpacer(), degree, radian, flip)
}

func (p *panel) angle(rad bool) {
	if rad == p.entry.state.Radians {
		return
	}
	p.entry.state.Radians = rad
	for _, label := range []string{"DEG", "RAD"} {
		b := p.keys[label]
		b.Importance = widget.MediumImportance
		if (label == "RAD") == rad {
			b.Importance = widget.HighImportance
		}
		b.Refresh()
	}
	p.entry.preview()
}

func (p *panel) strip() fyne.CanvasObject {
	p.memory = widget.NewLabel("Empty")
	p.memory.Selectable = true
	save := p.key("MS", func() { p.entry.submit(true); p.updateMemory() })
	recall := p.key("MR", func() { p.entry.insert(p.entry.state.Recall()) })
	clear := p.key("MC", func() { p.entry.state.Forget(); p.updateMemory() })
	p.updateMemory()
	caption := widget.NewLabelWithStyle("Memory", fyne.TextAlignLeading, fyne.TextStyle{Bold: true})
	row := container.NewBorder(nil, nil, caption, container.NewGridWithColumns(3, save, recall, clear), p.memory)
	return container.NewVBox(widget.NewSeparator(), row)
}

func (p *panel) updateMemory() {
	state := p.entry.state
	if state.Stored {
		p.memory.SetText(calc.Display(state.Memory))
		p.keys["MR"].Enable()
		p.keys["MC"].Enable()
	} else {
		p.memory.SetText("Empty")
		p.keys["MR"].Disable()
		p.keys["MC"].Disable()
	}
}

func newPanel(w fyne.Window) *panel {
	p := &panel{window: w, keys: make(map[string]*widget.Button)}
	display := p.display()
	science := p.science()
	top := container.NewVBox(p.header(science), display, science)
	body := container.NewBorder(top, p.strip(), nil, nil, p.keypad())
	bounds := canvas.NewRectangle(color.Transparent)
	bounds.SetMinSize(minimum)
	w.SetPadded(false)
	w.SetContent(container.NewStack(bounds, container.NewPadded(container.NewPadded(body))))
	p.entry.shortcuts = map[fyne.KeyName]func(){
		fyne.KeyM: p.keys["MS"].OnTapped, fyne.KeyR: p.keys["MR"].OnTapped,
		fyne.KeyK: p.keys["MC"].OnTapped, fyne.KeyF: p.keys["Scientific"].OnTapped,
		fyne.KeyD: func() { p.angle(!p.entry.state.Radians) }, fyne.KeyQ: w.Close,
	}
	w.Canvas().Focus(p.entry)
	return p
}
