package ledger

import groovy.transform.CompileStatic
import java.math.MathContext
import java.math.RoundingMode

@CompileStatic
class Arithmetic {
    boolean degrees = true

    final Map<String, Closure<Double>> binary = [
        '+': { double x, double y -> x + y },
        '-': { double x, double y -> x - y },
        '*': { double x, double y -> x * y },
        '/': { double x, double y -> divide(x, y) },
        '^': { double x, double y ->
            if (x == 0 && y <= 0) throw new ArithmeticException('Invalid power of zero')
            Math.pow(x, y)
        }
    ]
    final Map<String, Closure<Double>> unary = [
        square: { double x -> x * x },
        sqrt:   { double x -> Math.sqrt(x) },
        recip:  { double x -> divide(1d, x) },
        fact:   { double x -> factorial(x) },
        ln:     { double x -> Math.log(positive(x)) },
        log:    { double x -> Math.log10(positive(x)) },
        exp:    { double x -> Math.exp(x) },
        sin:    { double x -> Math.sin(radians(x)) },
        cos:    { double x -> Math.cos(radians(x)) },
        tan:    { double x ->
            double angle = radians(x)
            double quarter = degrees ? 90d : Math.PI / 2d
            double turns = x / quarter
            if (Math.abs(turns - Math.rint(turns)) <= 2 * Math.ulp(turns) &&
                    Math.abs(Math.rint(turns) % 2d) == 1d) {
                throw new ArithmeticException('Tangent undefined')
            }
            Math.tan(angle)
        },
        asin:   { double x -> fromRadians(Math.asin(x)) },
        acos:   { double x -> fromRadians(Math.acos(x)) },
        atan:   { double x -> fromRadians(Math.atan(x)) }
    ]

    private static double divide(double x, double y) {
        if (y == 0) throw new ArithmeticException('Division by zero')
        x / y
    }

    private static double positive(double x) {
        if (x <= 0) throw new ArithmeticException('Log needs x > 0')
        x
    }

    private static double factorial(double x) {
        if (x < 0 || x != Math.floor(x) || x > 170) {
            throw new ArithmeticException('Factorial needs integer 0–170')
        }
        double product = 1d
        for (int i = 2; i <= x; i++) product *= i
        product
    }

    private double radians(double x) {
        if (Math.abs(x) > 1e12d) throw new ArithmeticException('Angle exceeds 10¹²')
        degrees ? Math.toRadians(x) : x
    }

    private double fromRadians(double angle) {
        degrees ? Math.toDegrees(angle) : angle
    }

    private static double checked(double answer) {
        if (Double.isNaN(answer)) throw new ArithmeticException('Outside real domain')
        if (!Double.isFinite(answer)) throw new ArithmeticException('Overflow')
        answer == 0d ? 0d : answer
    }

    double apply(String key, double x) {
        checked(unary.get(key).call(x) as double)
    }

    double apply(String key, double x, double y) {
        checked(binary.get(key).call(x, y) as double)
    }

    // Keep the register in binary64. Only the paper and display get rounded.
    static String format(double x, boolean paper = false) {
        int digits = paper ? 8 : 12
        BigDecimal rounded = BigDecimal.valueOf(x)
            .round(new MathContext(digits, RoundingMode.HALF_EVEN)).stripTrailingZeros()
        int exponent = rounded.precision() - rounded.scale() - 1
        boolean scientific = exponent < -4 || exponent >= digits
        String number = scientific ? rounded.scaleByPowerOfTen(-exponent).toPlainString() :
            rounded.toPlainString()
        if (paper) {
            int point = number.indexOf('.')
            if (point < 0) {
                point = number.length()
                number += '.0'
            }
            number = ' ' * (9 - point) + number
        }
        scientific ? number + 'E' + exponent : number
    }
}
