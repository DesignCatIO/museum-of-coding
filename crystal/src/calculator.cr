module Facets
  enum Angle
    Deg
    Rad
  end

  # All spans are half-open character offsets, as used by GtkEditable.
  record Issue, message : String, start : Int32, finish : Int32
  alias Result = Float64 | Issue

  private class Invalid < Exception
    getter issue : Issue

    def initialize(@issue)
      super(@issue.message)
    end
  end

  private record Token, text : String, start : Int32, finish : Int32 do
    def reject(message : String) : NoReturn
      raise Invalid.new(Issue.new(message, start, finish))
    end
  end

  private class Scanner
    @chars : Array(Char)
    @pos = 0

    def initialize(source : String)
      @chars = source.chars
    end

    private def current
      @chars[@pos]? || '\0'
    end

    private def digits
      start = @pos
      while current.ascii_number?
        @pos += 1
      end
      @pos - start
    end

    private def number(start)
      count = digits
      if current == '.'
        @pos += 1
        count += digits
        reject_char("Second decimal point") if current == '.'
      end
      reject_at("Decimal needs a digit", start) if count == 0
      if current.in?('e', 'E')
        exponent = @pos
        @pos += 1
        @pos += 1 if current.in?('+', '-', '−')
        reject_at("Exponent needs digits", exponent) if digits == 0
        reject_char("Unexpected decimal point") if current == '.'
      end
    end

    private def reject_char(message)
      raise Invalid.new(Issue.new(message, @pos, @pos + 1))
    end

    private def reject_at(message, start)
      raise Invalid.new(Issue.new(message, start, @pos))
    end

    def read : Token
      while current.whitespace?
        @pos += 1
      end
      start = @pos
      if current.ascii_number? || current == '.'
        number(start)
      elsif current.ascii_letter?
        while current.ascii_alphanumeric?
          @pos += 1
        end
      elsif @pos < @chars.size
        @pos += 1
      end
      text = @chars[start...@pos].join.downcase.tr("−×÷", "-*/")
      Token.new(text, start, @pos)
    end
  end

  class Calculator
    MAX_LENGTH = 512
    MAX_DEPTH  =  48
    @token : Token
    @scanner : Scanner

    def self.evaluate(source : String, angle : Angle = :deg, answer = 0.0) : Result
      if source.size > MAX_LENGTH
        return Issue.new("Limit is #{MAX_LENGTH} characters", MAX_LENGTH, source.size)
      end
      new(source, angle, answer).parse
    rescue error : Invalid
      error.issue
    end

    private def initialize(source, @angle : Angle, @answer : Float64)
      @scanner = Scanner.new(source)
      @token = @scanner.read
    end

    protected def parse
      value = expression(0)
      @token.reject("Unmatched closing parenthesis") if @token.text == ")"
      @token.reject("Unexpected token") unless @token.text.empty?
      value.zero? ? 0.0 : value
    end

    private def advance
      token = @token
      @token = @scanner.read
      token
    end

    private def checked(value : Float64, token : Token)
      token.reject("No real result") if value.nan?
      token.reject("Result too large") unless value.finite?
      value
    end

    private def expression(depth) : Float64
      value = term(depth)
      while @token.text.in?("+", "-")
        op = advance
        rhs = term(depth)
        value = checked(op.text == "+" ? value + rhs : value - rhs, op)
      end
      value
    end

    private def term(depth) : Float64
      value = signed(depth)
      while @token.text.in?("*", "/")
        op = advance
        rhs = signed(depth)
        op.reject("Division by zero") if op.text == "/" && rhs.zero?
        value = checked(op.text == "*" ? value * rhs : value / rhs, op)
      end
      value
    end

    # A power's right operand accepts a sign, so -2^2 and 2^-2 both work.
    private def signed(depth) : Float64
      @token.reject("Nesting too deep") if depth > MAX_DEPTH
      if @token.text.in?("+", "-")
        op = advance
        value = signed(depth + 1)
        return op.text == "-" ? -value : value
      end
      value = atom(depth)
      while @token.text == "!"
        value = factorial(value, advance)
      end
      if @token.text == "^"
        op = advance
        exponent = signed(depth + 1)
        op.reject("Undefined power of zero") if value.zero? && exponent <= 0
        value = checked(value ** exponent, op)
      end
      value
    end

    private def atom(depth) : Float64
      token = advance
      case token.text
      when "pi", "π" then Math::PI
      when "e"       then Math::E
      when "ans"     then @answer
      when "("       then group(token, depth)
      else
        first = token.text[0]?
        if first && (first.ascii_number? || first == '.')
          checked(token.text.to_f64? || token.reject("Number out of range"), token)
        elsif first && first.ascii_letter?
          token.reject("Expected function parentheses") unless @token.text == "("
          checked(call(token, group(advance, depth)), token)
        else
          token.reject("Expected a number or function")
        end
      end
    end

    private def group(opening, depth)
      value = expression(depth + 1)
      opening.reject("Missing closing parenthesis") if @token.text.empty?
      @token.reject("Expected closing parenthesis") unless @token.text == ")"
      advance
      value
    end

    private def factorial(x, token)
      token.reject("Factorial needs a whole number ≥ 0") if x < 0 || x != x.floor
      token.reject("Factorial limit is 170") if x > 170
      (2..x.to_i).reduce(1.0) { |product, n| product * n }
    end

    private def from_radians(x)
      @angle.deg? ? x * (180 / Math::PI) : x
    end

    private def call(token, x) : Float64
      case token.text
      when "sqrt"
        token.reject("Square root needs x ≥ 0") if x < 0
        Math.sqrt(x)
      when "sq" then x * x
      when "inv"
        token.reject("Division by zero") if x.zero?
        1.0 / x
      when "fact" then factorial(x, token)
      when "ln", "log", "log10"
        token.reject("Logarithm needs x > 0") if x <= 0
        token.text == "ln" ? Math.log(x) : Math.log10(x)
      when "exp" then Math.exp(x)
      when "sin", "cos", "tan"
        radians = @angle.deg? ? (x.remainder(360.0) * (Math::PI / 180)) : x
        if token.text == "tan"
          # The rounding error in an odd multiple of pi/2 grows with its magnitude.
          tolerance = Math.max(1e-14, 2 * Float64::EPSILON * radians.abs)
          token.reject("Tangent undefined here") if Math.cos(radians).abs <= tolerance
          Math.tan(radians)
        else
          token.text == "sin" ? Math.sin(radians) : Math.cos(radians)
        end
      when "asin", "acos"
        token.reject("Input must be between −1 and 1") if x.abs > 1
        from_radians(token.text == "asin" ? Math.asin(x) : Math.acos(x))
      when "atan" then from_radians(Math.atan(x))
      else             token.reject("Unknown function")
      end
    end
  end
end
