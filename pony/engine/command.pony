primitive Add
primitive Subtract
primitive Multiply
primitive Divide
primitive Power
type Binary is (Add | Subtract | Multiply | Divide | Power)

primitive Square
primitive Root
primitive Reciprocal
primitive Factorial
primitive Ln
primitive Log10
primitive Exp
primitive Sin
primitive Cos
primitive Tan
primitive Asin
primitive Acos
primitive Atan
type Unary is (Square | Root | Reciprocal | Factorial | Ln | Log10 | Exp |
  Sin | Cos | Tan | Asin | Acos | Atan)

primitive Pi
primitive Euler
primitive Equals
primitive Sign
primitive Dot
primitive Back
primitive ClearEntry
primitive Clear
primitive Degrees
primitive Radians
type Command is (U8 | Dot | Back | Sign | ClearEntry | Clear | Pi | Euler |
  Degrees | Radians | Binary | Unary | Equals)

primitive Label
  fun apply(c: Command): String =>
    match \exhaustive\ c
    | let digit: U8 => digit.string()
    | Dot => "."
    | Back => "⌫"
    | Sign => "±"
    | Clear => "AC"
    | ClearEntry => "CE"
    | Equals => "="
    | Add => "+"
    | Subtract => "−"
    | Multiply => "×"
    | Divide => "÷"
    | Power => "xʸ"
    | Pi => "π"
    | Euler => "e"
    | Degrees => "DEG"
    | Radians => "RAD"
    | Square => "x²"
    | Root => "√x"
    | Reciprocal => "1/x"
    | Factorial => "n!"
    | Ln => "ln"
    | Log10 => "log"
    | Exp => "eˣ"
    | Sin => "sin"
    | Cos => "cos"
    | Tan => "tan"
    | Asin => "asin"
    | Acos => "acos"
    | Atan => "atan"
    end
