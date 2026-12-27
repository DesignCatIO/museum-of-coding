module session;

import evaluator;
import tokens;
import std.algorithm : canFind;
import std.string : strip, toLower;
import std.utf : count, toUTF32, toUTF8;

struct Function
{
    string title;
    string name;

    bool matches(string query) const
    {
        auto word = query.strip.toLower;
        return title.toLower.canFind(word) || name.canFind(word);
    }
}

immutable functions = [
    Function("Square", "sq"),
    Function("Square root", "sqrt"),
    Function("Reciprocal", "inv"),
    Function("Factorial", "fact"),
    Function("Natural log", "ln"),
    Function("Base-10 log", "log10"),
    Function("Exponential", "exp"),
    Function("Sine", "sin"),
    Function("Cosine", "cos"),
    Function("Tangent", "tan"),
    Function("Inverse sine", "asin"),
    Function("Inverse cosine", "acos"),
    Function("Inverse tangent", "atan"),
];

struct Session
{
    Angle mode;
    string expression;
    string error;
    double answer = 0;
    bool committed;

    string display() const
    {
        import std.format : format;
        return format!"%.12g"(answer);
    }

    void edit(string text)
    {
        expression = text;
        error = text.count > maxLength ? "Limit the expression to 512 characters" : "";
        committed = false;
    }

    void calculate()
    {
        if (committed) return;
        try
        {
            answer = evaluate(expression, mode, answer);
            error = "";
            committed = true;
        }
        catch (CalculationError e)
        {
            error = e.msg;
        }
    }

    // GTK uses character offsets, including for the multi-byte operator glyphs.
    int insert(int first, int last, string text, bool wrap = false)
    {
        auto source = expression.toUTF32;
        if (committed)
        {
            if (wrap) text ~= "(Ans)";
            else if (continues(text)) text = "Ans" ~ text;
            edit(text);
            return cast(int) text.count;
        }

        bool inside = false;
        if (wrap)
        {
            if (first == last && source.length && first == source.length &&
                !"+-−*/×÷^(".canFind(source[$ - 1]))
                first = 0;
            inside = first == last;
            text ~= "(" ~ source[first .. last].toUTF8 ~ ")";
        }
        edit(source[0 .. first].toUTF8 ~ text ~ source[last .. $].toUTF8);
        return first + cast(int) text.count - inside;
    }
}

bool continues(string key)
{
    return ["+", "-", "−", "×", "÷", "*", "/", "^", "!"].canFind(key);
}

unittest
{
    Session model;
    model.edit("1/3");
    model.calculate();
    assert(model.display == "0.333333333333");
    model.insert(3, 3, "×");
    assert(model.expression == "Ans×");
    model.insert(4, 4, "3");
    model.calculate();
    assert(model.answer == 1);
    model.insert(0, 0, "+");
    model.insert(4, 4, "2");
    model.calculate();
    model.calculate();
    assert(model.answer == 3);
    assert(model.insert(5, 5, "9") == 1);
    assert(model.expression == "9");
    foreach (bad; ["1/0", "sqrt(-1)", "exp(720)"])
    {
        model.edit(bad);
        model.calculate();
        assert(!model.committed && model.error.length && model.expression == bad);
        assert(model.answer == 3);
        model.edit("Ans");
        model.calculate();
        assert(!model.error.length && model.committed && model.answer == 3);
    }
}

unittest
{
    Session model;
    model.edit("0.5");
    foreach (fn; functions)
        if (fn.matches("Inverse sine"))
            model.insert(0, 3, fn.name, true);
    assert(model.expression == "asin(0.5)");
    model.calculate();
    assert(model.display == "30");
    model.insert(0, 0, "sq", true);
    assert(model.expression == "sq(Ans)");
    model.edit("π+2×4");
    assert(model.insert(2, 5, "ln", true) == 9);
    assert(model.expression == "π+ln(2×4)");
    model.edit("1+");
    assert(model.insert(2, 2, "sin", true) == 6);
    assert(model.expression == "1+sin()");
    model.edit("-0");
    model.calculate();
    assert(model.display == "0");
}
