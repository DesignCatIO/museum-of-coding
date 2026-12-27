public errordomain CalculationError {
    SYNTAX, RANGE, DOMAIN, LIMIT, NO_ANSWER
}

public class Calculator : Object {
    public bool degrees { get; set; default = true; }
    private double? answer;

    public double? get_answer () {
        return answer;
    }
    public bool committed { get; private set; }

    public void edit () {
        committed = false;
    }

    // Only an unselected insertion at the end resumes a completed calculation.
    // null leaves the user's editor state untouched.
    public string? prefix_for (string input, bool at_end) {
        if (!committed || !at_end || input == "")
            return null;
        if ("+-−*×/÷^!".index_of_char (input.get_char ()) >= 0)
            return "Ans";
        return "";
    }

    public string evaluate (string expression) throws CalculationError {
        committed = false;
        double result = new Parser (expression, degrees, answer).parse ();
        answer = result == 0 ? 0 : result;
        committed = true;
        return answer.format (new char[double.DTOSTR_BUF_SIZE], "%.12g");
    }
}

private class Parser : Object {
    private string input;
    private int pos;
    private bool degrees;
    private double? answer;

    public Parser (string source, bool degrees, double? answer) throws CalculationError {
        if (source.char_count () > 1024)
            throw new CalculationError.LIMIT ("Use at most 1,024 characters");
        input = source.replace ("−", "-").replace ("×", "*").replace ("÷", "/")
                      .replace ("π", "pi").ascii_down ();
        this.degrees = degrees;
        this.answer = answer;
    }

    public double parse () throws CalculationError {
        double result = sum (0);
        skip_spaces ();
        if (pos != input.length)
            throw new CalculationError.SYNTAX ("Unexpected text after the expression");
        return result;
    }

    private void skip_spaces () {
        while (input[pos].isspace ())
            pos++;
    }

    private bool take (char token) {
        skip_spaces ();
        if (input[pos] != token)
            return false;
        pos++;
        return true;
    }

    private double checked (double value) throws CalculationError {
        if (value.is_nan ())
            throw new CalculationError.DOMAIN ("No real result for that input");
        if (!value.is_finite ())
            throw new CalculationError.RANGE ("Result is too large");
        return value;
    }

    private double divide (double x, double y) throws CalculationError {
        if (y == 0)
            throw new CalculationError.DOMAIN ("Cannot divide by zero");
        return checked (x / y);
    }

    private double sum (int depth) throws CalculationError {
        double x = product (depth);
        while (true) {
            if (take ('+')) x = checked (x + product (depth));
            else if (take ('-')) x = checked (x - product (depth));
            else return x;
        }
    }

    private double product (int depth) throws CalculationError {
        double x = unary (depth);
        while (true) {
            if (take ('*')) x = checked (x * unary (depth));
            else if (take ('/')) x = divide (x, unary (depth));
            else return x;
        }
    }

    // Exponents recurse through unary, so -2^2 = -(2^2) and 2^-3 works.
    private double unary (int depth) throws CalculationError {
        if (depth > 64)
            throw new CalculationError.LIMIT ("Use fewer nested operations");
        if (take ('+')) return unary (depth + 1);
        if (take ('-')) return -unary (depth + 1);
        double x = atom (depth);
        while (take ('!'))
            x = factorial (x);
        if (take ('^')) {
            double exponent = unary (depth + 1);
            if (x == 0 && exponent <= 0)
                throw new CalculationError.DOMAIN ("Zero needs a positive exponent");
            x = checked (Math.pow (x, exponent));
        }
        return x;
    }

    private double atom (int depth) throws CalculationError {
        skip_spaces ();
        if (input[pos].isdigit () || input[pos] == '.')
            return number ();
        string name = "";
        if (input[pos].isalpha ()) {
            int start = pos;
            while (input[pos].isalnum ())
                pos++;
            name = input[start:pos];
            switch (name) {
                case "pi": return Math.PI;
                case "e": return Math.E;
                case "ans":
                    if (answer == null)
                        throw new CalculationError.NO_ANSWER ("Calculate a result before using Ans");
                    return answer;
            }
        }

        if (!take ('('))
            throw new CalculationError.SYNTAX ("Expected a value or opening parenthesis");
        double x = sum (depth + 1);
        if (!take (')'))
            throw new CalculationError.SYNTAX ("Missing closing parenthesis");
        return name == "" ? x : checked (call (name, x));
    }

    private double number () throws CalculationError {
        int start = pos;
        while (input[pos].isdigit ())
            pos++;
        if (input[pos] == '.') {
            pos++;
            while (input[pos].isdigit ())
                pos++;
        }
        if (input[pos] == 'e') {
            pos++;
            if (input[pos] == '-' || input[pos] == '+')
                pos++;
            if (!input[pos].isdigit ())
                throw new CalculationError.SYNTAX ("Missing exponent digits");
            while (input[pos].isdigit ())
                pos++;
        }
        if (input[start] == '.' && !input[start + 1].isdigit ())
            throw new CalculationError.SYNTAX ("Expected digits after the decimal point");
        double value;
        if (!double.try_parse (input[start:pos], out value))
            throw new CalculationError.RANGE ("Number outside the supported range");
        return checked (value);
    }

    private double factorial (double x) throws CalculationError {
        if (x < 0 || x != Math.floor (x) || x > 170)
            throw new CalculationError.DOMAIN ("Factorial needs an integer from 0 to 170");
        double product = 1;
        for (int i = 2; i <= (int) x; i++)
            product *= i;
        return product;
    }

    private double call (string name, double x) throws CalculationError {
        double unit = degrees ? Math.PI / 180 : 1;
        switch (name) {
            case "sqrt":
                if (x < 0)
                    throw new CalculationError.DOMAIN ("Square root needs a nonnegative value");
                return Math.sqrt (x);
            case "sqr": return x * x;
            case "inv": return divide (1, x);
            case "fact": return factorial (x);
            case "exp": return Math.exp (x);
            case "ln":
            case "log":
            case "log10":
                if (x <= 0)
                    throw new CalculationError.DOMAIN ("Logarithms need a positive value");
                return name == "ln" ? Math.log (x) : Math.log10 (x);
            case "asin": return Math.asin (x) / unit;
            case "acos": return Math.acos (x) / unit;
            case "atan": return Math.atan (x) / unit;
            case "sin":
            case "cos":
            case "tan":
                double turn = degrees ? 360 : 2 * Math.PI;
                if (x.abs () > turn * 1e8)
                    throw new CalculationError.RANGE ("Angle exceeds 100 million turns");
                double angle = Math.remainder (x, turn);
                bool quarter = (angle.abs () - turn / 4).abs () <=
                               2 * double.EPSILON * double.max (turn, x.abs ());
                if (name == "cos")
                    return quarter ? 0 : Math.cos (angle * unit);
                if (name == "tan" && quarter)
                    throw new CalculationError.DOMAIN ("Tangent is undefined at this angle");
                if (angle.abs () == turn / 2)
                    return 0;
                return name == "sin" ? Math.sin (angle * unit) : Math.tan (angle * unit);
            default:
                throw new CalculationError.SYNTAX ("Unknown function");
        }
    }
}
