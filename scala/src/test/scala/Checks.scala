package worksheet

object Checks {
  def main(args: Array[String]): Unit = {
    def check(text: String, expected: Double, mode: Angle = DEG): Unit = {
      val result = Engine.evaluate(text, mode)
      assert(result.exists(x => math.abs(x - expected) <= 1e-12 * math.max(1, math.abs(expected))),
        s"$text in $mode gave $result instead of $expected")
    }
    check("2+3*4", 14)
    check("(2+3)*4", 20)
    check("2^3^2", 512)
    check("-2^2", -4)
    check("2^-2", 0.25)
    check("1e-3*1000", 1)
    check("−.75 × +2.0 ÷ .5", -3)
    check("sin(30)", 0.5)
    check("cos(π)", -1, RAD)
    check("asin(0.5)", 30)
    check("atan(1)", math.Pi / 4, RAD)
    check("acos(-1)", 180)
    check("tan(45)", 1)
    check("log10(1000)", 3)
    check("ln(e)", 1)
    check("log(exp(ln(100)))", 2)
    check("sq(sqrt(9))+inv(2)", 9.5)
    check("0!", 1)
    check("5!", 120)
    check("2^3!", 64)
    check("fact(5)", 120)
    check("1" + "+1" * 127, 128)
    Seq("", "1.2.3", "2pi", "1e-", "4+", "1)", "x(3)", "(2", "1 garbage",
      "1;2", "1/0", "inv(0)", "(-1)!", "1.5!", "171!", "sqrt(-1)", "asin(1.1)",
      "ln(0)", "log(-1)", "(-1)^0.5", "tan(-270)", "exp(800)", "1e309", "1e-999",
      "2^1024", "Ans", "1" * 257, "-" * 41 + "1", "(" * 41 + "1" + ")" * 41
    ).foreach(s => assert(Engine.evaluate(s).isLeft, s"Accepted $s"))
    assert(Engine.evaluate("tan(3*pi/2)", RAD).isLeft)
    assert(Engine.evaluate("tan(11*pi/2)", RAD).isLeft)
    assert(Engine.evaluate("2/0") == Left(ZeroDivisor))
    assert(Engine.evaluate("1e308 * 10") == Left(Overflow))
    assert(Engine.display(-0.0) == "0")
    assert(Engine.display(1e120) == "1E+120")
    println("Engine checks passed")
    worksheetChecks()
  }

  private def worksheetChecks(): Unit = {
    val first = Sheet().replace(0, 0, "9^0.5").submit
    val editing = first.revise(0)
    val partial = editing.replace(0, 1, "1")
    assert(partial.undo == editing && partial.undo.undo == editing)
    val second = partial.replace(1, 1, "6").submit
    assert(second.rows.map(_.value) == Vector(3, 4))
    assert(second.previous.isEmpty && second.submit == second)
    val continued = second.replace(1, 1, "/3").submit
    assert(continued.rows.last.expression == "Ans/3")
    assert(continued.answer.contains(4.0 / 3))
    assert(continued.revise(2).submit.answer == continued.answer)
    assert(continued.clear.undo == continued)
    val fresh = second.replace(1, 1, "9")
    assert(fresh.entry.text == "9")
    for (invalid <- Seq("sqrt(-1)", "1/0", "exp(1000)", "5+")) {
      val failed = fresh.replace(0, 1, invalid).submit
      assert(failed.error.nonEmpty && failed.entry.text == invalid)
      assert(failed.rows == second.rows && failed.answer == second.answer)
      val recovered = failed.replace(0, invalid.length, "Ans+1").submit
      assert(recovered.answer.contains(5) && recovered.error.isEmpty)
    }
    println("Worksheet checks passed")
  }
}
