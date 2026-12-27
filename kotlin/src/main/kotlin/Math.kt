import java.math.BigDecimal
import java.math.MathContext
import java.math.RoundingMode
import kotlin.math.*

const val MAX_INPUT = 512
private const val MAX_DEPTH = 48
private val precision = MathContext(12, RoundingMode.HALF_EVEN)

fun display(value: Double): String {
    val decimal = BigDecimal.valueOf(value).round(precision).stripTrailingZeros()
    val exponent = decimal.precision() - decimal.scale() - 1
    return if (exponent in -6..11) decimal.toPlainString() else
        "${decimal.movePointLeft(exponent).stripTrailingZeros().toPlainString()}e$exponent"
}

enum class Angle {
    DEG, RAD;

    fun radians(x: Double) = if (this == DEG) Math.toRadians(x % 360) else x
    fun output(x: Double) = if (this == DEG) Math.toDegrees(x) else x
}

class CalculationError(message: String) : IllegalArgumentException(message)
private fun fail(reason: String): Nothing = throw CalculationError(reason)
private fun checked(x: Double): Double = when {
    x.isNaN() -> fail("Outside the real domain")
    !x.isFinite() -> fail("Number out of range")
    x == 0.0 -> 0.0
    else -> x
}

private fun divide(x: Double, y: Double) =
    if (y == 0.0) fail("Cannot divide by zero") else checked(x / y)

private fun factorial(x: Double): Double {
    if (x !in 0.0..170.0 || x != floor(x)) fail("Use an integer from 0 to 170")
    return (2..x.toInt()).fold(1.0) { product, n -> product * n }
}

fun calculate(expression: String, angle: Angle = Angle.DEG, ans: Double? = null): Double {
    if (expression.length > MAX_INPUT) fail("Limit of $MAX_INPUT characters")
    return Parser(expression.replace('−', '-').replace('×', '*').replace('÷', '/'), angle, ans).parse()
}

private class Parser(val source: String, val angle: Angle, val ans: Double?) {
    private var pos = 0
    private var depth = 0

    fun parse(): Double {
        val value = sum()
        if (pos != source.length) fail("Unexpected input at ${pos + 1}")
        return checked(value)
    }

    private fun take(c: Char): Boolean {
        while (source.getOrNull(pos)?.isWhitespace() == true) pos++
        if (source.getOrNull(pos) != c) return false
        pos++
        return true
    }

    private fun sum(): Double {
        var value = product()
        while (true) value = when {
            take('+') -> checked(value + product())
            take('-') -> checked(value - product())
            else -> return value
        }
    }

    private fun product(): Double {
        var value = signed()
        while (true) value = when {
            take('*') -> checked(value * signed())
            take('/') -> divide(value, signed())
            else -> return value
        }
    }

    // Recursion on the exponent permits both 2^-3 and 2^3^2.
    private fun signed(): Double {
        if (++depth > MAX_DEPTH) fail("Too many nested operations")
        val value = when {
            take('+') -> signed()
            take('-') -> -signed()
            else -> {
                var base = atom()
                while (take('!')) base = factorial(base)
                if (take('^')) checked(base.pow(signed())) else base
            }
        }
        depth--
        return value
    }

    private fun group(): Double {
        val value = sum()
        if (!take(')')) fail("Missing ) at ${pos + 1}")
        return value
    }

    private fun atom(): Double {
        if (take('(')) return group()
        if (take('π')) return PI
        val start = pos
        if (source.getOrNull(pos)?.isLetter() != true) {
            fun digits() { while (source.getOrNull(pos)?.isDigit() == true) pos++ }
            digits()
            if (source.getOrNull(pos) == '.') {
                pos++
                digits()
            }
            if (source.getOrNull(pos)?.lowercaseChar() == 'e') {
                pos++
                if (source.getOrNull(pos) == '+' || source.getOrNull(pos) == '-') pos++
                digits()
            }
            return checked(source.substring(start, pos).toDoubleOrNull()
                ?: fail("Expected a number at ${start + 1}"))
        }
        while (source.getOrNull(pos)?.isLetterOrDigit() == true) pos++
        val name = source.substring(start, pos).lowercase()
        when (name) {
            "pi" -> return PI
            "e" -> return E
            "ans" -> return ans ?: fail("No previous result")
        }
        if (!take('(')) fail("Expected a function at ${start + 1}")
        val x = group()
        return checked(when (name) {
            "sin" -> sin(angle.radians(x))
            "cos" -> cos(angle.radians(x))
            "tan" -> {
                val r = angle.radians(x)
                if (abs(r) > 1e12) fail("Angle too large for tangent")
                if (abs(cos(r)) <= max(1e-14, 2 * r.ulp)) fail("Tangent is undefined")
                tan(r)
            }
            "asin" -> angle.output(asin(x))
            "acos" -> angle.output(acos(x))
            "atan" -> angle.output(atan(x))
            "sqrt" -> sqrt(x)
            "square" -> x * x
            "inv" -> divide(1.0, x)
            "fact" -> factorial(x)
            "exp" -> exp(x)
            "ln", "log10", "log" -> {
                if (x <= 0) fail("Log needs a positive number")
                if (name == "ln") ln(x) else log10(x)
            }
            else -> fail("Unknown function at ${start + 1}")
        })
    }
}
