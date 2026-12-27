use "format"

class Calculator
  """Owned by one event actor. The editable decimal is never a rounded result."""
  var _x: F64 = 0
  var _left: F64 = 0
  var _pending: (Binary | None) = None
  var _input: String = ""
  var _waiting: Bool = false
  var _degrees: Bool = true
  var _fault: String = ""

  fun value(): F64 => _x
  fun degrees(): Bool => _degrees
  fun fault(): String => _fault
  fun display(): String =>
    if _input == "-0" then "0"
    elseif _input.size() > 0 then _input
    else _format(_x)
    end

  fun _format(x: F64): String =>
    if x == 0 then "0" else Format.float[F64](x where prec = 12) end

  fun pending(): String =>
    match _pending
    | let op: Binary =>
      _format(_left) + " " + (if op is Power then "^" else Label(op) end)
    else ""
    end

  fun ref press(c: Command) =>
    let failed = _fault != ""
    _fault = ""
    match \exhaustive\ c
    | Clear =>
      _pending = None
      _left = 0
      _result(0)
    | ClearEntry => _result(0)
    | Degrees => _degrees = true
    | Radians => _degrees = false
    | Pi => _result(Arithmetic.pi())
    | Euler => _result(F64(1).exp())
    | let digit: U8 =>
      if digit > 9 then return end
      if failed then _input = "" end
      if _input.size() < 16 then
        if _input == "0" then _input = ""
        elseif _input == "-0" then _input = "-"
        end
        _edit(_input + digit.string())
      end
    | Dot =>
      if failed or (_input == "") then _edit("0.")
      elseif (not _input.contains(".")) and (_input.size() < 16) then
        _edit(_input + ".")
      end
    | Back =>
      if _input.size() > 0 then
        let shorter: String = _input.substring(0, -1)
        if (shorter == "") or (shorter == "-") then _result(0)
        else _edit(shorter)
        end
      end
    | Sign =>
      if _waiting then _edit("-0")
      elseif _input == "" then _result(-_x)
      elseif _input.at("-") then _edit(_input.substring(1))
      else _edit("-" + _input)
      end
    | let u: Unary => _result(Arithmetic.unary(u, _x, _degrees))
    | let op: Binary =>
      if (not _waiting) and (not _finish()) then return end
      _left = _x
      _pending = op
      _input = ""
      _waiting = true
    | Equals =>
      if not _waiting then _finish() end
    end

  fun ref _edit(s: String) =>
    try
      _x = s.f64()?
      _input = s
      _waiting = false
    else
      _fault = "Invalid entry"
    end

  fun ref _finish(): Bool =>
    match _pending
    | let op: Binary => _result(Arithmetic.binary(op, _left, _x))
    else _result(_x)
    end
    if _fault != "" then return false end
    _pending = None
    true

  fun ref _result(answer: (F64 | String)) =>
    // Commit only successful operations. Leave both registers intact on error.
    match answer
    | let msg: String => _fault = msg
    | let x: F64 =>
      if not x.finite() then _fault = "Overflow"
      else
        _x = if x == 0 then 0 else x end
        _input = ""
        _waiting = false
      end
    end
