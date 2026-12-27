# frozen_string_literal: true

class Expression
  class Error < StandardError; end

  MAX_LENGTH = 512
  MAX_DEPTH = 48
  NUMBER = /(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?/i
  TOKEN = /#{NUMBER}|[a-z][a-z0-9]*|\S/i

  def initialize(input, angle: :deg, ans: 0.0)
    raise Error, "Limit input to #{MAX_LENGTH} characters" if input.size > MAX_LENGTH

    @tokens = input.tr("−×÷", "-*/").downcase.scan(TOKEN)
    @degrees = angle == :deg
    @ans = ans
  end

  def calculate
    result = sum(0)
    raise Error, "Unexpected text after expression" unless @tokens.empty?

    result.zero? ? 0.0 : result
  end

  private

  def take(token)
    @tokens.shift if @tokens.first == token
  end

  def finite(value)
    raise Error, "Number outside the supported range" unless value.finite?

    value
  end

  def sum(depth)
    value = product(depth)
    while (op = take("+") || take("-"))
      term = product(depth)
      value = finite(op == "+" ? value + term : value - term)
    end
    value
  end

  def product(depth)
    value = signed(depth)
    while (op = take("*") || take("/"))
      factor = signed(depth)
      value = finite(op == "*" ? value * factor : divide(value, factor))
    end
    value
  end

  # Recurse through the exponent so -2^2 is -(2^2) and 2^-3 is legal.
  def signed(depth)
    raise Error, "Too many nested operations" if depth > MAX_DEPTH
    return -signed(depth + 1) if take("-")
    return signed(depth + 1) if take("+")

    value = primary(depth)
    value = factorial(value) while take("!")
    return value unless take("^")

    exponent = signed(depth + 1)
    raise Error, "Negative base needs a whole exponent" if value.negative? && exponent != exponent.truncate
    raise Error, "Undefined power of zero" if value.zero? && exponent <= 0

    finite(value**exponent)
  end

  def primary(depth)
    token = @tokens.shift
    case token
    when /\A#{NUMBER}\z/
      finite(Float(token.sub(/\.(?=e|$)/, ".0")))
    when "ans" then @ans
    when "pi", "π" then Math::PI
    when "e" then Math::E
    when "(" then group(depth)
    when /\A[a-z]/
      raise Error, "Use parentheses for functions" unless take("(")

      finite(function(token, group(depth)))
    else
      raise Error, "Expected a number, name or parenthesis"
    end
  end

  def group(depth)
    value = sum(depth + 1)
    raise Error, "Missing closing parenthesis" unless take(")")

    value
  end

  def divide(left, right)
    raise Error, "Cannot divide by zero" if right.zero?

    left / right
  end

  def factorial(x)
    unless x.between?(0, 170) && x == x.truncate
      raise Error, "Factorial needs a whole number from 0 to 170"
    end

    (2..x.to_i).reduce(1, :*).to_f
  end

  def function(name, x)
    case name
    when "sqrt" then Math.sqrt(x)
    when "square" then x * x
    when "inv" then divide(1.0, x)
    when "fact" then factorial(x)
    when "ln", "log10", "log"
      raise Error, "Logarithms need a positive number" unless x.positive?

      name == "ln" ? Math.log(x) : Math.log10(x)
    when "exp" then Math.exp(x)
    when "sin", "cos", "tan"
      radians = @degrees ? x * (Math::PI / 180) : x
      raise Error, "Angle exceeds one billion radians" if radians.abs > 1e9

      if name == "tan" && Math.cos(radians).abs <= [1, radians.abs].max * 1e-15
        raise Error, "Tangent undefined at this angle"
      end
      Math.public_send(name, radians)
    when "asin", "acos", "atan"
      radians = Math.public_send(name, x)
      @degrees ? radians * (180 / Math::PI) : radians
    else
      raise Error, "Unknown function"
    end
  rescue Math::DomainError
    raise Error, "Value outside the domain of #{name}"
  end
end
