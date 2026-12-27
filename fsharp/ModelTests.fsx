#load "Engine.fs"
#load "Model.fs"
open Engine
open Model

let send message state = update message state |> fst
let append text state = send (Insert(text, state.Expression.Length, state.Expression.Length)) state
let require condition label = if not condition then failwith label
let checkPreview expected state =
    match state.Status with
    | Preview calc -> require (abs(calc.Value - expected) < 1e-12) state.Expression
    | status -> failwithf "Expected preview, saw %A" status

let five = initial |> send (Edit "2+3") |> send Confirm
require (five.Answer = Some 5.) "Commit"
let degrees = five |> append "s" |> append "in(30)"
checkPreview 0.5 degrees
let radians = degrees |> send (SetMode RAD)
checkPreview (sin 30.) radians
let back = radians |> send (SetMode DEG)
checkPreview 0.5 back
for state in [degrees; radians; back] do
    require (state.Answer = five.Answer && state.Expression = "sin(30)") "Mode switch changed answer or text"
let confirmed = send Confirm back
require (abs(confirmed.Answer.Value - 0.5) < 1e-12) "Confirm preview"
require ((send (SetMode RAD) confirmed).Answer = confirmed.Answer) "Mode after confirm"

for expr in ["sin("; "1/0"; "ln(-1)"; "exp(710)"] do
    let invalid = five |> send (Edit expr) |> send Confirm
    match invalid.Status with
    | Problem _ -> require (invalid.Expression = expr && invalid.Answer = five.Answer) expr
    | _ -> failwithf "Invalid input accepted %s" expr
    invalid |> send Clear |> append "Ans+2" |> checkPreview 7.

five |> append "7" |> checkPreview 7.
five |> append "*" |> append "4" |> checkPreview 20.
let third = initial |> send (Edit "1/3") |> send Confirm
require (third.Answer = Some (1. / 3.)) "Lost precision"
let one = third |> append "×" |> append "3" |> send Confirm
require (one.Answer = Some 1. && send Confirm one = one) "Repeated confirmation"
let replaced, caret = update (Insert("8", 1, 0)) five
require (replaced.Expression = "8+3" && caret = Some 1) "Edit reversed selection"
let middle, cursor = update (Insert("0", 1, 1)) replaced
require (middle.Expression = "80+3" && cursor = Some 2) "Insert at caret"
printfn "State checks passed"
