package main

import (
	"image/color"

	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/theme"
)

// Keep Fyne's typography, icons and feedback states. Change the surfaces
// and type scale to separate primary keys from the scientific keypad.
type fieldTheme struct {
	fyne.Theme
	text  float32
	group string
}

func palette(group string, size float32) fyne.Theme {
	return fieldTheme{theme.DefaultTheme(), size, group}
}

func (t fieldTheme) Size(n fyne.ThemeSizeName) float32 {
	switch n {
	case theme.SizeNameText:
		return t.text
	case theme.SizeNamePadding:
		return 7
	case theme.SizeNameInnerPadding:
		return 9
	case theme.SizeNameButtonRadius, theme.SizeNameInputRadius:
		return 9
	}
	return t.Theme.Size(n)
}

func rgb(v uint32) color.Color {
	return color.NRGBA{R: uint8(v >> 16), G: uint8(v >> 8), B: uint8(v), A: 255}
}

func (t fieldTheme) Color(n fyne.ThemeColorName, v fyne.ThemeVariant) color.Color {
	pair := func(day, night uint32) color.Color {
		if v == theme.VariantDark {
			return rgb(night)
		}
		return rgb(day)
	}
	switch n {
	case theme.ColorNameBackground:
		return pair(0xeaf0ef, 0x102124)
	case theme.ColorNameForeground:
		switch t.group {
		case "operators":
			return pair(0x035950, 0xa6f3de)
		case "clear":
			return pair(0x963e0f, 0xffc797)
		case "science":
			return pair(0x304e57, 0xd0e6ec)
		}
		return pair(0x122e33, 0xeaf8f6)
	case theme.ColorNameButton:
		switch t.group {
		case "operators":
			return pair(0xbfe4dc, 0x23554f)
		case "clear":
			return pair(0xffe0c8, 0x653a22)
		case "number":
			return pair(0xffffff, 0x304449)
		}
		return pair(0xd6e3e4, 0x20363b)
	case theme.ColorNamePrimary:
		return pair(0x006b5e, 0x69e2c7)
	case theme.ColorNameForegroundOnPrimary:
		return pair(0xffffff, 0x053029)
	case theme.ColorNameInputBackground:
		return pair(0xffffff, 0x172e32)
	}
	return t.Theme.Color(n, v)
}
