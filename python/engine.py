"""A small real-number expression language. Input is never executed as Python."""

import math
import re

Number = int | float
MAX_LENGTH = 256
TOKEN = re.compile(r"(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[Ee][+-]?[0-9]+)?"
                   r"|log10|[a-z]+|\*\*|[^\s]")
BINDING = {"+": 10, "-": 10, "*": 20, "/": 20, "**": 30,
           "!": 40, "%": 40, "²": 40, "³": 40}
SYMBOLS = str.maketrans({"×": "*", "÷": "/", "−": "-", "^": "**",
                         "√": "sqrt"})
FUNCTIONS = {
    "sqrt": math.sqrt, "ln": math.log, "log": math.log10,
    "log10": math.log10, "exp": math.exp, "abs": abs,
    "sin": math.sin, "cos": math.cos, "tan": math.tan,
    "asin": math.asin, "acos": math.acos, "atan": math.atan,
}


class CalculationError(ValueError):
    """A message that can be shown next to the editable expression."""


def display(value: Number) -> str:
    if value == 0:
        return "0"
    if isinstance(value, int):
        return str(value)
    return format(value, ".15g")


def checked(value: Number) -> Number:
    if not math.isfinite(value):
        raise OverflowError
    return value


def function(name: str, arg: Number, degrees: bool) -> Number:
    if name in ("sin", "cos", "tan"):
        period = 360 if degrees else math.tau
        quarter = period / 4
        angle = math.remainder(arg, period)
        if angle % quarter == 0:
            index = int(angle / quarter) % 4
            if name == "tan":
                if index % 2:
                    raise CalculationError("Tangent is undefined here")
                return 0
            return (0, 1, 0, -1)[(index + (name == "cos")) % 4]
        # Avoid reducing arbitrary radians with a rounded approximation of tau.
        arg = math.radians(angle) if degrees else arg
    result = FUNCTIONS[name](arg)
    if name in ("asin", "acos", "atan") and degrees:
        result = math.degrees(result)
    return checked(result)


def binary(op: str, left: Number, right: Number) -> Number:
    match op:
        case "+":
            return left + right
        case "-":
            return left - right
        case "*":
            return left * right
        case "/":
            return left / right
        case "**":
            if left == 0 and right < 0:
                raise ZeroDivisionError
            if isinstance(left, int) and isinstance(right, int) and 0 <= right <= 1024:
                return left ** right
            return math.pow(left, right)
    raise CalculationError("Unknown operator")


class Parser:
    def __init__(self, source: str, degrees: bool, answer: Number):
        self.constants = {"π": math.pi, "pi": math.pi, "e": math.e, "ans": answer}
        self.degrees = degrees
        self.tokens = iter(TOKEN.findall(source.translate(SYMBOLS).lower()))
        self.current = next(self.tokens, "")

    def take(self) -> str:
        token = self.current
        self.current = next(self.tokens, "")
        return token

    def group(self) -> Number:
        result = self.expression()
        if self.take() != ")":
            raise CalculationError("Missing closing parenthesis")
        return result

    def expression(self, minimum: int = 0) -> Number:
        token = self.take()
        if token in ("+", "-"):
            # Power binds more tightly than unary minus, including in 2**-3.
            value = self.expression(30)
            if token == "-":
                value = -value
        elif token == "(":
            value = self.group()
        elif token in self.constants:
            value = self.constants[token]
        elif token in FUNCTIONS:
            if self.take() != "(":
                raise CalculationError(f"Use {token}(…)")
            value = function(token, self.group(), self.degrees)
        elif token and (token[0].isdigit() or token.startswith(".")):
            if token == ".":
                raise CalculationError("Incomplete number")
            value = int(token) if token.isdigit() else float(token)
        else:
            raise CalculationError("Expected a number or function")

        checked(value)
        while self.current:
            op = self.current
            implicit = op == "(" or op in self.constants or op in FUNCTIONS
            if implicit:
                op = "*"
            precedence = BINDING.get(op, -1)
            if precedence < minimum:
                break
            if not implicit:
                self.take()
            if op in ("²", "³"):
                value = checked(value ** (2 if op == "²" else 3))
            elif op == "!":
                if value < 0 or value > 170 or value != int(value):
                    raise CalculationError("Factorial needs an integer from 0 to 170")
                value = math.factorial(int(value))
            elif op == "%":
                value /= 100
            else:
                right = self.expression(precedence if op == "**" else precedence + 1)
                value = checked(binary(op, value, right))
        return value


def evaluate(source: str, degrees: bool = True, answer: Number = 0) -> Number:
    if len(source) > MAX_LENGTH:
        raise CalculationError("Expression is too long")
    try:
        parser = Parser(source, degrees, answer)
        result = parser.expression()
        if parser.current:
            raise CalculationError("Check the expression")
        return result
    except CalculationError:
        raise
    except ZeroDivisionError:
        raise CalculationError("Cannot divide by zero") from None
    except OverflowError:
        raise CalculationError("Result is too large") from None
    except ValueError:
        raise CalculationError("Outside the real number domain") from None
