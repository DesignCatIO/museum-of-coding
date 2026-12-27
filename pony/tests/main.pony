use "../engine"

actor Main
  let _env: Env
  var _checks: USize = 0

  new create(env: Env) =>
    _env = env
    _expect([2; Add; 3; Multiply; 4; Equals], 20)
    _expect([2; Power; 3; Equals], 8)
    _expect([1; Dot; 2; Dot; 3], 1.23)
    _expect([0; Dot; 5; Sign], -0.5)
    _expect([5; Add; 7; ClearEntry; 2; Equals], 7)
    _expect([5; Add; Divide; 2; Equals; Equals], 2.5)
    _expect([2; Add; 3; Equals; Multiply; 2; Equals], 10)
    _expect([2; Add; 3; Equals; 7], 7)
    _expect([1; 2; 3; Back; Add; 3; Equals], 15)
    _expect([1; 2; Add; 3; Equals], 15)
    _expect([1; 2; Add; 3; Equals; Square; Clear], 0)
    _expect([1; Add; 9; Root; Equals], 4)
    _expect([3; 0; Sin], 0.5)
    _expect([Radians; Pi; Cos], -1)
    _expect([Dot; 5; Asin], 30)
    _expect([1; Acos], 0)
    _expect([1; Atan], 45)
    _expect([Radians; 1; Asin], Arithmetic.pi() / 2)
    _expect([Radians; 0; Acos], Arithmetic.pi() / 2)
    _expect([Radians; 1; Atan; Tan], 1)
    _expect([1; 0; 0; 0; Log10], 3)
    _expect([Euler; Ln], 1)
    _expect([0; Factorial], 1)
    _expect([5; Factorial], 120)
    _expect([1; Divide; 3; Equals; Multiply; 3; Equals], 1)
    _expect([3; Reciprocal; Reciprocal], 3)
    _expect([9; Divide; 0; Equals; 3; Equals], 3)
    _expect([9; Sign; Root; Sign; Root], 3)
    _expect([9; 9; 9; Exp; Back; Back; Square], 81)
    _reject([2; Sign; Root], -2)
    _reject([0; Ln], 0)
    _reject([1; Sign; Log10], -1)
    _reject([2; Asin], 2)
    _reject([2; Sign; Acos], -2)
    _reject([1; Sign; Factorial], -1)
    _reject([Dot; 5; Factorial], 0.5)
    _reject([1; 7; 1; Factorial], 171)
    _reject([0; Reciprocal], 0)
    _reject([9; Divide; 0; Equals], 0)
    _reject([2; Sign; Power; Dot; 5; Equals], 0.5)
    _reject([0; Power; 0; Equals], 0)
    _reject([1; 0; Power; 4; 0; 0; Equals], 400)
    _reject([9; 9; 9; Exp], 999)
    _reject([9; 0; Tan], 90)
    _reject([2; 7; 0; Sign; Tan], -270)
    _reject([Radians; Pi; Divide; 2; Equals; Tan], Arithmetic.pi() / 2)
    _assert(_run([0; Sign]).display() == "0", "negative zero entry")
    _expect([2; Multiply; Sign; Dot; 5; Equals], -1)
    _assert(_run([0; Equals; Sign]).display() == "0", "negative zero")
    _assert(_run([1; 7; 0; Factorial]).display().contains("e+306"), "notation")
    _assert(_run([3; Add; 1; ClearEntry]).pending() == "3 +", "pending CE")
    _assert(_run([9; Divide; 0; Equals]).pending() == "9 ÷", "lost numerator")
    _assert(_run([1; Add; Clear]).pending() == "", "pending AC")
    env.out.print("Completed " + _checks.string() + " checks")

  fun _run(keys: Array[Command]): Calculator =>
    let c = Calculator
    for k in keys.values() do c.press(k) end
    c

  fun ref _assert(ok: Bool, reason: String) =>
    _checks = _checks + 1
    if not ok then
      _env.err.print("Check " + _checks.string() + " failed, " + reason)
      _env.exitcode(1)
    end

  fun ref _expect(keys: Array[Command], result: F64) =>
    let c = _run(keys)
    _assert((c.fault() == "") and ((c.value() - result).abs() < 1e-14),
      "expected " + result.string() + ", got " + c.display() + " " + c.fault())

  fun ref _reject(keys: Array[Command], retained: F64) =>
    let c = _run(keys)
    _assert((c.fault() != "") and (c.value() == retained),
      "expected error retaining " + retained.string() + ", got " + c.display())
