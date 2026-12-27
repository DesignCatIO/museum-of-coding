package worksheet

sealed trait Angle
case object DEG extends Angle
case object RAD extends Angle

sealed trait Failure { def message: String }
case class Syntax(message: String) extends Failure
case class Domain(message: String) extends Failure
case object Overflow extends Failure { val message = "Number outside the supported range" }
case object ZeroDivisor extends Failure { val message = "Cannot divide by zero" }

object Engine {
  val MaxLength = 256
  private val MaxDepth = 40
  private type Result[A] = Either[Failure, A]

  private sealed trait Token
  private case class Number(value: Double) extends Token
  private case class Name(value: String) extends Token
  private case class Mark(value: Char) extends Token
  private case object End extends Token

  private sealed trait Expr
  private case class Literal(value: Double) extends Expr
  private case object Answer extends Expr
  private case class Call(name: String, arg: Expr) extends Expr
  private case class Binary(op: Char, left: Expr, right: Expr) extends Expr

  private val decimal = """(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?""".r
  private val identifier = """[a-zA-Z]+[0-9]*""".r

  private def tokens(input: String): Result[Vector[Token]] = {
    val out = Vector.newBuilder[Token]
    var rest = input.replace('−', '-').replace('×', '*').replace('÷', '/')
    while (rest.nonEmpty) {
      val first = rest.head
      if (first.isWhitespace) rest = rest.tail
      else if ("()+-*/^!".contains(first)) {
        out += Mark(first)
        rest = rest.tail
      } else if (first == 'π') {
        out += Name("pi")
        rest = rest.tail
      } else decimal.findPrefixOf(rest) match {
        case Some(text) =>
          val n = text.toDouble
          if (!n.isFinite || (n == 0 && text.takeWhile(c => c != 'e' && c != 'E').exists(c => c >= '1' && c <= '9')))
            return Left(Overflow)
          out += Number(n)
          rest = rest.drop(text.length)
        case None => identifier.findPrefixOf(rest) match {
          case Some(word) =>
            out += Name(word.toLowerCase(java.util.Locale.ROOT))
            rest = rest.drop(word.length)
          case None => return Left(Syntax(s"Unexpected character ‘$first’"))
        }
      }
    }
    Right(out.result() :+ End)
  }

  private class Parser(stream: Vector[Token]) {
    private var pos = 0
    private def peek: Token = stream(pos)
    private def take(): Token = { pos += 1; stream(pos - 1) }

    def parse(): Result[Expr] = expression(0, 0).flatMap { expr =>
      if (peek == End) Right(expr) else Left(Syntax("Unexpected input after expression"))
    }

    private def grouped(depth: Int): Result[Expr] =
      expression(0, depth + 1).flatMap { inner =>
        if (take() == Mark(')')) Right(inner) else Left(Syntax("Missing closing parenthesis"))
      }

    // Left-associative operators require a strictly higher precedence on the right.
    private val binding = Map('+' -> 1, '-' -> 1, '*' -> 2, '/' -> 2, '^' -> 4)

    private def expression(min: Int, depth: Int): Result[Expr] = {
      if (depth > MaxDepth) return Left(Syntax(s"Limit nesting to $MaxDepth levels"))
      var left: Result[Expr] = take() match {
        case Number(n) => Right(Literal(n))
        case Name("ans") => Right(Answer)
        case Name("pi") => Right(Literal(math.Pi))
        case Name("e") => Right(Literal(math.E))
        case Name(fn) if peek == Mark('(') =>
          take()
          grouped(depth).map(Call(fn, _))
        case Name(_) => Left(Syntax("Unknown name or missing function argument"))
        case Mark('(') => grouped(depth)
        case Mark('-') => expression(3, depth + 1).map(Call("negate", _))
        case Mark('+') => expression(3, depth + 1)
        case _ => Left(Syntax("Expected a number, constant or function"))
      }
      while (left.isRight) peek match {
        case Mark('!') =>
          take()
          left = left.map(Call("fact", _))
        case Mark(op) if binding.get(op).exists(_ >= min) =>
          take()
          val floor = if (op == '^') binding(op) else binding(op) + 1
          val rhs = expression(floor, depth + 1)
          left = left.flatMap(a => rhs.map(Binary(op, a, _)))
        case _ => return left
      }
      left
    }
  }

  private def checked(x: Double): Result[Double] =
    if (x.isNaN) Left(Domain("No real result for these arguments"))
    else if (x.isInfinity) Left(Overflow)
    else Right(if (x == 0) 0.0 else x)

  private def binary(op: Char, x: Double, y: Double): Result[Double] = op match {
    case '+' => checked(x + y)
    case '-' => checked(x - y)
    case '*' => checked(x * y)
    case '/' if y == 0 => Left(ZeroDivisor)
    case '/' => checked(x / y)
    case '^' if x == 0 && y <= 0 => Left(Domain("Zero requires a positive power"))
    case '^' => checked(math.pow(x, y))
  }

  private def function(fn: String, x: Double, mode: Angle): Result[Double] = {
    def inverse(radians: Double) = checked(if (mode == DEG) math.toDegrees(radians) else radians)
    def radians = if (mode == DEG) math.toRadians(x % 360) else x
    def quarter = if (mode == DEG) 90.0 else math.Pi / 2
    def oddQuarter = {
      val distance = math.abs(math.abs(x % (quarter * 2)) - quarter)
      distance == 0 || (mode == RAD && distance <= math.ulp(x))
    }
    fn match {
      case "sin" | "cos" | "tan" if math.abs(x) > 1e12 => Left(Domain("Angle exceeds the 10^12 limit"))
      case "negate" => checked(-x)
      case "sq" | "square" => checked(x * x)
      case "sqrt" if x < 0 => Left(Domain("Square root requires a nonnegative input"))
      case "sqrt" => checked(math.sqrt(x))
      case "inv" => binary('/', 1, x)
      case "fact" if x < 0 || !x.isWhole => Left(Domain("Factorial requires a nonnegative integer"))
      case "fact" if x > 170 => Left(Overflow)
      case "fact" => checked((2 to x.toInt).foldLeft(1.0)(_ * _))
      case "log" | "ln" | "log10" if x <= 0 => Left(Domain("Logarithms require a positive input"))
      case "log" | "log10" => checked(math.log10(x))
      case "ln" => checked(math.log(x))
      case "exp" => checked(math.exp(x))
      case "sin" => checked(if (x % (2 * quarter) == 0) 0 else math.sin(radians))
      case "cos" => checked(if (oddQuarter) 0 else math.cos(radians))
      case "tan" if oddQuarter => Left(Domain("Tangent is undefined at odd quarter-turns"))
      case "tan" => checked(if (x % (2 * quarter) == 0) 0 else math.tan(radians))
      case "asin" => inverse(math.asin(x))
      case "acos" => inverse(math.acos(x))
      case "atan" => inverse(math.atan(x))
      case _ => Left(Syntax("Unknown function"))
    }
  }

  def evaluate(input: String, mode: Angle = DEG, ans: Option[Double] = None): Either[Failure, Double] = {
    def eval(expr: Expr): Result[Double] = expr match {
      case Literal(n) => Right(n)
      case Answer => ans.toRight(Domain("Ans needs an earlier result"))
      case Call(name, arg) => eval(arg).flatMap(function(name, _, mode))
      case Binary(op, a, b) => for {
        x <- eval(a)
        y <- eval(b)
        result <- binary(op, x, y)
      } yield result
    }
    if (input.length > MaxLength) Left(Syntax(s"Limit expressions to $MaxLength characters"))
    else tokens(input).flatMap(ts => new Parser(ts).parse()).flatMap(eval)
  }

  def display(n: Double): String = {
    val rounded = java.math.BigDecimal.valueOf(n).round(new java.math.MathContext(14)).stripTrailingZeros()
    if (math.abs(n) >= 1e14 || math.abs(n) < 1e-6) rounded.toString
    else rounded.toPlainString
  }
}
