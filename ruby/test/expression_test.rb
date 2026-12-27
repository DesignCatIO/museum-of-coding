# frozen_string_literal: true

require_relative "../lib/expression"

def check(input, expected, **context)
  result = Expression.new(input, **context).calculate
  tolerance = [1, expected.abs].max * 1e-12
  raise "#{input} gave #{result}, expected #{expected}" unless (result - expected).abs <= tolerance
end

{
  "2+3*4" => 14, "(2+3)*4" => 20, "2^3^2" => 512, "-2^2" => -4,
  "2^-3" => 0.125, "(-2)^3" => -8, "1e-3*1000" => 1,
  "+.5E+1 − 3. × 4 ÷ 2" => -1, "1.e3" => 1000,
  "sin(30)" => 0.5, "asin(.5)" => 30, "acos(-1)" => 180,
  "atan(1)" => 45, "tan(45)" => 1, "log10(1000)" => 3, "ln(e)" => 1,
  "0!" => 1, "5!" => 120, "fact(3)" => 6, "2^3!" => 64,
  "sqrt(square(-9))" => 9, "inv(exp(ln(2)))" => 0.5
}.each { |input, expected| check(input, expected) }
check("cos(π)", -1, angle: :rad)
check("asin(0.5)", Math::PI / 6, angle: :rad)
check("sin(pi/2)", 1, angle: :rad)
check("Ans*2", -8, ans: -4.0)
raise "negative zero" unless Expression.new("-0").calculate.to_s == "0.0"

def reject(input, **context)
  Expression.new(input, **context).calculate
  raise "Accepted #{input.inspect}"
rescue Expression::Error
  # Expected a user-correctable diagnostic.
end

["", "42!1", "1 xyz", "sin(", "(2", "1..2", "2.3.4", "4+", "2**2",
 "1e", "3)", "2pi", "1 2", "sqrt(-1)", "ln(0)", "log10(-2)", "asin(2)",
 "acos(-2)", "inv(0)", "1/0", "(-1)!", "2.5!", "171!", "0^-2", "0^0",
 "(-1)^.1", "1e999", "1e308*10", "exp(1000)", "10^999", "tan(90)",
 "tan(-270)", "tan(450)", "cos(1e99)", "exit(0)", "1;2", "1" * 513,
 "-" * 50 + "1", "(" * 49 + "1" + ")" * 49, "2^" * 49 + "1"].each { |input| reject(input) }
reject("tan(3*pi/2)", angle: :rad)
puts "Expression checks passed"
