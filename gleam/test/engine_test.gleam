import engine.{Degrees, Radians}
import gleam/float
import gleam/list
import gleam/string

pub fn grammar_test() {
  list.each(
    [
      #("2+3*4", 14.0),
      #("(2+3)*4", 20.0),
      #("2^3^2", 512.0),
      #("-2^2", -4.0),
      #("1e-3*1000", 1.0),
      #("2^-2", 0.25),
      #("-.5 + +1.", 0.5),
      #("1.2E+2 ÷ 3 × 4 − 5", 155.0),
      #("0!", 1.0),
      #("5!", 120.0),
      #("sq(inv(2))", 0.25),
      #("sqrt(Ans)", 3.0),
      #("(-2)^3", -8.0),
      #("3!^2", 36.0),
    ],
    fn(example) {
      let #(source, expected) = example
      assert engine.evaluate(source, Degrees, 9.0) == Ok(expected)
    },
  )
}

pub fn angles_test() {
  list.each(
    [
      #("sin(30)", Degrees, 0.5),
      #("cos(π)", Radians, -1.0),
      #("asin(0.5)", Degrees, 30.0),
      #("log10(1000)", Degrees, 3.0),
      #("ln(e)", Radians, 1.0),
      #("acos(0)", Degrees, 90.0),
      #("atan(tan(pi/4))", Radians, 0.7853981633974483),
      #("exp(ln(10))", Degrees, 10.0),
    ],
    fn(example) {
      let #(source, mode, expected) = example
      let assert Ok(value) = engine.evaluate(source, mode, 0.0)
      assert float.absolute_value(value -. expected) <. 1.0e-10
    },
  )
}

pub fn rejection_test() {
  list.each(
    [
      "",
      "2.3.4",
      "2+",
      "()",
      "(2",
      "3)",
      "3abc",
      "2 3",
      "2pi",
      "2e-",
      ".",
      ".e3",
      "system(2)",
      "4/0",
      "4/(-0)",
      "sqrt(-1)",
      "(-3)!",
      "1.1!",
      "171!",
      "inv(0)",
      "log(0)",
      "ln(-1)",
      "acos(2)",
      "asin(-2)",
      "tan(-270)",
      "tan(90)",
      "0^-1",
      "(-1)^.5",
      "1e999",
      "exp(1000)",
      "10^500",
      "1e300*1e300",
      string.repeat("1", 257),
      string.repeat("(", 33) <> "1" <> string.repeat(")", 33),
    ],
    fn(source) {
      let assert Error(_) = engine.evaluate(source, Degrees, 0.0)
    },
  )
  let assert Error(_) = engine.evaluate("tan(π/2)", Radians, 0.0)
}

pub fn display_test() {
  assert engine.display(-0.0) == "0"
  assert engine.display(1200.0) == "1200"
  assert engine.display(-0.25) == "-0.25"
  assert engine.display(1.0 /. 3.0) == "0.333333333333"
  assert engine.display(1.24e120) == "1.24e120"
  assert engine.display(1.0e-7) == "1e-7"
}
