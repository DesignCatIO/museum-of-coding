import std/[math, unittest]
import ../src/[engine, session]

suite "unit dial":
  test "mode choice, explicit conversion and recall":
    var s = Session(input: "180")
    s.unit = RAD
    check s.input == "180"
    s.unit = DEG
    s.submit(converting = true)
    check s.unit == RAD
    check abs(s.ans - PI) < 1e-15
    check s.input == display(PI)
    s.submit(converting = true)
    check s.unit == DEG
    check abs(s.ans - 180) < 1e-13
    s.edit("sin(30)")
    s.submit()
    check abs(s.ans - 0.5) < 1e-14
    s.unit = RAD
    check abs(s.current() - 0.5) < 1e-14
    s.recall()
    check s.unit == DEG
    check s.input == "sin(30)"
    s.recall()
    s.recall()
    check s.unit == RAD
    check s.ans == PI
  test "continuation and a new digit after commit":
    var s = Session(input: "1/3")
    s.submit()
    s.submit()
    check s.history.len == 1
    s.edit("1/3*")
    check s.input == "Ans*"
    s.edit("Ans*3")
    s.submit()
    check s.ans == 1.0
    s.edit("Ans*35")
    check s.input == "5"
  test "errors keep the expression, unit and last good value":
    var s = Session(input: "7")
    s.submit()
    for bad in ["sqrt(-3)", "1/0", "1e308*2", "10^"]:
      s.edit(bad)
      s.submit()
      check s.input == bad
      check s.error.len > 0
      check s.ans == 7
      s.edit("Ans")
      s.submit()
      check s.error == ""
      check s.ans == 7
    s.unit = RAD
    s.edit("1e308")
    s.submit(converting = true)
    check s.unit == RAD
    check s.ans == 7
    check s.error.len > 0
  test "keypad respects selection and character offsets":
    var s = Session(input: "π×8")
    check s.press("5", 2, 3) == 3
    check s.input == "π×5"
    check s.press("⌫", 2, 2) == 1
    check s.input == "π5"
    check s.press("÷", 1, 1) == 2
    s.submit()
    check s.press("+", 3, 3) == 4
    check s.input == "Ans+"
