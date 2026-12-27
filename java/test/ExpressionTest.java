class ExpressionTest {
    private static final Expression.Angle DEG = Expression.Angle.DEG;
    private static final Expression.Angle RAD = Expression.Angle.RAD;

    private static void check(String expression, Expression.Angle angle, double expected) {
        double actual = Expression.evaluate(expression, angle, 7);
        assert Math.abs(actual - expected) <= 1e-12 * Math.max(1, Math.abs(expected))
            : expression + " gave " + actual;
    }

    private static void reject(String expression, Expression.Angle angle) {
        try {
            Expression.evaluate(expression, angle, 7);
            throw new AssertionError("Accepted " + expression);
        } catch (IllegalArgumentException expected) {
            assert !expected.getMessage().isBlank();
        }
    }

    public static void main(String[] args) {
        check("2+3*4", DEG, 14);
        check("(2+3)*4", DEG, 20);
        check("2^3^2", DEG, 512);
        check("-2^2", DEG, -4);
        check("2^-2", DEG, 0.25);
        check("(-2)^2", DEG, 4);
        check("1e-3*1000", DEG, 1);
        check(" −.5E+2 ÷ 5 × +2. ", DEG, -20);
        check("sin(30)", DEG, 0.5);
        check("cos(π)", RAD, -1);
        check("tan(pi/4)", RAD, 1);
        check("asin(.5)", DEG, 30);
        check("acos(-1)", RAD, Math.PI);
        check("atan(1)", DEG, 45);
        check("sin(asin(.3))", RAD, 0.3);
        check("log10(1000)", DEG, 3);
        check("log(100)", DEG, 2);
        check("ln(e)", DEG, 1);
        check("sqrt(sqr(Ans)+exp(0)*15)", DEG, 8);
        check("inv(4)", RAD, 0.25);
        check("0!", DEG, 1);
        check("5!", DEG, 120);
        check("fact(3)^2", DEG, 36);
        for (String bad : new String[] {
            "", ".", "1.2.3", "2 3", "(1", "2)", "sin()", "2pi", "2+", "1e-", "3^",
            "1e 2", "1?", "1/**2", "NaN", "xyz(3)", "1/0", "inv(0)", "0^-1", "0^0",
            "sqrt(-1)", "asin(2)", "acos(-2)", "ln(0)", "log(-1)", "(-1)!", "1.5!",
            "171!", "exp(999)", "1e400", "1e308*2*0", "(-2)^.5", "tan(90)", "tan(-270)",
            "-".repeat(100) + "1", "2^".repeat(100) + "1", "(".repeat(70) + "1" + ")".repeat(70),
            "0".repeat(Expression.MAX_LENGTH + 1)
        }) reject(bad, DEG);
        reject("tan(3*pi/2)", RAD);
        reject("tan(11*pi/2)", RAD);
        reject("tan(-19*pi/2)", RAD);
        reject("tan(1e15)", RAD);
        check("tan(pi/2 - 1e-6)", RAD, Math.tan(Math.PI/2 - 1e-6));
        assert Expression.format(Expression.evaluate("-sin(180)", DEG, 0)).equals("0");
        assert Expression.format(1e200).equals("1e200");
        assert Expression.format(-1e-10).equals("-1e-10");
        assert Expression.format(1.0 / 3).equals("0.33333333333333");
        System.out.println("Expression tests passed");
    }
}
