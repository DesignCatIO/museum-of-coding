require "spec"
require "../src/calculator"

include Facets

describe Calculator do
  {
    "2+3*4" => 14, "(2+3)*4" => 20, "2^3^2" => 512, "-2^2" => -4,
    "1e-3*1000" => 1, "2^-2" => 0.25, "(-2)^2" => 4, "−.25E+1×4÷2" => -5,
    "sin(30)" => 0.5, "asin(.5)" => 30, "acos(0)" => 90, "atan(1)" => 45,
    "cos(60)" => 0.5, "tan(45)" => 1, "log10(1000)" => 3, "ln(e)" => 1,
    "0!" => 1, "5!" => 120, "fact(3)" => 6, "exp(ln(5))" => 5,
    "sqrt(3+6)" => 3, "sq(inv(2))" => 0.25, "  3. - -2 " => 5,
  }.each do |source, expected|
    it "evaluates #{source}" do
      Calculator.evaluate(source).as(Float64).should be_close(expected, 1e-12)
    end
  end

  it "uses radians for direct and inverse trig" do
    Calculator.evaluate("cos(π)", :rad).as(Float64).should be_close(-1, 1e-12)
    Calculator.evaluate("asin(1)", :rad).as(Float64).should be_close(Math::PI / 2, 1e-12)
    Calculator.evaluate("tan(3*pi/2)", :rad).should be_a(Issue)
    Calculator.evaluate("tan(1000001*pi/2)", :rad).should be_a(Issue)
  end

  it "points to the second decimal using character offsets" do
    Calculator.evaluate("4..2").should eq(Issue.new("Second decimal point", 2, 3))
    Calculator.evaluate("π×4..2").should eq(Issue.new("Second decimal point", 4, 5))
  end

  ["", " ", "2 3", ".", "1e+", "4..2", "2x", "5(", "(4", "2)", "1+",
   "0/0", "1/0", "sqrt(-1)", "inv(0)", "ln(-1)", "log(0)", "asin(2)",
   "acos(-2)", "tan(90)", "tan(-270)", "(-1)!", "2.5!", "171!",
   "1e9999", "1e308*10", "exp(1000)", "0^-1", "0^0", "(-2)^0.5", "system(2)",
   "1" * 513, "-" * 60 + "2", "(" * 60 + "3" + ")" * 60, "2^" * 60 + "2"].each do |source|
    it "rejects #{source[0, 20].inspect}" do
      Calculator.evaluate(source).should be_a(Issue)
    end
  end
end
