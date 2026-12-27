#include once "crt/stdio.bi"

const piValue as double = 3.14159265358979323846
const minNormal as double = 2.2250738585072014e-308
const maxNumber as double = 1.7976931348623157e308

type Calculator
    x as double
    accumulator as double
    pending as string
    entry as string
    waiting as boolean
    radians as boolean
    shifted as boolean
    problem as string
    trace as string
end type

function formatted(byval x as double) as string
    if x = 0 then return "0"
    dim buf as zstring * 40
    sprintf(buf, "%.12G", x)
    return buf
end function

function readout(byref c as Calculator) as string
    if c.problem <> "" and c.pending <> "" then return formatted(c.accumulator)
    if c.entry <> "" then return c.entry
    return formatted(c.x)
end function

' Commit a computed value only after checking the real Double result.
private function storeNumber(byref c as Calculator, byval x as double, _
                             byval nonzero as boolean) as boolean
    if not (abs(x) <= maxNumber) then
        c.problem = "OVERFLOW"
    elseif abs(x) < minNormal and (nonzero or x <> 0) then
        c.problem = "UNDERFLOW"
    else
        c.x = x
        c.entry = ""
        c.waiting = false
        return true
    end if
    return false
end function

private sub unary(byref c as Calculator, byval key as string)
    dim as double x = c.x, y
    dim as boolean nonzero = false
    select case key
    case "PI"
        y = piValue
    case "e"
        y = exp(1.0)
    case "SQR"
        y = x*x
        nonzero = x <> 0
    case "ROOT"
        if x < 0 then c.problem = "ROOT DOMAIN": exit sub
        y = sqr(x)
    case "INV"
        if x = 0 then c.problem = "DIVIDE BY ZERO": exit sub
        y = 1/x
    case "FACT"
        if x < 0 or x <> fix(x) then c.problem = "INTEGER >= 0 ONLY": exit sub
        if x > 170 then c.problem = "OVERFLOW": exit sub
        y = 1
        for i as integer = 2 to cint(x)
            y *= i
        next
    case "LN", "LOG"
        if x <= 0 then c.problem = "LOG DOMAIN": exit sub
        y = log(x)
        if key = "LOG" then y /= log(10.0)
    case "EXP"
        y = exp(x)
        nonzero = true
    case "SIN", "COS", "TAN"
        dim a as double = iif(c.radians, x, x * (piValue / 180))
        if abs(a) > 1e8 then c.problem = "ANGLE RANGE": exit sub
        select case key
        case "SIN"
            y = sin(a)
        case "COS"
            y = cos(a)
        case "TAN"
            if abs(cos(a)) <= 1e-14 * (1 + abs(a)) then
                c.problem = "TAN UNDEFINED"
                exit sub
            end if
            y = tan(a)
        end select
    case "ASIN", "ACOS", "ATAN"
        if key <> "ATAN" and abs(x) > 1 then c.problem = "TRIG DOMAIN": exit sub
        select case key
        case "ASIN"
            y = asin(x)
        case "ACOS"
            y = acos(x)
        case "ATAN"
            y = atn(x)
        end select
        if not c.radians then y *= 180 / piValue
    case else
        exit sub
    end select
    if storeNumber(c, y, nonzero) then
        c.trace = key & "(" & formatted(x) & ")"
        if key = "e" or key = "PI" then c.trace = key
    end if
end sub

private sub combine(byref c as Calculator)
    dim as double a = c.accumulator, b = c.x, y
    dim as boolean nonzero = false
    select case c.pending
    case "+"
        y = a+b
    case "-"
        y = a-b
    case "*"
        y = a*b
        nonzero = a <> 0 and b <> 0
    case "/"
        if b = 0 then c.problem = "DIVIDE BY ZERO": exit sub
        y = a/b
        nonzero = a <> 0
    case "^"
        if (a < 0 and b <> fix(b)) or (a = 0 and b <= 0) then
            c.problem = "POWER DOMAIN"
            exit sub
        end if
        y = a^b
        nonzero = a <> 0
    end select
    if storeNumber(c, y, nonzero) then
        c.trace = formatted(a) & " " & c.pending & " " & formatted(b) & " ="
    end if
end sub

private sub editEntry(byref c as Calculator, byref key as string)
    select case key
    case "DEL"
        if c.entry = "" then exit sub
        c.entry = left(c.entry, len(c.entry)-1)
        if c.entry = "" or c.entry = "-" then c.entry = "0"
    case "CE"
        c.entry = "0"
    case "NEG"
        if c.entry = "" and not c.waiting then
            if c.x <> 0 then c.x = -c.x
            c.trace = ""
            exit sub
        end if
        if c.waiting then c.entry = "0"
        if left(c.entry, 1) = "-" then
            c.entry = mid(c.entry, 2)
        else
            c.entry = "-" & c.entry
        end if
    case "."
        if instr(c.entry, ".") then exit sub
        if c.entry = "" then c.entry = "0"
        c.entry &= "."
    case else
        if c.entry = "0" or c.entry = "-0" then c.entry = left(c.entry, len(c.entry)-1)
        dim digits as string = ltrim(c.entry, "-")
        if len(digits) - abs(instr(digits, ".") > 0) >= 12 then exit sub
        c.entry &= key
    end select
    c.trace = ""
    c.x = val(c.entry)
    c.waiting = false
end sub

sub press(byref c as Calculator, byval key as string)
    select case key
    case "2ND"
        c.shifted = not c.shifted
        exit sub
    case "SIN", "COS", "TAN"
        if c.shifted then key = "A" & key
    end select
    c.shifted = false

    if key = "AC" then
        dim blank as Calculator
        blank.radians = c.radians
        c = blank
        exit sub
    end if
    if key = "MODE" then
        c.radians = not c.radians
        c.trace = ""
        exit sub
    end if

    if c.problem <> "" then
        select case key
        case "0" to "9", ".", "PI", "e"
            c.entry = ""
        case "DEL", "NEG", "CE"
            ' Let the user edit the offending operand.
        case else
            exit sub
        end select
        c.problem = ""
    end if

    select case key
    case "0" to "9", ".", "DEL", "CE", "NEG"
        editEntry(c, key)
    case "+", "-", "*", "/", "^", "="
        if c.pending <> "" and not c.waiting then
            combine(c)
            if c.problem <> "" then exit sub
        elseif key = "=" and c.waiting then
            exit sub
        end if
        c.entry = ""
        c.waiting = key <> "="
        c.pending = iif(c.waiting, key, "")
        c.accumulator = c.x
    case else
        unary(c, key)
    end select
end sub
