import java.math.BigDecimal;
import java.math.MathContext;
import java.math.RoundingMode;
import java.util.Locale;

/** Recursive descent over a deliberately small, real-valued language. */
final class Expression {
    static final int MAX_LENGTH = 512;
    private static final int MAX_DEPTH = 64;
    private static final MathContext DISPLAY = new MathContext(14, RoundingMode.HALF_EVEN);

    enum Angle {
        DEG, RAD;

        double radians(double value) {
            return this == DEG ? Math.toRadians(value % 360) : value;
        }

        double fromRadians(double value) {
            return this == DEG ? Math.toDegrees(value) : value;
        }
    }

    private final String text;
    private final Angle angle;
    private final double answer;
    private int position;

    private Expression(String input, Angle angle, double answer) {
        text = input.replace('−', '-').replace('÷', '/').replace('×', '*');
        this.angle = angle;
        this.answer = answer;
    }

    static double evaluate(String input, Angle angle, double answer) {
        if (input.length() > MAX_LENGTH) throw new IllegalArgumentException("Expression too long");
        var parser = new Expression(input, angle, answer);
        double value = parser.sum(0);
        parser.spaces();
        if (parser.position != input.length()) throw parser.error("Unexpected input");
        return value == 0 ? 0 : value;
    }

    static String format(double value) {
        var number = BigDecimal.valueOf(value).round(DISPLAY).stripTrailingZeros();
        int exponent = number.precision() - 1 - number.scale();
        if (exponent < -6 || exponent >= DISPLAY.getPrecision()) {
            return number.movePointLeft(exponent).stripTrailingZeros().toPlainString() + "e" + exponent;
        }
        return number.toPlainString();
    }

    private IllegalArgumentException error(String message) {
        return new IllegalArgumentException(message + " at " + (position + 1));
    }

    private void spaces() {
        while (position < text.length() && Character.isWhitespace(text.charAt(position))) position++;
    }

    private boolean take(char token) {
        spaces();
        if (position >= text.length() || text.charAt(position) != token) return false;
        position++;
        return true;
    }

    private double sum(int depth) {
        double value = product(depth);
        while (true) {
            if (take('+')) value = checked(value + product(depth));
            else if (take('-')) value = checked(value - product(depth));
            else return value;
        }
    }

    private double product(int depth) {
        double value = unary(depth);
        while (true) {
            if (take('*')) value = checked(value * unary(depth));
            else if (take('/')) value = divide(value, unary(depth));
            else return value;
        }
    }

    // The exponent is another signed operand, so both 2^-3 and -2^2 work.
    private double unary(int depth) {
        if (depth > MAX_DEPTH) throw error("Nesting limit");
        if (take('-')) return -unary(depth + 1);
        if (take('+')) return unary(depth + 1);
        double value = primary(depth);
        while (take('!')) value = factorial(value);
        if (!take('^')) return value;
        double exponent = unary(depth + 1);
        if (value == 0 && exponent <= 0) throw error("Invalid power of zero");
        return checked(Math.pow(value, exponent));
    }

    private double primary(int depth) {
        if (take('(')) return group(depth);
        if (take('π')) return Math.PI;
        int start = position;
        while (position < text.length() && asciiLetter(text.charAt(position))) position++;
        if (position == start) return number();
        String name = text.substring(start, position).toLowerCase(Locale.ROOT);
        if (name.equals("log") && text.startsWith("10", position)) position += 2;
        return switch (name) {
            case "pi" -> Math.PI;
            case "e" -> Math.E;
            case "ans" -> answer;
            default -> {
                if (!take('(')) throw error("Expected (");
                yield checked(function(name, group(depth)));
            }
        };
    }

    private static boolean asciiLetter(char ch) {
        return ch >= 'a' && ch <= 'z' || ch >= 'A' && ch <= 'Z';
    }

    private double group(int depth) {
        double value = sum(depth + 1);
        if (!take(')')) throw error("Expected )");
        return value;
    }

    private boolean digits() {
        int start = position;
        while (position < text.length() && text.charAt(position) >= '0' && text.charAt(position) <= '9') {
            position++;
        }
        return position != start;
    }

    private double number() {
        int start = position;
        boolean integer = digits();
        if (text.startsWith(".", position)) {
            position++;
            if (!digits() && !integer) throw error("Expected digits");
        } else if (!integer) {
            throw error("Expected operand");
        }
        if (text.startsWith("e", position) || text.startsWith("E", position)) {
            position++;
            if (text.startsWith("-", position) || text.startsWith("+", position)) position++;
            if (!digits()) throw error("Missing exponent");
        }
        return checked(Double.parseDouble(text.substring(start, position)));
    }

    private double checked(double value) {
        if (Double.isNaN(value)) throw error("Outside real domain");
        if (Double.isInfinite(value)) throw error("Overflow");
        return value;
    }

    private double divide(double numerator, double denominator) {
        if (denominator == 0) throw error("Division by zero");
        return checked(numerator / denominator);
    }

    private double factorial(double x) {
        if (x < 0 || x != Math.rint(x)) throw error("Use a whole number ≥ 0");
        if (x > 170) throw error("Factorial exceeds 170!");
        double value = 1;
        for (int i = 2; i <= x; i++) value *= i;
        return value;
    }

    private double function(String name, double x) {
        return switch (name) {
            case "sqrt" -> Math.sqrt(x);
            case "sqr" -> x * x;
            case "inv" -> divide(1, x);
            case "fact" -> factorial(x);
            case "exp" -> Math.exp(x);
            case "ln", "log" -> {
                if (x <= 0) throw error("Log needs a positive input");
                yield name.equals("ln") ? Math.log(x) : Math.log10(x);
            }
            case "sin", "cos", "tan" -> trig(name, x);
            case "asin" -> angle.fromRadians(Math.asin(x));
            case "acos" -> angle.fromRadians(Math.acos(x));
            case "atan" -> angle.fromRadians(Math.atan(x));
            default -> throw error("Unknown function");
        };
    }

    private double trig(String name, double x) {
        if (Math.abs(x) > 1e12) throw error("Angle exceeds ±1e12");
        double halfTurn = angle == Angle.DEG ? 180 : Math.PI;
        double remainder = Math.abs(Math.IEEEremainder(x, halfTurn));
        // Forming an odd multiple such as 11*pi/2 can round away from the pole.
        double tolerance = angle == Angle.RAD ? Math.ulp(x) : 0;
        boolean quarter = Math.abs(remainder - halfTurn / 2) <= tolerance;
        if (quarter && name.equals("tan")) throw error("Tangent undefined");
        double radians = angle.radians(x);
        return switch (name) {
            case "sin" -> remainder == 0 ? 0 : Math.sin(radians);
            case "cos" -> quarter ? 0 : Math.cos(radians);
            default -> remainder == 0 ? 0 : Math.tan(radians);
        };
    }
}
