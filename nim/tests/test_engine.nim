import std/[math, strutils, unittest]
import ../src/engine

template near(actual, expected: float) =
  check abs(actual - expected) <= 1e-12 * max(1.0, abs(expected))

suite "algebra":
  test "operator binding":
    check evaluate("2+3*4") == 14
    check evaluate("(2+3)*4") == 20
    check evaluate("2^3^2") == 512
    check evaluate("-2^2") == -4
    check evaluate("(-2)^2") == 4
    check evaluate("2^-2") == 0.25
    check evaluate("1e-3*1000") == 1
    check evaluate("−.5 × -2. ÷ +.5") == 2
    check evaluate("Ans + 1E+1", RAD, 5.0) == 15
  test "functions and factorial":
    near evaluate("sin(30)"), 0.5
    near evaluate("cos(π)", RAD), -1.0
    near evaluate("asin(.5)"), 30.0
    near evaluate("acos(0)", RAD), PI / 2
    near evaluate("atan(tan(45))"), 45.0
    near evaluate("log10(1000)"), 3.0
    near evaluate("ln(e)"), 1.0
    near evaluate("ln(exp(3))"), 3.0
    near evaluate("inv(sqrt(sq(-4)))"), 0.25
    check evaluate("0!") == 1
    check evaluate("5!") == 120
    check evaluate("fact(3)^2") == 36
  test "bounded grammar":
    for bad in ["", "1.2.3", "pi2", "(2+3", "1)", "2+", ".",
                "sin 30", "2(3)", "1e-", "3abc", "1 2", "2^", "exit(0)",
                repeat('9', 513), repeat('-', 50) & "1",
                repeat('(', 50) & "1" & repeat(')', 50), repeat("2^", 50) & "1"]:
      expect CalcError: discard evaluate(bad)
  test "reject domains and overflow at every operation":
    for bad in ["1/0", "inv(0)", "(-2)!", "2.5!", "171!", "0^0", "0^-1",
                "(-2)^.5", "ln(0)", "log(-1)", "sqrt(-1)", "asin(2)", "acos(-2)",
                "exp(1000)", "10^400", "1e999", "1e308*2*0", "tan(-270)", "tan(360090)"]:
      expect CalcError: discard evaluate(bad)
    expect CalcError: discard evaluate("tan(pi/2)", RAD)
    expect CalcError: discard evaluate("tan(10003*pi/2)", RAD)
    near evaluate("tan(pi/4)", RAD), 1.0
  test "display rounding":
    check display(evaluate("-0")) == "0"
    check display(14.0) == "14"
    check display(1e100).contains('e')
