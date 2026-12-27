#load "Engine.fs"
open Engine

let near expected actual =
    if not (System.Double.IsFinite actual) || abs (actual - expected) > 1e-12 * max 1.0 (abs expected) then
        failwithf "Expected %.17g, got %.17g" expected actual

let check mode expr expected =
    match evaluate mode None expr with
    | Ok calc -> near expected calc.Value
    | Error reason -> failwithf "%s failed with %s" expr reason

for expr, expected in [
    "2+3*4", 14.; "(2+3)*4", 20.; "2^3^2", 512.; "-2^2", -4.
    "1e-3*1000", 1.; "1e−3×1000", 1.; "2^-3", 0.125; "-.5 + +1.5", 1.
    "3 × 4 ÷ 2 − 1", 5.; "sqrt(sqr(-4))", 4.; "inv(5)", 0.2
    "sin(30)", 0.5; "cos(60)", 0.5; "tan(45)", 1.; "asin(.5)", 30.
    "acos(0)", 90.; "atan(1)", 45.; "log10(1000)", 3.; "ln(e)", 1.
    "exp(0)", 1.; "0!", 1.; "5!", 120.; "fact(5)", 120.; "2^3!", 64.
] do check DEG expr expected
check RAD "cos(π)" -1.
check RAD "sin(pi/2)" 1.
check RAD "asin(.5)" (System.Math.PI / 6.)
check RAD "atan(1)" (System.Math.PI / 4.)
check RAD "acos(-1)" System.Math.PI

for expr in [
    "3x"; "3.."; "(2+3"; "4)"; "1.2.3"; "1+"; "1e-"; "."; "3 4"; "ans"; "e2"
    "1/0"; "inv(0)"; "0^-1"; "0^0"; "(-2)^.5"; "(-1)!"; "2.5!"; "171!"
    "sqrt(-1)"; "asin(1.1)"; "acos(-2)"; "ln(0)"; "log10(-1)"; "tan(-270)"
    "1e999"; "1e308*10/10"; "exp(710)"; "10^400"; "shell(2)"; "2\000"
    String.replicate 513 "1"; String.replicate 60 "-" + "1"; String.replicate 60 "1^" + "1"
    String.replicate 50 "(" + "1" + String.replicate 50 ")"
] do
    if Result.isOk (evaluate DEG None expr) then failwithf "Accepted %s" expr
if Result.isOk (evaluate RAD None "tan(3*pi/2)") then failwith "Accepted undefined tangent"
if format -0.0 <> "0" then failwith "Negative zero"
printfn "Engine checks passed"
