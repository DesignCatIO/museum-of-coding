## Bounded real arithmetic. The parser consumes the entire input or raises.
import std/[math, strutils]

type
  Angle* = enum DEG, RAD
  CalcError* = object of ValueError
  Parser = object
    text: string
    at, depth: int
    angle: Angle
    ans: float

const
  MaxInput* = 512
  MaxDepth = 48

proc fail(reason: string) {.noreturn.} =
  raise newException(CalcError, reason)

proc checked(x: float): float =
  if classify(x) in {fcNan, fcInf, fcNegInf}:
    fail("Outside the real number range")
  if x == 0.0: 0.0 else: x

proc other*(unit: Angle): Angle =
  if unit == DEG: RAD else: DEG

proc convert*(x: float, source: Angle): float =
  checked(if source == DEG: x * (PI / 180) else: x * (180 / PI))

proc factorial(x: float): float =
  if x < 0 or floor(x) != x:
    fail("Factorial needs a whole number ≥ 0")
  if x > 170:
    fail("Factorial limit is 170")
  result = 1
  for i in 2..int(x):
    result *= float(i)

proc apply(name: string, x: float, unit: Angle): float =
  case name
  of "sin", "cos", "tan":
    let radians = if unit == DEG: convert(x mod 360.0, DEG) else: x
    case name
    of "sin": result = sin(radians)
    of "cos": result = cos(radians)
    else:
      # Rounding the input to a distant odd multiple of π/2 introduces
      # an absolute error proportional to the magnitude of the angle.
      if abs(cos(radians)) <= max(1e-14, 5e-16 * abs(radians)):
        fail("Tangent undefined at this angle")
      result = tan(radians)
  of "asin", "acos", "atan":
    if name != "atan" and abs(x) > 1:
      fail("Input must be between −1 and 1")
    result = case name
      of "asin": arcsin(x)
      of "acos": arccos(x)
      else: arctan(x)
    if unit == DEG:
      result = convert(result, RAD)
  of "sqrt":
    if x < 0: fail("Square root needs a value ≥ 0")
    result = sqrt(x)
  of "sq": result = x * x
  of "inv":
    if x == 0: fail("Cannot divide by zero")
    result = 1 / x
  of "fact": result = factorial(x)
  of "ln", "log", "log10":
    if x <= 0: fail("Logarithm needs a positive value")
    result = if name == "ln": ln(x) else: log10(x)
  of "exp": result = exp(x)
  else: fail("Unknown function")
  result = checked(result)

proc peek(p: Parser): char =
  if p.at < p.text.len: p.text[p.at] else: '\0'

proc space(p: var Parser) =
  while p.peek in Whitespace: inc p.at

proc take(p: var Parser, c: char): bool =
  p.space()
  if p.peek == c:
    inc p.at
    return true

proc digits(p: var Parser): int =
  let start = p.at
  while p.peek in Digits: inc p.at
  p.at - start

proc number(p: var Parser): float =
  let start = p.at
  var count = p.digits()
  if p.peek == '.':
    inc p.at
    count += p.digits()
  if count == 0: fail("Expected a number")
  if p.peek == 'e':
    inc p.at
    if p.peek in {'+', '-'}: inc p.at
    if p.digits() == 0: fail("Missing exponent")
  try:
    result = checked(parseFloat(p.text[start..<p.at]))
  except CalcError:
    raise
  except ValueError:
    fail("Invalid number")

proc expression(p: var Parser): float

proc primary(p: var Parser): float =
  p.space()
  if p.peek in Digits + {'.'}: return p.number()
  var name = ""
  if p.peek in Letters:
    let start = p.at
    while p.peek in Letters + Digits: inc p.at
    name = p.text[start..<p.at]
    case name
    of "pi": return PI
    of "e": return E
    of "ans": return p.ans
    else: discard
  if not p.take('('): fail("Expected a value or function")
  result = p.expression()
  if not p.take(')'): fail("Missing closing parenthesis")
  if name.len > 0: result = apply(name, result, p.angle)

proc signedPower(p: var Parser): float =
  # The right operand recurses through the sign rule, so 2^-2 and -2^2
  # both work. Every recursive descent into parentheses also crosses here.
  inc p.depth
  if p.depth > MaxDepth: fail("Expression nested too deeply")
  if p.take('-'): result = -p.signedPower()
  elif p.take('+'): result = p.signedPower()
  else:
    result = p.primary()
    while p.take('!'): result = factorial(result)
    if p.take('^'):
      let exponent = p.signedPower()
      if result == 0 and exponent <= 0: fail("Undefined power of zero")
      if result < 0 and floor(exponent) != exponent:
        fail("Fractional power of a negative value")
      result = checked(pow(result, exponent))
  dec p.depth

proc term(p: var Parser): float =
  result = p.signedPower()
  while true:
    if p.take('*'): result = checked(result * p.signedPower())
    elif p.take('/'):
      let divisor = p.signedPower()
      if divisor == 0: fail("Cannot divide by zero")
      result = checked(result / divisor)
    else: break

proc expression(p: var Parser): float =
  result = p.term()
  while true:
    if p.take('+'): result = checked(result + p.term())
    elif p.take('-'): result = checked(result - p.term())
    else: break

proc evaluate*(input: string, unit = DEG, ans = 0.0): float =
  if input.len > MaxInput: fail("Input exceeds 512 bytes")
  var p = Parser(angle: unit, ans: ans, text: input.toLowerAscii
    .replace("π", "pi").replace("−", "-").replace("×", "*").replace("÷", "/"))
  result = checked(p.expression())
  p.space()
  if p.at != p.text.len: fail("Unexpected text after value")

proc display*(x: float): string =
  if x == 0: return "0"
  result = formatFloat(x, ffDefault, 12)
  result.trimZeros()
