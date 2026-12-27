module tokens;

import std.ascii : isAlpha, isDigit, isWhite;
import std.string : replace, toLower;

enum maxLength = 512;

class CalculationError : Exception
{
    this(string message) { super(message); }
}

enum Kind { end, number, name, symbol }

struct Token
{
    Kind kind;
    string text;
}

struct Scanner
{
    private string remaining;

    this(string source)
    {
        import std.utf : count;
        if (source.count > maxLength)
            throw new CalculationError("Limit the expression to 512 characters");
        remaining = source.replace("−", "-").replace("×", "*")
                          .replace("÷", "/").replace("π", "pi");
    }

    private bool take(string chars)
    {
        import std.algorithm : canFind;
        if (!remaining.length || !chars.canFind(remaining[0])) return false;
        remaining = remaining[1 .. $];
        return true;
    }

    private size_t digits()
    {
        size_t before = remaining.length;
        while (remaining.length && remaining[0].isDigit)
            remaining = remaining[1 .. $];
        return before - remaining.length;
    }

    Token next()
    {
        while (remaining.length && remaining[0].isWhite)
            remaining = remaining[1 .. $];
        if (!remaining.length) return Token.init;

        string start = remaining;
        if (take("+-*/^()!")) return Token(Kind.symbol, start[0 .. 1]);

        if (start[0].isAlpha)
        {
            while (remaining.length && (remaining[0].isAlpha || remaining[0].isDigit))
                remaining = remaining[1 .. $];
            return Token(Kind.name, start[0 .. $ - remaining.length].toLower);
        }

        size_t n = digits();
        if (take(".")) n += digits();
        if (!n) throw new CalculationError("Expected a number or function");
        if (take("eE"))
        {
            take("+-");
            if (!digits()) throw new CalculationError("Incomplete exponent");
        }
        return Token(Kind.number, start[0 .. $ - remaining.length]);
    }
}

unittest
{
    import std.exception : assertThrown;
    import std.array : replicate;
    auto input = Scanner(" −.03E+2÷π × Log10");
    foreach (word; ["-", ".03E+2", "/", "pi", "*", "log10"])
        assert(input.next.text == word);
    assert(input.next.kind == Kind.end);
    foreach (bad; ["@", "1e-", ".", "3".replicate(maxLength + 1)])
        assertThrown!CalculationError(Scanner(bad).next);
}
