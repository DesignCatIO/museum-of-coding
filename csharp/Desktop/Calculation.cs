using System.Globalization;

namespace Ledger;

internal enum Angle { Degrees, Radians }
internal sealed class CalculationError(string message) : Exception(message);

internal sealed class Calculation
{
    public const int MaxLength = 512;
    private readonly string input;
    private readonly Angle mode;
    private readonly double answer;
    private int cursor;

    private Calculation(string text, Angle mode, double answer)
    {
        if (text.Length > MaxLength) throw new CalculationError($"Limit input to {MaxLength} characters.");
        input = text.Replace('−', '-').Replace('×', '*').Replace('÷', '/');
        this.mode = mode;
        this.answer = answer;
    }

    public static double Evaluate(string text, Angle mode = Angle.Degrees, double answer = 0)
    {
        var parser = new Calculation(text, mode, answer);
        double result = parser.Sum(0);
        parser.SkipSpaces();
        if (parser.cursor != text.Length) throw parser.Expected("an operator");
        return result == 0 ? 0 : result;
    }

    private CalculationError Expected(string token) =>
        new($"Expected {token} at position {cursor + 1}.");

    private char Current => cursor == input.Length ? '\0' : input[cursor];

    private void SkipSpaces()
    {
        while (char.IsWhiteSpace(Current)) cursor++;
    }

    private bool Take(char token)
    {
        SkipSpaces();
        if (Current != token) return false;
        cursor++;
        return true;
    }

    private static double Finite(double value) => value switch
    {
        double.NaN => throw new CalculationError("Outside the real domain."),
        _ when double.IsInfinity(value) => throw new CalculationError("Overflow. Try a smaller value."),
        _ => value
    };

    private double Sum(int depth)
    {
        double result = Product(depth);
        while (true)
        {
            if (Take('+')) result = Finite(result + Product(depth));
            else if (Take('-')) result = Finite(result - Product(depth));
            else return result;
        }
    }

    private static double Divide(double x, double y) =>
        y == 0 ? throw new CalculationError("Cannot divide by zero.") : Finite(x / y);

    private double Product(int depth)
    {
        double result = SignedPower(depth);
        while (true)
        {
            if (Take('*')) result = Finite(result * SignedPower(depth));
            else if (Take('/')) result = Divide(result, SignedPower(depth));
            else return result;
        }
    }

    // A sign wraps the power, whose exponent may itself be signed.
    private double SignedPower(int depth)
    {
        if (depth > 64) throw new CalculationError("Too many nested operations.");
        if (Take('-')) return -SignedPower(depth + 1);
        if (Take('+')) return SignedPower(depth + 1);

        double value = Atom(depth);
        while (Take('!')) value = Factorial(value);
        if (!Take('^')) return value;
        double exponent = SignedPower(depth + 1);
        if (value == 0 && exponent <= 0) throw new CalculationError("Undefined power of zero.");
        return Finite(Math.Pow(value, exponent));
    }

    private double Atom(int depth)
    {
        SkipSpaces();
        if (Current == '.' || char.IsAsciiDigit(Current)) return Number();
        if (Take('π')) return Math.PI;
        int start = cursor;
        while (char.IsAsciiLetterOrDigit(Current)) cursor++;
        string name = input[start..cursor].ToLowerInvariant();
        if (name == "pi") return Math.PI;
        if (name == "e") return Math.E;
        if (name == "ans") return answer;
        if (!Take('(')) throw Expected(name == "" ? "a value" : "'('");
        double x = Sum(depth + 1);
        if (!Take(')')) throw Expected("')'");
        return Finite(Apply(name, x));
    }

    private double Number()
    {
        int start = cursor;
        while (char.IsAsciiDigit(Current)) cursor++;
        if (Current == '.')
        {
            cursor++;
            while (char.IsAsciiDigit(Current)) cursor++;
        }
        if (Current is 'e' or 'E')
        {
            cursor++;
            if (Current is '-' or '+') cursor++;
            if (!char.IsAsciiDigit(Current)) throw Expected("exponent digits");
            while (char.IsAsciiDigit(Current)) cursor++;
        }
        if (!double.TryParse(input.AsSpan(start, cursor - start), NumberStyles.Float,
                CultureInfo.InvariantCulture, out double x))
            throw Expected("a number");
        return Finite(x);
    }

    private static double Factorial(double x)
    {
        if (x < 0 || !double.IsInteger(x))
            throw new CalculationError("Factorial needs a nonnegative integer.");
        if (x > 170) throw new CalculationError("Factorial is limited to 170.");
        double result = 1;
        for (int i = 2; i <= x; i++) result *= i;
        return result;
    }

    private double InMode(double radians) =>
        mode == Angle.Degrees ? double.RadiansToDegrees(radians) : radians;

    private double Tangent(double x)
    {
        double halfTurn = mode == Angle.Degrees ? 180 : Math.PI;
        // Forming an odd multiple of π/2 may round just off the pole.
        double distance = halfTurn / 2 - Math.Abs(Math.IEEERemainder(x, halfTurn));
        double tolerance = mode == Angle.Degrees ? 0 : 2 * (Math.BitIncrement(x) - x);
        if (distance <= tolerance)
            throw new CalculationError("Tangent is undefined at this angle.");
        return mode == Angle.Degrees ? double.TanPi(x / 180) : Math.Tan(x);
    }

    private double Apply(string name, double x) => name switch
    {
        "" => x,
        "sqrt" when x < 0 => throw new CalculationError("Square root needs a nonnegative value."),
        "sqrt" => Math.Sqrt(x),
        "sq" => x * x,
        "inv" => Divide(1, x),
        "fact" => Factorial(x),
        "sin" or "cos" or "tan" when Math.Abs(x) > 1e12 =>
            throw new CalculationError("Angle magnitude exceeds 1e12."),
        "sin" => mode == Angle.Degrees ? double.SinPi(x / 180) : Math.Sin(x),
        "cos" => mode == Angle.Degrees ? double.CosPi(x / 180) : Math.Cos(x),
        "tan" => Tangent(x),
        "asin" => InMode(Math.Asin(x)),
        "acos" => InMode(Math.Acos(x)),
        "atan" => InMode(Math.Atan(x)),
        "ln" or "log" or "log10" when x <= 0 => throw new CalculationError("Logs need a positive value."),
        "ln" => Math.Log(x),
        "log" or "log10" => Math.Log10(x),
        "exp" => Math.Exp(x),
        _ => throw new CalculationError("Unknown function.")
    };
}
