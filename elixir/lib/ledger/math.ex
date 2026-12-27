defmodule Ledger.Math do
  @moduledoc "Bounded, real-valued expression parser and display formatting."

  @max_length 512
  @max_depth 40
  @number ~r/^(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?/
  @name ~r/^[a-zA-Z]+[0-9]*/
  @binding %{?+ => 10, ?- => 10, ?* => 20, ?/ => 20, ?^ => 30, ?! => 40}

  def evaluate(source, mode \\ :deg, answer \\ 0.0) do
    if String.length(source) > @max_length, do: reject("Limit is #{@max_length} characters")

    tokens =
      source
      |> String.replace("×", "*")
      |> String.replace("÷", "/")
      |> String.replace("−", "-")
      |> String.replace("π", "pi")
      |> tokens([])

    case expression(tokens, 0, 0, {mode, answer}) do
      {number, []} -> {:ok, number}
      {_, [?) | _]} -> reject("Unexpected closing parenthesis")
      _ -> reject("Expected an operator")
    end
  rescue
    ArithmeticError -> {:error, "Number outside the real or finite range"}
  catch
    {:calculation_error, reason} -> {:error, reason}
  end

  defp reject(reason), do: throw({:calculation_error, reason})

  defp tokens("", acc), do: Enum.reverse(acc)
  defp tokens(<<c, tail::binary>>, acc) when c in ~c" \t\n\r", do: tokens(tail, acc)
  defp tokens(<<c, tail::binary>>, acc) when c in ~c"+-*/^!()", do: tokens(tail, [c | acc])

  defp tokens(input, acc) do
    cond do
      match = Regex.run(@number, input) ->
        [literal] = match

        normalized =
          literal
          |> String.replace(~r/^\./, "0.")
          |> String.replace(~r/\.(?=[eE]|$)/, ".0")

        case Float.parse(normalized) do
          {value, ""} -> tokens(drop(input, literal), [value | acc])
          _ -> reject("Number outside the finite range")
        end

      match = Regex.run(@name, input) ->
        [name] = match
        tokens(drop(input, name), [String.downcase(name) | acc])

      true ->
        reject("Unsupported character or decimal point")
    end
  end

  defp drop(input, prefix),
    do: binary_part(input, byte_size(prefix), byte_size(input) - byte_size(prefix))

  # Pratt parser. Equal powers can nest on the right. A prefix sign consumes
  # powers and factorials but stops before a product.
  defp expression(_, _, depth, _) when depth > @max_depth, do: reject("Too deeply nested")

  defp expression(tokens, min_power, depth, context) do
    {left, rest} = prefix(tokens, depth, context)
    infix(left, rest, min_power, depth, context)
  end

  defp prefix([x | tail], _, _) when is_float(x), do: {x, tail}
  defp prefix(["pi" | tail], _, _), do: {:math.pi(), tail}
  defp prefix(["e" | tail], _, _), do: {:math.exp(1), tail}
  defp prefix(["ans" | tail], _, {_, answer}), do: {answer, tail}
  defp prefix([?( | tail], depth, context), do: group(tail, depth, context)

  defp prefix([sign | tail], depth, context) when sign in [?+, ?-] do
    {x, tail} = expression(tail, 25, depth + 1, context)
    {if(sign == ?-, do: -x, else: x), tail}
  end

  defp prefix([name, ?( | tail], depth, {mode, _} = context) when is_binary(name) do
    {x, tail} = group(tail, depth, context)
    {function(name, x, mode), tail}
  end

  defp prefix([name | _], _, _) when is_binary(name), do: reject("Unknown name or missing (")
  defp prefix(_, _, _), do: reject("Expected a number or function")

  defp group(tokens, depth, context) do
    case expression(tokens, 0, depth + 1, context) do
      {value, [?) | tail]} -> {value, tail}
      _ -> reject("Missing closing parenthesis")
    end
  end

  defp infix(left, [op | tail], min_power, depth, context)
       when :erlang.map_get(op, @binding) >= min_power do
    {value, tail} =
      if op == ?! do
        {factorial(left), tail}
      else
        right_power = @binding[op] + if(op == ?^, do: 0, else: 1)
        {right, rest} = expression(tail, right_power, depth + 1, context)
        {binary(op, left, right), rest}
      end

    infix(value, tail, min_power, depth, context)
  end

  defp infix(left, tail, _, _, _), do: {left, tail}

  defp binary(?+, a, b), do: a + b
  defp binary(?-, a, b), do: a - b
  defp binary(?*, a, b), do: a * b
  defp binary(?/, _, b) when b == 0, do: reject("Cannot divide by zero")
  defp binary(?/, a, b), do: a / b
  defp binary(?^, a, b) when a == 0 and b <= 0, do: reject("Undefined power of zero")
  defp binary(?^, a, b) when a < 0 and b != trunc(b), do: reject("Expected an integer exponent")
  defp binary(?^, a, b), do: :math.pow(a, b)

  defp factorial(x) when x < 0 or x > 170 or trunc(x) != x,
    do: reject("Factorial requires an integer from 0 to 170")

  defp factorial(x), do: Enum.reduce(1..trunc(x)//1, 1.0, &*/2)

  defp function("sqrt", x, _) when x < 0, do: reject("Square root requires a nonnegative input")
  defp function("sqrt", x, _), do: :math.sqrt(x)
  defp function("sq", x, _), do: x * x
  defp function("inv", x, _), do: binary(?/, 1.0, x)
  defp function("fact", x, _), do: factorial(x)

  defp function(name, x, _) when name in ["ln", "log10"] and x <= 0,
    do: reject("Logarithms require a positive input")

  defp function("ln", x, _), do: :math.log(x)
  defp function("log10", x, _), do: :math.log10(x)
  defp function("exp", x, _), do: :math.exp(x)

  defp function(name, x, :rad) when name in ["sin", "cos", "tan"] and abs(x) > 1.0e12,
    do: reject("Angle exceeds one trillion radians")

  defp function(name, x, mode) when name in ["sin", "cos", "tan"] do
    angle = if mode == :deg, do: :math.fmod(x, 360.0) * :math.pi() / 180.0, else: x
    quarter_turns = angle / (:math.pi() / 2)
    nearest = round(quarter_turns)

    # Error from multiplying pi by a large integer grows with its magnitude.
    # Keep quadrant zeros exact so their reciprocals also fail correctly.
    if abs(quarter_turns - nearest) <= abs(nearest) * 4.0e-16 do
      quadrant = Integer.mod(nearest, 4)

      case name do
        "sin" -> elem({0.0, 1.0, 0.0, -1.0}, quadrant)
        "cos" -> elem({1.0, 0.0, -1.0, 0.0}, quadrant)
        "tan" when quadrant in [1, 3] -> reject("Tangent is undefined at this angle")
        "tan" -> 0.0
      end
    else
      case name do
        "sin" -> :math.sin(angle)
        "cos" -> :math.cos(angle)
        "tan" -> :math.tan(angle)
      end
    end
  end

  defp function(name, x, _) when name in ["asin", "acos"] and abs(x) > 1,
    do: reject("Input must be between −1 and 1")

  defp function("asin", x, mode), do: convert(:math.asin(x), mode)
  defp function("acos", x, mode), do: convert(:math.acos(x), mode)
  defp function("atan", x, mode), do: convert(:math.atan(x), mode)
  defp function(_, _, _), do: reject("Unknown function")

  defp convert(x, :deg), do: x * 180 / :math.pi()
  defp convert(x, :rad), do: x

  def format(x) when x == 0, do: "0"
  def format(x) when x < 0, do: "-" <> format(-x)

  def format(x) do
    [mantissa, order] = String.split(:erlang.float_to_binary(x * 1.0, scientific: 11), "e")
    exponent = String.to_integer(order)
    trimmed = mantissa |> String.trim_trailing("0") |> String.trim_trailing(".")
    digits = String.replace(trimmed, ".", "")

    cond do
      exponent not in -5..11 ->
        trimmed <> "e" <> Integer.to_string(exponent)

      exponent < 0 ->
        "0." <> String.duplicate("0", -exponent - 1) <> digits

      exponent + 1 >= byte_size(digits) ->
        String.pad_trailing(digits, exponent + 1, "0")

      true ->
        {whole, fraction} = String.split_at(digits, exponent + 1)
        whole <> "." <> fraction
    end
  end
end
