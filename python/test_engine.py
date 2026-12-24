import math
import unittest

from engine import CalculationError, display, evaluate


class Arithmetic(unittest.TestCase):
    def test_notation(self):
        for expression, expected in [
            ("2 + 3 × 4", 14), ("2^3^2", 512), ("−2²", -4), ("2**-3", 0.125),
            ("sqrt(3**2 + 4**2)", 5), ("2(1+3)(4-2)", 16), (".5π", math.pi / 2),
            ("1e-3 ÷ 2", .0005), ("5! + 0!", 121), ("80×25%", 20),
            ("log10(100) + ln(e)", 3), ("abs(-2)", 2), ("2sin(30)", 1),
            ("3²%", 0.09), ("2²!", 24), ("2³²", 64), ("2²**3", 64),
        ]:
            with self.subTest(expression=expression):
                self.assertAlmostEqual(evaluate(expression), expected)

    def test_precision(self):
        self.assertEqual(display(evaluate("0.1+0.2")), "0.3")
        self.assertEqual(display(evaluate("20!")), "2432902008176640000")
        self.assertEqual(evaluate("Ans*3", answer=evaluate("1/3")), 1)

    def test_angles(self):
        self.assertEqual(evaluate("cos(90)"), 0)
        self.assertEqual(evaluate("sin(pi)", degrees=False), 0)
        self.assertAlmostEqual(evaluate("asin(.5)"), 30)
        self.assertAlmostEqual(evaluate("atan(1)", degrees=False), math.pi / 4)
        self.assertEqual(display(evaluate("sin(30)")), "0.5")

    def test_rejects_invalid_input(self):
        for expression in ["", "sqrt(-1)", "tan(-90)", "(-1)^.5", "0^-1", "1/0",
                           "ln(0)", "2.5!", "171!", "2+", "3)", "(3", "1..2",
                           "sin 30", "1e500", "2**999999", "x" * 257,
                           "__import__('os')", "open(1)", "1.__class__"]:
            with self.subTest(expression=expression), self.assertRaises(CalculationError):
                evaluate(expression)
