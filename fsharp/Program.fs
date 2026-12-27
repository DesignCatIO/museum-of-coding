module Program

open Avalonia
open Avalonia.Controls
open Avalonia.Controls.ApplicationLifetimes
open Avalonia.FuncUI.Hosts
open Avalonia.Input
open Avalonia.Interactivity
open Avalonia.Themes.Fluent
open Avalonia.VisualTree
open Model
open View

type Pad() as window =
    inherit HostWindow(Title="Lambda · Equation pad", Width=690, Height=620, MinWidth=600, MinHeight=560)

    let mutable state = initial
    let editor () = window.GetVisualDescendants() |> Seq.pick (function :? TextBox as e -> Some e | _ -> None)

    let rec draw () =
        (window :> IViewHost).Update(Some (render state dispatch))
    and dispatch action =
        let box = editor()
        let a, b = box.SelectionStart, box.SelectionEnd
        let message =
            match action with
            | Send msg -> msg
            | Type text -> Insert(text, a, b)
            | Backspace when a = b -> Insert("", max 0 (a - 1), b)
            | Backspace -> Insert("", a, b)
        let next, caret = update message state
        state <- next
        match caret with
        | Some pos ->
            if box.Text <> state.Expression then box.Text <- state.Expression
            box.CaretIndex <- pos
            box.SelectionStart <- pos
            box.SelectionEnd <- pos
        | None -> ()
        draw()
        box.Focus() |> ignore

    do
        window.Background <- Media.Brush.Parse(background)
        draw()
        window.Opened.Add(fun _ ->
            let box = editor()
            box.TextChanging.Add(fun _ ->
                let text = Option.ofObj box.Text |> Option.defaultValue ""
                if text <> state.Expression then dispatch (Send (Edit text)))
            box.AddHandler(InputElement.TextInputEvent, (fun _ e ->
                match state.Status with
                | Confirmed _ when box.SelectionStart = state.Expression.Length && box.SelectionEnd = box.SelectionStart ->
                    e.Handled <- true
                    dispatch (Type e.Text)
                | _ -> ()), RoutingStrategies.Tunnel)
            box.KeyDown.Add(fun e ->
                if e.Key = Key.Enter then
                    e.Handled <- true
                    dispatch (Send Confirm))
            box.Focus() |> ignore)
        window.KeyDown.Add(fun e ->
            if e.Key = Key.Q && e.KeyModifiers = KeyModifiers.Control then
                e.Handled <- true
                window.Close()
            elif e.Key = Key.Escape then
                e.Handled <- true
                dispatch (Send Clear))

type App() =
    inherit Application()
    override app.Initialize() =
        app.Styles.Add(FluentTheme())
        app.RequestedThemeVariant <- Styling.ThemeVariant.Dark
    override app.OnFrameworkInitializationCompleted() =
        let desktop = app.ApplicationLifetime :?> IClassicDesktopStyleApplicationLifetime
        desktop.MainWindow <- Pad()

[<EntryPoint>]
let main args =
    AppBuilder.Configure<App>().UseX11().UseSkia().UseHarfBuzz().StartWithClassicDesktopLifetime(args)
