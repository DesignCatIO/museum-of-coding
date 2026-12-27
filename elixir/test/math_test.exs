defmodule Ledger.MathTest do
  use ExUnit.Case, async: true
  alias Ledger.Math

  test "precedence, signs, exponents, constants and postfix factorial" do
    for {input, expected} <- [
          {"2+3*4", 14},
          {"(2+3)*4", 20},
          {"2^3^2", 512},
          {"-2^2", -4},
          {"1e-3*1000", 1},
          {"-.5E+2 + 5.", -45},
          {"2^-2", 0.25},
          {"20/5/2", 2},
          {"0!", 1},
          {"5!", 120},
          {"2^3!", 64},
          {"fact(4)", 24},
          {"−2×(Ans÷2)", -4},
          {"sqrt(sq(3)+sq(4))", 5},
          {"inv(exp(0))", 1},
          {"log10(1000)", 3},
          {"ln(e)", 1}
        ] do
      assert {:ok, actual} = Math.evaluate(input, :deg, 4.0)
      assert_in_delta actual, expected, 1.0e-10, input
    end
  end

  test "forward and inverse trigonometry" do
    for {mode, input, expected} <- [
          {:deg, "sin(30)", 0.5},
          {:deg, "asin(0.5)", 30},
          {:deg, "acos(-1)", 180},
          {:deg, "atan(1)", 45},
          {:deg, "tan(45)", 1},
          {:deg, "cos(180)", -1},
          {:rad, "cos(π)", -1},
          {:rad, "asin(1)", :math.pi() / 2},
          {:rad, "tan(pi/4)", 1},
          {:rad, "sin(atan(1))", :math.sqrt(0.5)},
          {:rad, "acos(1)", 0}
        ] do
      assert {:ok, actual} = Math.evaluate(input, mode)
      assert_in_delta actual, expected, 1.0e-10, input
    end
  end

  test "errors are values" do
    for input <- [
          "2+2junk",
          "12(2)",
          "1.2.3",
          ".",
          "",
          "()",
          "2+",
          "1e-",
          "3 4",
          "sin 30",
          "unknown(1)",
          "(3",
          "4)",
          "2**2",
          "0^0",
          "(-2)^.5",
          "0^-2",
          "1/0",
          "sqrt(-1)",
          "inv(0)",
          "ln(0)",
          "log10(-2)",
          "acos(-2)",
          "asin(3)",
          "(-2)!",
          "2.5!",
          "171!",
          "tan(90)",
          "tan(-270)",
          "1e309",
          "exp(800)",
          "1e300*1e200",
          String.duplicate("1", 513),
          String.duplicate("-+", 40) <> "1",
          String.duplicate("(", 45) <> "1" <> String.duplicate(")", 45),
          String.duplicate("2^", 45) <> "1"
        ] do
      assert {:error, reason} = Math.evaluate(input)
      assert is_binary(reason)
    end

    assert {:error, _} = Math.evaluate("tan(3*pi/2)", :rad)
  end

  test "presentation uses twelve significant digits and suppresses signed zero" do
    assert Math.format(-0.0) == "0"
    assert Math.format(120.0) == "120"
    assert Math.format(-1.23e-5) == "-0.0000123"
    assert Math.format(1.23e-6) == "1.23e-6"
    assert Math.format(-2.0e24) == "-2e24"
    assert Math.format(1 / 3) == "0.333333333333"
  end

  test "quarter turns remain exact after large multiples of pi" do
    assert {:error, _} = Math.evaluate("tan(999*pi/2)", :rad)
    assert {:error, _} = Math.evaluate("tan(-1000001*pi/2)", :rad)
    assert {:error, _} = Math.evaluate("1/cos(90)")
    assert {:error, _} = Math.evaluate("sin(1e13)", :rad)
    assert Math.evaluate("sin(pi)", :rad) == {:ok, 0.0}
    assert Math.evaluate("tan(-180)") == {:ok, 0.0}
    assert {:ok, 1.0e-20} = Math.evaluate("sin(1e-20)", :rad)
  end
end
