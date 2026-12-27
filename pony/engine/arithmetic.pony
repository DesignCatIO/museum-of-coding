primitive Arithmetic
  fun pi(): F64 => 3.14159265358979323846

  fun binary(op: Binary, a: F64, b: F64): (F64 | String) =>
    match \exhaustive\ op
    | Add => a + b
    | Subtract => a - b
    | Multiply => a * b
    | Divide =>
      if b == 0 then "Cannot divide by zero" else a / b end
    | Power =>
      if (a == 0) and (b <= 0) then "Undefined power of zero"
      elseif (a < 0) and (b != b.trunc()) then "Use a whole exponent"
      else a.pow(b)
      end
    end

  fun unary(op: Unary, x: F64, degrees: Bool): (F64 | String) =>
    let scale = if degrees then pi() / 180 else F64(1) end
    match \exhaustive\ op
    | Square => x * x
    | Root =>
      if x < 0 then "Root needs x ≥ 0" else x.sqrt() end
    | Reciprocal => binary(Divide, 1, x)
    | Factorial =>
      if (x < 0) or (x != x.trunc()) then return "Use a whole number ≥ 0" end
      if x > 170 then return "Factorial limit is 170" end
      var product: F64 = 1
      var i: F64 = 2
      while i <= x do
        product = product * i
        i = i + 1
      end
      product
    | Ln =>
      if x <= 0 then "Log needs x > 0" else x.log() end
    | Log10 =>
      if x <= 0 then "Log needs x > 0" else x.log10() end
    | Exp => x.exp()
    | Sin | Cos | Tan =>
      let quarter = if degrees then F64(90) else pi() / 2 end
      let turns = x / quarter
      if turns.abs() > 1e9 then return "Angle too large" end
      // Use exact quadrants at axis crossings, including computed multiples of π/2.
      let n = turns.round()
      if (turns - n).abs() <= (1e-15 * n.abs()) then
        let quadrant = n.i64() and 3
        match op
        | Tan =>
          if (quadrant and 1) == 1 then "Tangent undefined" else F64(0) end
        | Sin =>
          if quadrant == 1 then F64(1)
          elseif quadrant == 3 then F64(-1) else F64(0) end
        else
          if quadrant == 0 then F64(1)
          elseif quadrant == 2 then F64(-1) else F64(0) end
        end
      else
        let radians = x * scale
        match op
        | Sin => radians.sin()
        | Cos => radians.cos()
        else radians.tan()
        end
      end
    | Asin | Acos =>
      if x.abs() > 1 then "Use −1 ≤ x ≤ 1"
      elseif op is Asin then x.asin() / scale
      else x.acos() / scale
      end
    | Atan => x.atan() / scale
    end
