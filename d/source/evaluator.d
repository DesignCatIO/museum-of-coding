module evaluator;

import tokens;
import std.math;
import std.algorithm : max;

enum Angle { deg, rad }

double evaluate(string expression, Angle angle = Angle.deg, double answer = 0)
{
    auto parser = Parser(Scanner(expression), angle, answer);
    parser.token = parser.scanner.next;
    double result = parser.sum();
    if (parser.token.kind != Kind.end)
        throw new CalculationError("Unexpected input after expression");
    return result == 0 ? 0 : result;
}

private double checked(double value)
{
    if (value.isNaN) throw new CalculationError("No real result");
    if (!value.isFinite) throw new CalculationError("Numeric overflow");
    return value;
}

private double divide(double x, double y)
{
    if (y == 0) throw new CalculationError("Division by zero");
    return checked(x / y);
}

private double factorial(double x)
{
    if (x < 0 || x != floor(x) || x > 170)
        throw new CalculationError("Factorial needs an integer from 0 to 170");
    double value = 1;
    for (int k = 2; k <= x; ++k) value *= k;
    return value;
}

private double apply(string name, double x, Angle angle)
{
    enum double radians = PI / 180;
    const scale = angle == Angle.deg ? radians : 1.0;
    switch (name)
    {
        case "sq": return x * x;
        case "sqrt":
            if (x < 0) throw new CalculationError("Square root needs x ≥ 0");
            return sqrt(x);
        case "inv": return divide(1, x);
        case "fact": return factorial(x);
        case "exp": return exp(x);
        case "ln", "log", "log10":
            if (x <= 0) throw new CalculationError("Logarithms need x > 0");
            return name == "ln" ? log(x) : log10(x);
        case "asin", "acos":
            if (abs(x) > 1) throw new CalculationError("Use an input from −1 to 1");
            return (name == "asin" ? asin(x) : acos(x)) / scale;
        case "atan": return atan(x) / scale;
        case "sin", "cos", "tan":
            // Reduce in the input unit to keep exact degree multiples exact.
            const double halfTurn = angle == Angle.deg ? 180 : PI;
            if (abs(x) > halfTurn * 1e6)
                throw new CalculationError("Angle exceeds one million half-turns");
            const rotation = x % (halfTurn * 2);
            const reduced = rotation * scale;
            if (rotation % halfTurn == 0 && name != "cos") return 0;
            if (abs(rotation % halfTurn) == halfTurn / 2 && name == "cos") return 0;
            if (name == "sin") return sin(reduced);
            if (name == "cos") return cos(reduced);
            if (abs(cos(reduced)) <= max(1e-12, 8 * double.epsilon * abs(x * scale)))
                throw new CalculationError("Tangent undefined near an odd quarter-turn");
            return tan(reduced);
        default: throw new CalculationError("Unknown function");
    }
}

private struct Parser
{
    Scanner scanner;
    Angle angle;
    double answer;
    Token token;
    uint depth;

    bool consume(string text)
    {
        if (token.text != text) return false;
        token = scanner.next;
        return true;
    }

    double sum()
    {
        double x = product();
        while (true)
        {
            if (consume("+")) x = checked(x + product());
            else if (consume("-")) x = checked(x - product());
            else return x;
        }
    }

    double product()
    {
        double x = signedPower();
        while (true)
        {
            if (consume("*")) x = checked(x * signedPower());
            else if (consume("/")) x = divide(x, signedPower());
            else return x;
        }
    }

    // Recurse only on the right, including for a signed exponent like 2^-3.
    double signedPower()
    {
        if (++depth > 64) throw new CalculationError("Expression nested too deeply");
        scope(exit) --depth;
        if (consume("-")) return -signedPower();
        if (consume("+")) return signedPower();
        double x = primary();
        while (consume("!")) x = factorial(x);
        if (!consume("^")) return x;
        double exponent = signedPower();
        if (x == 0 && exponent <= 0)
            throw new CalculationError("Zero needs a positive exponent");
        return checked(pow(x, exponent));
    }

    double primary()
    {
        if (token.kind == Kind.number)
        {
            import std.conv : to, ConvException;
            auto literal = token.text;
            token = scanner.next;
            try
            {
                double value = checked(literal.to!double);
                if (value == 0)
                {
                    foreach (ch; literal)
                    {
                        if (ch == 'e' || ch == 'E') break;
                        if (ch >= '1' && ch <= '9')
                            throw new CalculationError("Number too small");
                    }
                }
                return value;
            }
            catch (ConvException) { throw new CalculationError("Invalid number"); }
        }
        if (consume("pi")) return PI;
        if (consume("e")) return E;
        if (consume("ans")) return answer;

        string name;
        if (token.kind == Kind.name)
        {
            name = token.text;
            token = scanner.next;
        }
        if (!consume("(")) throw new CalculationError("Expected a number or function call");
        double x = sum();
        if (!consume(")")) throw new CalculationError("Missing closing parenthesis");
        return name.length ? checked(apply(name, x, angle)) : x;
    }
}

unittest
{
    void check(string expression, double expected, Angle mode = Angle.deg)
    {
        assert(abs(evaluate(expression, mode) - expected) < 1e-11, expression);
    }
    check("2+3*4", 14);
    check("(2+3)*4", 20);
    check("2^3^2", 512);
    check("-2^2", -4);
    check("2^-2", .25);
    check("1e-3*1000", 1);
    check("−.5×(+4.)÷2", -1);
    check("sin(30)", .5);
    check("cos(π)", -1, Angle.rad);
    check("asin(0.5)", 30);
    check("acos(0)", 90);
    check("atan(1)", PI / 4, Angle.rad);
    check("tan(45)", 1);
    assert(evaluate("sin(180)") == 0);
    assert(evaluate("tan(-pi)", Angle.rad) == 0);
    assert(evaluate("cos(3*pi/2)", Angle.rad) == 0);
    assert(evaluate("0e-99") == 0);
    check("log10(1000)", 3);
    check("ln(e)", 1);
    check("sq(sqrt(9))+inv(2)+exp(0)", 10.5);
    check("0!", 1);
    check("5!", 120);
    check("fact(3)^2", 36);
}

unittest
{
    import std.array : replicate;
    import std.exception : assertThrown;
    foreach (bad; ["", "2+3@", "2 garbage", "(2", "2)", "2.2.3", "3+",
                   "1/0", "inv(0)", "(-2)!", "0.2!", "171!", "sqrt(-1)",
                   "tan(-270)", "tan(90)", "asin(2)", "acos(-2)", "ln(0)",
                   "log(-1)", "0^-1", "(-1)^.5", "exp(800)", "1e300*1e300",
                   "1e400", "1e-500", "1/cos(-270)", "2e-3.1", "nope(1)", "2(3)",
                   "-".replicate(65) ~ "1"])
        assertThrown!CalculationError(evaluate(bad), bad);
    assertThrown!CalculationError(evaluate("tan(3*pi/2)", Angle.rad));
}
