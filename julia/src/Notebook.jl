module Notebook

using Printf

export Angle, DEG, RAD, Sheet, Row, calculate, submit!, edit!, clear!, recall,
       exact, decimal, CalcError, MAX_INPUT

@enum Angle DEG RAD
const Exact = Rational{BigInt}
const Value = Union{Exact,Float64}
const MAX_INPUT = 256
const MAX_DEPTH = 32

struct CalcError <: Exception
    message::String
end
fail(message) = throw(CalcError(message))

struct Row
    expression::String
    mode::Angle
    value::Value
end

mutable struct Sheet
    rows::Vector{Row}
    mode::Angle
    draft::String
    committed::Bool
    error::String
end
Sheet() = Sheet(Row[], DEG, "", false, "")

exact(x::Float64) = ""
exact(x::Exact) = isinteger(x) ? string(numerator(x)) : "$(numerator(x))//$(denominator(x))"
decimal(x::Value) = iszero(x) ? "0" : @sprintf("%.13g", Float64(x))

function checked(x::Value)
    if x isa Exact
        max(ndigits(numerator(x), base=2), ndigits(denominator(x), base=2)) <= 4096 ||
            fail("Exact result exceeds 4096 bits")
    end
    f = Float64(x)
    isfinite(f) || fail("Overflow — reduce the magnitude")
    iszero(f) && !iszero(x) && fail("Result is too small")
    return x
end

# Exact arithmetic survives division and integer powers. Irrational roots and
# non-integral exponents cross the floating-point boundary explicitly.
combine(op, x::Exact, y::Exact) = op(x, y)
combine(op, x::Value, y::Value) = op(Float64(x), Float64(y))

function power(x::Value, y::Value)
    iszero(x) && y < 0 && fail("Cannot divide by zero")
    x < 0 && !isinteger(y) && fail("Negative base needs an integer exponent")
    return Float64(x) ^ Float64(y)
end

function power(x::Exact, y::Exact)
    isinteger(y) || return power(Float64(x), Float64(y))
    iszero(x) && y < 0 && fail("Cannot divide by zero")
    abs(y) <= 4096 || fail("Integer exponent exceeds 4096")
    return x ^ Int(y)
end

root(x::Float64) = sqrt(x)
function root(x::Exact)
    n, d = numerator(x), denominator(x)
    a, b = isqrt(n), isqrt(d)
    return a*a == n && b*b == d ? a//b : root(Float64(x))
end

function fact(x::Value)
    isinteger(x) && 0 <= x <= 170 || fail("Factorial needs an integer from 0 to 170")
    return factorial(BigInt(x)) // big(1)
end

function call(name, x::Value, mode::Angle)
    if name == "sqrt"
        x >= 0 || fail("Square root needs a nonnegative value")
        return root(x)
    elseif name == "inv"
        iszero(x) && fail("Cannot divide by zero")
        return inv(x)
    elseif name == "fact"
        return fact(x)
    elseif name == "square"
        return x * x
    end
    f = Float64(x)
    if name in ("sin", "cos", "tan")
        abs(f) <= 1e12 || fail("Angle exceeds 10¹²")
        if name == "tan"
            turns = mode == DEG ? f/90 : f/(π/2)
            abs(turns - round(turns)) <= 2eps(turns) && isodd(round(Int, turns)) &&
                fail("Tangent is undefined at this angle")
            return mode == DEG ? tand(f) : tan(f)
        end
        name == "sin" && return mode == DEG ? sind(f) : sin(f)
        return mode == DEG ? cosd(f) : cos(f)
    elseif name in ("asin", "acos", "atan")
        name != "atan" && abs(x) > 1 && fail("Use a value from −1 to 1")
        rad = name == "asin" ? asin(f) : name == "acos" ? acos(f) : atan(f)
        return mode == DEG ? rad2deg(rad) : rad
    elseif name in ("log", "log10", "ln")
        x > 0 || fail("Logarithms need a positive value")
        return name == "ln" ? log(f) : log10(f)
    elseif name == "exp"
        return exp(f)
    end
    fail("Unknown function")
end

mutable struct Parser
    text::String
    pos::Int
    sheet::Sheet
end

function peek(p::Parser)
    while p.pos <= lastindex(p.text) && isspace(p.text[p.pos])
        p.pos += 1
    end
    return p.pos > lastindex(p.text) ? nothing : p.text[p.pos]
end

# The caller normalizes symbols and checks for ASCII before scanning.
function token!(p, pattern)
    m = match(pattern, p.text, p.pos)
    isnothing(m) && fail("Expected a number or function")
    p.pos += length(m.match)
    return m.match
end

function literal(s)
    parts = split(lowercase(s), 'e')
    exponent = length(parts) == 1 ? 0 : tryparse(Int, parts[2])
    !isnothing(exponent) && -324 <= exponent <= 324 || fail("Exponent outside ±324")
    dot = findfirst(==('.'), parts[1])
    scale = isnothing(dot) ? 0 : length(parts[1]) - dot
    digits = parse(BigInt, replace(parts[1], "." => ""))
    return (digits // big(1)) * (big(10) // big(1)) ^ (exponent - scale)
end

function reference(p, n)
    !isnothing(n) && 1 <= n <= length(p.sheet.rows) || fail("Output is unavailable")
    return p.sheet.rows[n].value
end

function group!(p, depth)
    peek(p) == '(' || fail("Expected an opening parenthesis")
    p.pos += 1
    x = expression!(p, 0, depth + 1)
    peek(p) == ')' || fail("Missing closing parenthesis")
    p.pos += 1
    return x
end

function prefix!(p, depth)
    c = peek(p)
    isnothing(c) && fail("Missing operand")
    if c in ('+', '-')
        p.pos += 1
        x = expression!(p, 3, depth + 1)
        return c == '-' ? -x : x
    elseif c == '('
        return group!(p, depth)
    elseif isdigit(c) || c == '.'
        return literal(token!(p, r"\G(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE][+-]?[0-9]+)?"))
    end
    name = lowercase(token!(p, r"\G[A-Za-z][A-Za-z0-9]*"))
    name == "pi" && return Float64(π)
    name == "e" && return exp(1.0)
    name == "ans" && return reference(p, length(p.sheet.rows))
    startswith(name, "out") && return reference(p, tryparse(Int, name[4:end]))
    return call(name, group!(p, depth), p.sheet.mode)
end

const OPERATORS = Dict('+' => (+), '-' => (-), '*' => (*), '/' => (/))
function expression!(p, level, depth)
    depth <= MAX_DEPTH || fail("Expression nested too deeply")
    x = checked(prefix!(p, depth))
    while true
        op = peek(p)
        if op == '!'
            p.pos += 1
            x = checked(fact(x))
            continue
        end
        priority = op in ('+', '-') ? 1 : op in ('*', '/') ? 2 : op == '^' ? 3 : -1
        priority < level && return x
        p.pos += 1
        y = expression!(p, op == '^' ? priority : priority + 1, depth + 1)
        op == '/' && iszero(y) && fail("Cannot divide by zero")
        x = checked(op == '^' ? power(x, y) : combine(OPERATORS[op], x, y))
    end
end

function calculate(text, sheet=Sheet())
    length(text) <= MAX_INPUT || fail("Use at most $MAX_INPUT characters")
    normalized = replace(text, 'π'=>"pi", '−'=>'-', '×'=>'*', '÷'=>'/')
    isascii(normalized) || fail("Unsupported character")
    p = Parser(normalized, 1, sheet)
    x = expression!(p, 0, 0)
    isnothing(peek(p)) || fail("Unexpected input at position $(p.pos)")
    return x
end

function edit!(sheet, text)
    prefix = sheet.committed && startswith(text, r"^\s*[+−*/×÷^!\-]") ? "Ans" : ""
    sheet.draft = prefix * text
    sheet.committed = false
    sheet.error = ""
    return sheet.draft
end

clear!(sheet) = edit!(sheet, "")
recall(n::Integer) = "Out$n"

function submit!(sheet)
    try
        x = calculate(sheet.draft, sheet)
        push!(sheet.rows, Row(sheet.draft, sheet.mode, x))
        clear!(sheet)
        sheet.committed = true
        return true
    catch err
        err isa CalcError || rethrow()
        sheet.error = err.message
        return false
    end
end

end
