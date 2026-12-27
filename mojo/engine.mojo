"""A bounded, ASCII expression grammar. All intermediate values are binary64."""
from std.ffi import external_call
from std.math import (
    acos,
    asin,
    atan,
    cos,
    exp,
    floor,
    isfinite,
    log,
    log10,
    pow,
    sin,
    sqrt,
    tan,
)

comptime MAX_INPUT = 256
comptime PI = Float64(3.14159265358979323846)


def checked(x: Float64) raises -> Float64:
    if not isfinite(x):
        raise Error("Overflow")
    return 0.0 if x == 0 else x


def divide(a: Float64, b: Float64) raises -> Float64:
    if b == 0:
        raise Error("Division by zero")
    return checked(a / b)


def factorial(x: Float64) raises -> Float64:
    if x < 0 or floor(x) != x or x > 170:
        raise Error("Factorial needs an integer from 0 to 170")
    var result: Float64 = 1
    for n in range(2, Int(x) + 1):
        result *= Float64(n)
    return result


def apply(name: String, x: Float64, degrees: Bool) raises -> Float64:
    var scale = PI / 180 if degrees else Float64(1)
    if name == "sin":
        return sin(x * scale)
    if name == "cos":
        return cos(x * scale)
    if name == "tan":
        var angle = x * scale
        var turn = Float64(180) if degrees else PI
        if abs(x) % turn == turn / 2 or abs(cos(angle)) < 1e-14:
            raise Error("Tangent undefined near a quarter-turn")
        return tan(angle)
    if name == "atan":
        return atan(x) / scale
    if name == "asin" or name == "acos":
        if abs(x) > 1:
            raise Error("Input outside [-1, 1]")
        return (asin(x) if name == "asin" else acos(x)) / scale
    if name == "ln" or name == "log10" or name == "log":
        if x <= 0:
            raise Error("Log needs a positive input")
        return log(x) if name == "ln" else log10(x)
    if name == "exp":
        return exp(x)
    if name == "sq":
        return x * x
    if name == "sqrt":
        if x < 0:
            raise Error("Negative square root")
        return sqrt(x)
    if name == "inv":
        return divide(1, x)
    if name == "fact":
        return factorial(x)
    raise Error("Unknown function")


struct Parser:
    var text: String
    var pos: Int
    var ans: Float64
    var degrees: Bool

    def __init__(out self, text: String, ans: Float64, degrees: Bool):
        self.text = text.lower()
        self.pos = 0
        self.ans = ans
        self.degrees = degrees

    def peek(self) -> Int:
        if self.pos == self.text.byte_length():
            return -1
        return Int(self.text.unsafe_ptr()[unsafe_offset=self.pos])

    def spaces(mut self):
        while self.peek() == 32:
            self.pos += 1

    def take(mut self, symbol: String) -> Bool:
        self.spaces()
        if symbol.byte_length() != 1 or self.peek() != Int(
            symbol.unsafe_ptr()[unsafe_offset=0]
        ):
            return False
        self.pos += 1
        return True

    def digits(mut self) -> Int:
        var start = self.pos
        while 48 <= self.peek() <= 57:
            self.pos += 1
        return self.pos - start

    def number(mut self) raises -> Float64:
        var start = self.pos
        var count = self.digits()
        if self.peek() == 46:  # decimal point
            self.pos += 1
            count += self.digits()
        if count == 0:
            raise Error("Expected a value")
        if self.peek() == 101:  # e
            self.pos += 1
            if self.peek() == 43 or self.peek() == 45:
                self.pos += 1
            if self.digits() == 0:
                raise Error("Missing exponent")
        # Only the validated decimal token goes to glibc for binary64 rounding.
        var token = String(self.text[byte = start : self.pos], "\0")
        return checked(external_call["atof", Float64](token.unsafe_ptr()))

    def atom(mut self, depth: Int) raises -> Float64:
        self.spaces()
        var start = self.pos
        while 97 <= self.peek() <= 122:
            self.pos += 1
        if self.pos > start:
            _ = self.digits()
        var name = String(self.text[byte = start : self.pos])
        if name == "ans":
            return self.ans
        if name == "pi":
            return PI
        if name == "e":
            return exp(Float64(1))
        if self.take("("):
            var x = self.expression(depth + 1)
            if not self.take(")"):
                raise Error("Missing closing parenthesis")
            if name == "":
                return x
            return checked(apply(name, x, self.degrees))
        if name != "":
            raise Error("Expected a function call")
        return self.number()

    def unary(mut self, depth: Int) raises -> Float64:
        if depth > 32:
            raise Error("Nesting limit is 32")
        if self.take("-"):
            return -self.unary(depth + 1)
        if self.take("+"):
            return self.unary(depth + 1)
        var x = self.atom(depth)
        while self.take("!"):
            x = factorial(x)
        if self.take("^"):
            var y = self.unary(depth + 1)
            if x == 0 and y <= 0:
                raise Error("Undefined power of zero")
            if x < 0 and y != floor(y):
                raise Error("Non-real power")
            x = checked(pow(x, y))
        return x

    def term(mut self, depth: Int) raises -> Float64:
        var x = self.unary(depth)
        while True:
            if self.take("*"):
                x = checked(x * self.unary(depth))
            elif self.take("/"):
                x = divide(x, self.unary(depth))
            else:
                return x

    def expression(mut self, depth: Int) raises -> Float64:
        var x = self.term(depth)
        while True:
            if self.take("+"):
                x = checked(x + self.term(depth))
            elif self.take("-"):
                x = checked(x - self.term(depth))
            else:
                return x


def evaluate(
    text: String, ans: Float64 = 0, degrees: Bool = True
) raises -> Float64:
    if text.byte_length() > MAX_INPUT:
        raise Error("Input limit is 256")
    var parser = Parser(text, ans, degrees)
    var result = parser.expression(0)
    parser.spaces()
    if parser.peek() != -1:
        raise Error("Unexpected trailing input")
    return checked(result)
