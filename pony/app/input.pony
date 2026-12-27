use "../engine"

primitive Keys
  fun all(): Array[Command] val =>
    [ Sin;  Cos;   Tan;  ClearEntry; Back; Clear
      Asin; Acos;  Atan; Square;     Root; Divide
      Ln;   Log10; 7;    8;          9;    Multiply
      Exp;  Power; 4;    5;          6;    Subtract
      Reciprocal; Factorial; 1; 2;   3;    Add
      Pi;   Euler; Sign; 0;          Dot;  Equals
      Degrees; Radians ]

  fun bounds(i: USize): Rect =>
    if i >= 36 then Rect(727 + ((i.i32() - 36) * 64), 18, 64, 34)
    else Rect(330 + ((i.i32() % 6) * 89), 204 + ((i.i32() / 6) * 65), 80, 56)
    end

  fun hit(x: I32, y: I32): USize =>
    var i: USize = 0
    while i < 38 do
      if bounds(i).contains(x, y) then return i end
      i = i + 1
    end
    38

  fun shortcut(sym: I32, shift: Bool): (Command | None) =>
    // Keycodes include the SDL scancode mask (1 << 30) for the numeric pad.
    if (sym >= 0x40000059) and (sym <= 0x40000061) then
      return (sym - 0x40000058).u8()
    end
    if shift then
      match sym
      | '8' => return Multiply
      | '6' => return Power
      | '1' => return Factorial
      | 's' => return Asin
      | 'c' => return Acos
      | 't' => return Atan
      end
    end
    if (sym >= '0') and (sym <= '9') then return (sym - '0').u8() end
    match sym
    | 0x40000062 => U8(0)
    | '.' | ',' | 0x40000063 => Dot
    | '+' | 0x40000057 => Add
    | '-' | 0x40000056 => Subtract
    | '*' | 'x' | 0x40000055 => Multiply
    | '/' | 0x40000054 => Divide
    | '^' => Power
    | '=' => if shift then Add else Equals end
    | 13 | 0x40000058 | 0x40000067 => Equals
    | 27 => Clear
    | 127 => ClearEntry
    | 8 => Back
    | 0x40000042 => Sign
    | 's' => Sin
    | 'c' => Cos
    | 't' => Tan
    | 'p' => Pi
    | 'e' => Euler
    | 'd' => Degrees
    | 'r' => Radians
    | '!' => Factorial
    end
