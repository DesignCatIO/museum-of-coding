package main

import (
	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/app"
)

func main() {
	a := app.NewWithID("org.museum.transit")
	a.Settings().SetTheme(palette("", 16))
	w := a.NewWindow("Transit · Field calculator")
	newPanel(w)
	w.Resize(fyne.NewSize(490, 720))
	w.ShowAndRun()
}
