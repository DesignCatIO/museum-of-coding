import gleam/float
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import plushie/platform

pub type Angle {
  Degrees
  Radians
}

type Context {
  Context(angle: Angle, ans: Float)
}

type Input =
  List(String)

type Parsed =
  Result(#(Float, Input), String)

pub const limit = 256

const pi = 3.141592653589793

const overflow = "Number outside floating-point range"

pub fn evaluate(
  source: String,
  angle: Angle,
  ans: Float,
) -> Result(Float, String) {
  case
    string.code_unit_size(source) > limit * 4 || string.length(source) > limit
  {
    True -> Error("Limit is 256 characters")
    False -> {
      let chars =
        source
        |> string.lowercase
        |> string.replace("−", "-")
        |> string.replace("×", "*")
        |> string.replace("÷", "/")
        |> string.to_graphemes
      // BEAM raises badarith on numeric overflow. Keep that exception
      // inside the calculation, away from the UI process.
      case platform.try_call(fn() { parse(chars, 0, 0, Context(angle, ans)) }) {
        Error(_) -> Error(overflow)
        Ok(Error(reason)) -> Error(reason)
        Ok(Ok(#(value, []))) -> Ok(value)
        Ok(Ok(#(_, [")", ..]))) -> Error("Unexpected closing parenthesis")
        Ok(Ok(_)) -> Error("Expected an operator")
      }
    }
  }
}

fn skip(chars: Input) -> Input {
  case chars {
    [c, ..rest] if c == " " || c == "\t" || c == "\n" || c == "\r" -> skip(rest)
    _ -> chars
  }
}

// Binding powers: sum 1, product 2, prefix signs 3, power 4, postfix 5.
fn parse(chars: Input, minimum: Int, depth: Int, ctx: Context) -> Parsed {
  case depth > 32 {
    True -> Error("Nesting limit is 32")
    False -> {
      use #(lhs, rest) <- result.try(prefix(skip(chars), depth, ctx))
      tail(lhs, skip(rest), minimum, depth, ctx)
    }
  }
}

fn tail(
  lhs: Float,
  chars: Input,
  minimum: Int,
  depth: Int,
  ctx: Context,
) -> Parsed {
  case chars {
    ["!", ..rest] -> {
      use value <- result.try(factorial(lhs))
      tail(value, skip(rest), minimum, depth, ctx)
    }
    [op, ..rest] -> {
      let binding = case op {
        "+" | "-" -> 1
        "*" | "/" -> 2
        "^" -> 4
        _ -> -1
      }
      case binding < minimum {
        True -> Ok(#(lhs, chars))
        False -> {
          let next = case op {
            "^" -> binding
            _ -> binding + 1
          }
          use #(rhs, rest) <- result.try(parse(rest, next, depth + 1, ctx))
          use value <- result.try(binary(op, lhs, rhs))
          tail(value, rest, minimum, depth, ctx)
        }
      }
    }
    [] -> Ok(#(lhs, []))
  }
}

fn prefix(chars: Input, depth: Int, ctx: Context) -> Parsed {
  case chars {
    [sign, ..rest] if sign == "+" || sign == "-" -> {
      use #(value, rest) <- result.try(parse(rest, 3, depth + 1, ctx))
      Ok(#(
        case sign {
          "-" -> float.negate(value)
          _ -> value
        },
        rest,
      ))
    }
    ["(", ..rest] -> group(rest, depth, ctx)
    ["π", ..rest] -> Ok(#(pi, rest))
    [first, ..] ->
      case digit(first) || first == "." {
        True -> number(chars)
        False -> {
          let #(name, rest) =
            list.split_while(chars, fn(c) {
              string.contains("abcdefghijklmnopqrstuvwxyz", c) || digit(c)
            })
          case string.concat(name), skip(rest) {
            "pi", _ -> Ok(#(pi, rest))
            "e", _ -> Ok(#(float.exponential(1.0), rest))
            "ans", _ -> Ok(#(ctx.ans, rest))
            "", _ -> Error("Expected a number or function")
            name, ["(", ..rest] -> {
              use #(argument, rest) <- result.try(group(rest, depth, ctx))
              use value <- result.try(apply(name, argument, ctx.angle))
              Ok(#(value, rest))
            }
            _, _ -> Error("Unknown name or missing (")
          }
        }
      }
    [] -> Error("Expected a number or function")
  }
}

fn group(chars: Input, depth: Int, ctx: Context) -> Parsed {
  use #(value, rest) <- result.try(parse(chars, 0, depth + 1, ctx))
  case rest {
    [")", ..rest] -> Ok(#(value, rest))
    _ -> Error("Expected closing parenthesis")
  }
}

fn digit(char: String) -> Bool {
  string.contains("0123456789", char)
}

fn number(chars: Input) -> Parsed {
  let #(whole, rest) = list.split_while(chars, digit)
  let #(fraction, rest) = case rest {
    [".", ..rest] -> list.split_while(rest, digit)
    _ -> #([], rest)
  }
  let #(exponent, rest) = case rest {
    ["e", ..rest] -> {
      let #(sign, rest) = case rest {
        [sign, ..rest] if sign == "+" || sign == "-" -> #(sign, rest)
        _ -> #("", rest)
      }
      let #(digits, rest) = list.split_while(rest, digit)
      #("e" <> sign <> string.concat(digits), rest)
    }
    _ -> #("", rest)
  }
  case whole, fraction, exponent {
    [], [], _ -> Error("Decimal needs a digit")
    _, _, "e" | _, _, "e+" | _, _, "e-" -> Error("Exponent needs a digit")
    _, _, _ -> {
      let literal =
        "0"
        <> string.concat(whole)
        <> "."
        <> string.concat(fraction)
        <> "0"
        <> exponent
      case float.parse(literal) {
        Ok(value) -> Ok(#(value, rest))
        Error(_) -> Error(overflow)
      }
    }
  }
}

fn binary(op: String, x: Float, y: Float) -> Result(Float, String) {
  case op {
    "+" -> Ok(x +. y)
    "-" -> Ok(x -. y)
    "*" -> Ok(x *. y)
    "/" if y <=. 0.0 && y >=. 0.0 -> Error("Cannot divide by zero")
    "/" -> Ok(x /. y)
    "^" if x <=. 0.0 && x >=. 0.0 && y <=. 0.0 ->
      Error("Undefined power of zero")
    "^" ->
      case x <. 0.0 && float.floor(y) != y {
        True -> Error("Power has no real result")
        False -> Ok(pow(x, y))
      }
    _ -> Error("Unknown operator")
  }
}

fn factorial(x: Float) -> Result(Float, String) {
  case x >=. 0.0 && x <=. 170.0 && float.floor(x) == x {
    True -> Ok(product(x, 1.0))
    False -> Error("Factorial needs an integer from 0 to 170")
  }
}

fn product(x: Float, acc: Float) -> Float {
  case x {
    _ if x <=. 0.0 -> acc
    _ -> product(x -. 1.0, x *. acc)
  }
}

fn apply(name: String, x: Float, angle: Angle) -> Result(Float, String) {
  let unit = case angle {
    Degrees -> pi /. 180.0
    Radians -> 1.0
  }
  case name {
    "sqrt" ->
      float.square_root(x)
      |> result.map_error(fn(_) { "Square root needs a nonnegative value" })
    "sq" -> Ok(x *. x)
    "inv" -> binary("/", 1.0, x)
    "fact" -> factorial(x)
    "log" | "log10" | "ln" if x <=. 0.0 ->
      Error("Logarithms need a positive value")
    "log" | "log10" -> Ok(log10(x))
    "ln" ->
      float.logarithm(x) |> result.map_error(fn(_) { "Invalid logarithm" })
    "exp" -> Ok(float.exponential(x))
    "sin" | "cos" | "tan" if x >. 1.0e10 || x <. -1.0e10 ->
      Error("Angle too large")
    "sin" -> Ok(sin(x *. unit))
    "cos" -> Ok(cos(x *. unit))
    "tan" -> {
      let turns = x /. { pi /. 2.0 /. unit }
      let nearest = float.round(turns)
      case
        nearest % 2 != 0
        && float.absolute_value(turns -. int.to_float(nearest)) <. 1.0e-12
      {
        True -> Error("Tangent undefined at this angle")
        False -> Ok(tan(x *. unit))
      }
    }
    "asin" | "acos" if x <. -1.0 || x >. 1.0 ->
      Error("Argument must be between −1 and 1")
    "asin" -> Ok(asin(x) /. unit)
    "acos" -> Ok(acos(x) /. unit)
    "atan" -> Ok(atan(x) /. unit)
    _ -> Error("Unknown function")
  }
}

@external(erlang, "math", "pow")
fn pow(x: Float, y: Float) -> Float

@external(erlang, "math", "log10")
fn log10(x: Float) -> Float

@external(erlang, "math", "sin")
fn sin(x: Float) -> Float

@external(erlang, "math", "cos")
fn cos(x: Float) -> Float

@external(erlang, "math", "tan")
fn tan(x: Float) -> Float

@external(erlang, "math", "asin")
fn asin(x: Float) -> Float

@external(erlang, "math", "acos")
fn acos(x: Float) -> Float

@external(erlang, "math", "atan")
fn atan(x: Float) -> Float

// Erlang's scientific option rounds directly from the binary64 value,
// including at the upper and lower boundaries of the exponent range.
type Format {
  Scientific(Int)
}

@external(erlang, "erlang", "float_to_binary")
fn format(value: Float, opts: List(Format)) -> String

pub fn display(value: Float) -> String {
  case value {
    _ if value <=. 0.0 && value >=. 0.0 -> "0"
    _ if value <. 0.0 -> "-" <> display(float.negate(value))
    _ -> {
      let assert Ok(#(mantissa, e)) =
        string.split_once(format(value, [Scientific(11)]), "e")
      let assert Ok(exponent) = int.parse(e)
      case exponent {
        n if n < -5 || n >= 12 ->
          trim_decimal(mantissa) <> "e" <> int.to_string(n)
        n if n < 0 ->
          trim_decimal(
            "0."
            <> string.repeat("0", -n - 1)
            <> string.replace(mantissa, ".", ""),
          )
        n -> {
          let digits = string.replace(mantissa, ".", "")
          trim_decimal(
            string.slice(digits, 0, n + 1)
            <> "."
            <> string.drop_start(digits, n + 1),
          )
        }
      }
    }
  }
}

fn trim_decimal(s: String) -> String {
  case string.ends_with(s, "0"), string.ends_with(s, ".") {
    True, _ -> trim_decimal(string.drop_end(s, 1))
    _, True -> string.drop_end(s, 1)
    _, _ -> s
  }
}
