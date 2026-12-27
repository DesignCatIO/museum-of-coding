// Loaded by test-gui.sh on the private display. Observe the actual published
// window after each xdotool action without adding testing hooks to the app.
#I "bin/pad"
#r "Avalonia.Base.dll"
#r "Avalonia.Controls.dll"
#r "Avalonia.X11.dll"
#r "Avalonia.Skia.dll"
#r "Avalonia.HarfBuzz.dll"
#r "Avalonia.FuncUI.dll"
#r "Pad.dll"

open Avalonia
open Avalonia.Controls
open Avalonia.Controls.ApplicationLifetimes
open Avalonia.Input
open Avalonia.VisualTree

let require condition description = if not condition then failwith description
let inspect (window: Window) =
    let descendants = window.GetVisualDescendants() |> Seq.toList
    let box = descendants |> Seq.choose (function :? TextBox as b -> Some b | _ -> None) |> Seq.exactlyOne
    let buttons =
        descendants |> Seq.choose (function
            | :? Button as b when (b.Content :? string) -> Some b
            | _ -> None) |> Seq.sortBy (fun b -> b.TabIndex) |> Seq.toList
    let labels =
        "DEG RAD sin cos tan asin acos atan ln log₁₀ exp x² √x 1/x π e x! ( ) xʸ Ans Clear ⌫ ÷ 7 8 9 × 4 5 6 − 1 2 3 + 0 . =".Split(' ')
    require (buttons.Length = labels.Length) (sprintf "Button count %d" buttons.Length)
    let bounds (control: Control) =
        let point = control.TranslatePoint(Point(), window).Value
        let size = control.Bounds.Size
        require (point.X >= 0. && point.Y >= 0. && point.X + size.Width <= window.Bounds.Width + 1.
                 && point.Y + size.Height <= window.Bounds.Height + 1.) "Outside window"
        Rect(point, size)
    for i, button in List.indexed buttons do
        let rect = bounds button
        let label = labels[i]
        require (string button.Content = label && button.Focusable && button.IsEffectivelyVisible) label
        require (rect.Width >= 50. && rect.Height >= 35.) (sprintf "Small key %s %O" label rect)
        for earlier in List.take i buttons do
            require (not (rect.Intersects(bounds earlier))) ("Overlap " + label)
    require ((bounds box).Width > 500.) "Expression too narrow"
    let text name =
        descendants |> Seq.pick (function
            | :? TextBlock as t when t.Name = name ->
                let rect = bounds t
                require (rect.Width + 1. >= t.TextLayout.Width && rect.Height + 1. >= t.TextLayout.Height) name
                Some t.Text
            | _ -> None)
    let focus = if box.IsFocused then "entry" else string (buttons |> List.find _.IsFocused).Content
    let angle = if string buttons[0].Background = "#ff76e5c5" then "DEG" else "RAD"
    printfn "%dx%d|%s|%s|%s|%s|%s|%s" (int window.Bounds.Width) (int window.Bounds.Height)
        focus angle box.Text (text "value") (text "answer") (text "caption")

type TestApp() =
    inherit Program.App()
    override app.OnFrameworkInitializationCompleted() =
        base.OnFrameworkInitializationCompleted()
        let desktop = app.ApplicationLifetime :?> IClassicDesktopStyleApplicationLifetime
        let window = desktop.MainWindow
        window.KeyDown.Add(fun e -> if e.Key = Key.F12 then inspect window)

require (System.Environment.GetEnvironmentVariable("FSHARP_GUI_TEST") = "private") "Use test-gui.sh"
AppBuilder.Configure<TestApp>().UseX11().UseSkia().UseHarfBuzz().StartWithClassicDesktopLifetime([||]) |> exit
