import org.junit.Assert.*
import org.junit.Test

class MathTest {
    private fun check(input: String, expected: Double, angle: Angle = Angle.DEG) =
        assertEquals(input, expected, calculate(input, angle), 1e-12)

    @Test fun expressions() {
        check("2+3*4", 14.0)
        check("(2+3)*4", 20.0)
        check("2^3^2", 512.0)
        check("-2^2", -4.0)
        check("2^-3", 0.125)
        check("1e-3*1000", 1.0)
        check("+.3E+1 × 4 ÷ (−2) ", -6.0)
        check("sqrt(square(-3)) + inv(4)", 3.25)
        check("0!", 1.0)
        check("5!", 120.0)
        check("fact(3)^2", 36.0)
        check("ln(e)", 1.0)
        check("log10(1000)", 3.0)
        check("exp(ln(3))", 3.0)
        assertEquals(4.0, calculate("Ans*2", ans = 2.0), 0.0)
    }

    @Test fun angles() {
        check("sin(30)", 0.5)
        check("cos(π)", -1.0, Angle.RAD)
        check("asin(0.5)", 30.0)
        check("acos(0)", 90.0)
        check("atan(1)", Math.PI / 4, Angle.RAD)
        check("tan(45)", 1.0)
        check("cos(asin(1))", 0.0, Angle.RAD)
        assertThrows(CalculationError::class.java) { calculate("tan(-3*pi/2)", Angle.RAD) }
        assertThrows(CalculationError::class.java) { calculate("tan(10001*pi/2)", Angle.RAD) }
        assertThrows(CalculationError::class.java) { calculate("tan(1e15)", Angle.RAD) }
        check("tan(10000*pi/2)", 0.0, Angle.RAD)
    }

    @Test fun invalidInput() {
        listOf(
            "", "1 +", "2^", "1e", "2..0", "3.4.5", "1e-1.5", "3 foo", "(4", "1)",
            "sin()", "unknown(9)", "1 2", "Ans", "5/0", "inv(0)", "ln(0)", "log(-3)",
            "(-1)!", "1.1!", "171!", "sqrt(-2)", "asin(2)", "acos(-2)", "(-2)^0.5",
            "tan(90)", "tan(450)", "1e999", "1e308*10*0", "exp(900)", "2^1024",
            "0".repeat(MAX_INPUT + 1), "-".repeat(60) + "1", "1^".repeat(60) + "1",
            "(".repeat(60) + "0" + ")".repeat(60)
        ).forEach { input -> assertThrows(input, CalculationError::class.java) { calculate(input) } }
    }

    @Test fun displayPrecision() {
        assertEquals("0", display(calculate("-0")))
        assertEquals("0.333333333333", display(calculate("1/3")))
        assertEquals("1.25e-10", display(1.25e-10))
        assertEquals("1e100", display(1e100))
    }
}
