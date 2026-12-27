module View

open Avalonia
open Avalonia.Controls
open Avalonia.FuncUI.DSL
open Avalonia.FuncUI.Types
open Avalonia.Layout
open Avalonia.Media
open Engine
open Model

type Action = Send of Message | Type of string | Backspace

let private science =
    [ "sin", "sin("; "cos", "cos("; "tan", "tan("
      "asin", "asin("; "acos", "acos("; "atan", "atan("
      "ln", "ln("; "log₁₀", "log10("; "exp", "exp("
      "x²", "sqr("; "√x", "sqrt("; "1/x", "inv("
      "π", "π"; "e", "e"; "x!", "!"
      "(", "("; ")", ")"; "xʸ", "^" ]

let private keypad =
    [ "Ans"; "Clear"; "⌫"; "÷"
      "7"; "8"; "9"; "×"
      "4"; "5"; "6"; "−"
      "1"; "2"; "3"; "+"
      "0"; "."; "=" ]

let private ink = "#F4F6FF"
let private subtle = "#B8C5DC"
let private mint = "#76E5C5"
let private lilac = "#CDC2FF"
let private alert = "#FFB5AA"
let background = "#141925"

let render state dispatch : IView =
    let key row column index (label:string) action (surface:string) (fg:string) size =
        Button.create [
            Button.row row
            Button.column column
            Button.columnSpan (if label = "=" then 2 else 1)
            Button.tabIndex index
            Button.content label
            Button.horizontalAlignment HorizontalAlignment.Stretch
            Button.verticalAlignment VerticalAlignment.Stretch
            Button.horizontalContentAlignment HorizontalAlignment.Center
            Button.verticalContentAlignment VerticalAlignment.Center
            Button.padding 0
            Button.margin 3
            Button.cornerRadius 7
            Button.fontSize size
            Button.fontWeight FontWeight.SemiBold
            Button.background surface
            Button.foreground fg
            Button.onClick (fun _ -> dispatch action)
        ]
    let angleButton column mode =
        let surface, fg = if state.Angle = mode then mint, background else "#2C354C", ink
        key 0 column (column - 1) (string mode) (Send (SetMode mode)) surface fg 14.
    let answer =
        state.Answer |> Option.map format |> Option.defaultValue "—"
    let stage, value, detail, color =
        match state.Status with
        | Empty -> "Ready", "0", "Enter to confirm   ·   Esc to clear", subtle
        | Problem reason -> "Check", "—", reason, alert
        | Preview calc -> "Preview", format calc.Value, calc.Step, lilac
        | Confirmed calc -> "Saved", format calc.Value, calc.Step, mint
    let section column (label:string) =
        TextBlock.create [
            TextBlock.row 2
            TextBlock.column column
            TextBlock.margin (4, 0)
            TextBlock.text label
            TextBlock.fontWeight FontWeight.SemiBold
            TextBlock.fontSize 13.
            TextBlock.foreground subtle
            TextBlock.verticalAlignment VerticalAlignment.Center
        ]
    Grid.create [
        Grid.margin (19, 12, 19, 17)
        Grid.columnDefinitions "3*,14,4*"
        Grid.rowDefinitions "44,164,36,*"
        Grid.children [
            Grid.create [
                Grid.columnSpan 3
                Grid.columnDefinitions "Auto,*,64,64"
                Grid.children [
                    TextBlock.create [
                        TextBlock.text "λ   Equation pad"
                        TextBlock.foreground mint
                        TextBlock.fontWeight FontWeight.SemiBold
                        TextBlock.fontSize 19.
                        TextBlock.margin (4, 0)
                        TextBlock.verticalAlignment VerticalAlignment.Center
                    ]
                    TextBlock.create [
                        TextBlock.column 1
                        TextBlock.name "answer"
                        TextBlock.text ("Ans   " + answer)
                        TextBlock.fontSize 14.
                        TextBlock.foreground subtle
                        TextBlock.horizontalAlignment HorizontalAlignment.Right
                        TextBlock.verticalAlignment VerticalAlignment.Center
                        TextBlock.margin (0, 0, 14, 0)
                    ]
                    angleButton 2 DEG
                    angleButton 3 RAD
                ]
            ]
            Border.create [
                Border.row 1
                Border.columnSpan 3
                Border.background "#0D111B"
                Border.cornerRadius 10
                Border.margin (3, 10, 3, 0)
                Border.padding (12, 10)
                Border.child (
                    Grid.create [
                        Grid.rowDefinitions "48,58,28"
                        Grid.children [
                            TextBox.create [
                                TextBox.tabIndex 0
                                TextBox.fontSize 23.
                                TextBox.textAlignment TextAlignment.Center
                                TextBox.verticalContentAlignment VerticalAlignment.Center
                                TextBox.placeHolderText "Type an expression"
                                TextBox.foreground ink
                            ]
                            TextBlock.create [
                                TextBlock.row 1
                                TextBlock.name "value"
                                TextBlock.text value
                                TextBlock.horizontalAlignment HorizontalAlignment.Center
                                TextBlock.verticalAlignment VerticalAlignment.Center
                                TextBlock.fontWeight FontWeight.SemiBold
                                TextBlock.fontSize 34.
                                TextBlock.foreground color
                            ]
                            TextBlock.create [
                                TextBlock.row 2
                                TextBlock.name "caption"
                                TextBlock.text (stage + "   ·   " + detail)
                                TextBlock.horizontalAlignment HorizontalAlignment.Center
                                TextBlock.verticalAlignment VerticalAlignment.Center
                                TextBlock.fontSize 14.
                                TextBlock.foreground color
                            ]
                        ]
                    ])
            ]
            section 0 "Scientific"
            section 2 "Calculation"
            Grid.create [
                Grid.row 3
                Grid.columnDefinitions "*,*,*"
                Grid.rowDefinitions "*,*,*,*,*,*"
                Grid.children [
                    for i, (label, text) in List.indexed science do
                        let surface, fg =
                            if i < 6 then "#312E48", lilac
                            elif i < 12 then "#282E42", ink
                            else "#213641", mint
                        key (i/3) (i%3) (3+i) label (Type text) surface fg 16.
                ]
            ]
            Grid.create [
                Grid.row 3
                Grid.column 2
                Grid.columnDefinitions "*,*,*,*"
                Grid.rowDefinitions "*,*,*,*,*"
                Grid.children [
                    for i, label in List.indexed keypad do
                        let action, surface, fg, size =
                            match label with
                            | "=" -> Send Confirm, mint, background, 26.
                            | "Clear" -> Send Clear, "#432F39", alert, 15.
                            | "⌫" -> Backspace, "#432F39", alert, 19.
                            | "Ans" -> Type label, "#213641", mint, 16.
                            | _ when i%4 = 3 -> Type label, "#383450", lilac, 25.
                            | _ -> Type label, "#303A50", ink, 22.
                        key (i/4) (i%4) (21+i) label action surface fg size
                ]
            ]
        ]
    ]
