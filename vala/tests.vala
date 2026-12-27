private void expect (Calculator calc, string source, double expected) {
    try {
        calc.evaluate (source);
        assert_true (calc.committed);
        assert_true ((calc.get_answer () - expected).abs () <=
                     1e-13 * double.max (1, expected.abs ()));
    } catch (CalculationError error) {
        GLib.error ("%s: %s", source, error.message);
    }
}

private void reject (Calculator calc, string source) {
    double? previous = calc.get_answer ();
    try {
        calc.evaluate (source);
        GLib.error ("Accepted invalid expression %s", source);
    } catch (CalculationError error) {
        assert_false (calc.committed);
        assert_true (calc.get_answer () == previous);
    }
}

int main (string[] args) {
    Test.init (ref args);
    Test.add_func ("/parser/precedence", () => {
        var calc = new Calculator ();
        expect (calc, "2+3*4", 14);
        expect (calc, "(2+3)*4", 20);
        expect (calc, "2^3^2", 512);
        expect (calc, "-2^2", -4);
        expect (calc, "1e-3*1000", 1);
        expect (calc, "−.5 × +2. ÷ 4", -0.25);
        expect (calc, "2^-3", 0.125);
        expect (calc, "2^3!", 64);
        expect (calc, "sqrt(3^2+4^2)", 5);
    });
    Test.add_func ("/parser/functions", () => {
        var calc = new Calculator ();
        expect (calc, "sin(30)", 0.5);
        expect (calc, "asin(0.5)", 30);
        expect (calc, "acos(0)", 90);
        expect (calc, "atan(tan(45))", 45);
        expect (calc, "ln(e)", 1);
        expect (calc, "log10(1000)", 3);
        expect (calc, "sqr(inv(2)) + exp(0)", 1.25);
        expect (calc, "0!", 1);
        expect (calc, "5!", 120);
        calc.degrees = false;
        expect (calc, "cos(π)", -1);
        expect (calc, "sin(pi/6)", 0.5);
        expect (calc, "asin(1)", Math.PI / 2);
        expect (calc, "acos(-1)", Math.PI);
        expect (calc, "atan(1)", Math.PI / 4);
        reject (calc, "tan(3*pi/2)");
    });
    Test.add_func ("/parser/limits", () => {
        var calc = new Calculator ();
        string[] invalid = { "", "2xyz", "7 +", "1..3", ".", "()", "(", ")", "(3", "3)",
                             "1e-", "1e", ".*2", "2(3)", "2π", "1 2", "0xa", "ceil(1)",
                             "1; 2", "Ans", string.nfill (1025, '0'), string.nfill (70, '-') + "1",
                             string.nfill (70, '(') + "1" + string.nfill (70, ')'),
                             string.nfill (80, '^').replace ("^", "1^") + "1" };
        foreach (string item in invalid)
            reject (calc, item);
    });
    Test.add_func ("/calculator/recovery", () => {
        var calc = new Calculator ();
        expect (calc, "6*7", 42);
        string[] invalid = { "1/0", "inv(0)", "0^-1", "0^0", "(-1)^.5", "sqrt(-1)", "log(0)",
                             "ln(-5)", "asin(2)", "acos(-2)", "tan(90)", "tan(-270)",
                             "(-4)!", "3.1!", "171!", "exp(800)", "1e999", "1e308*10",
                             "1e-999", "(1e308+1e308)*0", "sin(1e50)" };
        foreach (string item in invalid) {
            reject (calc, item);
            expect (calc, "Ans+0", 42);
        }
        expect (calc, "1/2", 0.5);
    });
    Test.add_func ("/calculator/continuation", () => {
        var calc = new Calculator ();
        try {
            assert_cmpstr (calc.evaluate ("-0"), CompareOperator.EQ, "0");
            assert_cmpstr (calc.evaluate ("1/3"), CompareOperator.EQ, "0.333333333333");
        } catch (CalculationError error) {
            GLib.error ("%s", error.message);
        }
        assert_true (calc.prefix_for ("3", true) == "");
        assert_true (calc.prefix_for ("+", false) == null);
        assert_true (calc.prefix_for ("×", true) == "Ans");
        expect (calc, "Ans*3", 1);
        calc.edit ();
        assert_true (calc.prefix_for ("+", true) == null);
        expect (calc, "Ans+1", 2);
    });
    return Test.run ();
}
