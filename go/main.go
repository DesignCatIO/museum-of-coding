package main

import (
	"fyne.io/fyne/v2"
	"fyne.io/fyne/v2/app"
)

func main() {
	a := app.NewWithID("org.museum.transit")
	w := a.NewWindow("Transit · Field calculator")
	w.Resize(fyne.NewSize(484, 700))
	w.ShowAndRun()
}
