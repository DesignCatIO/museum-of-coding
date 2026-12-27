module Engine

open System
open System.Globalization

type Angle = DEG | RAD
type Calculation = { Value: float; Step: string }

let maxLength = 512
let format (value: float) =
    if value = 0.0 then "0" else value.ToString("G15", CultureInfo.InvariantCulture)

exception private InvalidExpression of string

let private reject reason = raise (InvalidExpression reason)

let private result step value =
    if Double.IsNaN value then reject "Outside the real domain"
    if Double.IsInfinity value then reject "Overflow"
    { Value = value; Step = step }

let private divide x y =
    if y = 0.0 then reject "Division by zero"
    x / y

let private factorial x =
    if x < 0.0 || truncate x <> x then reject "Factorial needs a nonnegative integer"
    if x > 170.0 then reject "Overflow beyond 170!"
    let mutable product = 1.0
    for i in 2 .. int x do product <- product * float i
    product

let private apply angle name value =
    let radians x =
        let r = if angle = DEG then (x % 360.0) * (Math.PI / 180.0) else x
        if abs r > 1e12 then reject "Angle exceeds 10¹² radians"
        r
    let inverse x = if angle = DEG then x * (180.0 / Math.PI) else x
    let step = sprintf "%s(%s)" name (format value)
    match name with
    | "sqr" -> value * value
    | "sqrt" -> sqrt value
    | "inv" -> divide 1.0 value
    | "fact" -> factorial value
    | "ln" | "log10" when value <= 0.0 -> reject "Logarithms need a positive number"
    | "ln" -> log value
    | "log10" -> log10 value
    | "exp" -> exp value
    | "sin" -> sin (radians value)
    | "cos" -> cos (radians value)
    | "tan" ->
        let x = radians value
        if abs (cos x) < max 1e-12 (abs x * 5e-16) then reject "Tangent undefined near an odd quarter-turn"
        tan x
    | "asin" -> inverse (asin value)
    | "acos" -> inverse (acos value)
    | "atan" -> inverse (atan value)
    | _ -> reject "Unknown function"
    |> result step

// Descend only for signs, powers and nested calls. Flat sums and products
// stay iterative. Each reduction keeps its last step for the live caption.
let evaluate angle answer (source: string) =
    let mutable pos = 0
    let peek () = if pos < source.Length then source[pos] else '\000'
    let advance () = pos <- pos + 1
    let space () = while Char.IsWhiteSpace(peek()) do advance()
    let take (chars: string) =
        space()
        let c = peek()
        if chars.Contains c then advance(); Some c else None
    let digits () =
        let start = pos
        while Char.IsAsciiDigit(peek()) do advance()
        pos - start
    let number () =
        let start = pos
        let whole = digits()
        let fraction = if peek() = '.' then advance(); digits() else 0
        if whole + fraction = 0 then reject "Expected digits"
        if peek() = 'e' || peek() = 'E' then
            advance()
            if peek() = '+' || peek() = '-' || peek() = '−' then advance()
            if digits() = 0 then reject "Missing exponent"
        match Double.TryParse(source[start..pos-1].Replace('−', '-'), NumberStyles.Float, CultureInfo.InvariantCulture) with
        | true, n -> result "Number" n
        | _ -> reject "Invalid number"
    let binary op left right =
        let a, b = left.Value, right.Value
        let value =
            match op with
            | '+' -> a + b
            | '-' | '−' -> a - b
            | '*' | '×' -> a * b
            | '/' | '÷' -> divide a b
            | '^' when a = 0.0 && b <= 0.0 -> reject "Zero needs a positive exponent"
            | '^' -> Math.Pow(a, b)
            | _ -> reject "Unknown operation"
        result (sprintf "%s %c %s" (format a) op (format b)) value
    let chain ops parse =
        let mutable acc = parse()
        let mutable op = take ops
        while op.IsSome do
            acc <- binary op.Value acc (parse())
            op <- take ops
        acc
    let rec sum depth = chain "+-−" (fun () -> chain "*×/÷" (fun () -> signed depth))
    and signed depth =
        if depth > 48 then reject "Too deeply nested"
        match take "+-−" with
        | Some '+' -> signed (depth + 1)
        | Some _ ->
            let v = signed (depth + 1)
            result ("Negate " + format v.Value) -v.Value
        | None ->
            let mutable lhs = atom depth
            while (take "!").IsSome do lhs <- apply angle "fact" lhs.Value
            // The signed right operand allows both 2^-3 and 2^3^2.
            if (take "^").IsSome then binary '^' lhs (signed (depth + 1)) else lhs
    and group depth =
        if (take "(").IsNone then reject "Expected ("
        let inner = sum (depth + 1)
        if (take ")").IsNone then reject "Expected )"
        inner
    and atom depth =
        match peek() with
        | '(' -> group depth
        | 'π' -> advance(); result "π" Math.PI
        | c when Char.IsAsciiDigit c || c = '.' -> number()
        | c when Char.IsAsciiLetter c ->
            let start = pos
            while Char.IsAsciiLetterOrDigit(peek()) do advance()
            match source[start..pos-1].ToLowerInvariant() with
            | "pi" -> result "π" Math.PI
            | "e" -> result "Euler’s number" Math.E
            | "ans" ->
                match answer with
                | Some n -> result "Last answer" n
                | None -> reject "No answer yet"
            | name -> apply angle name (group depth).Value
        | _ -> reject "Expected a number or function"
    try
        if source.Length > maxLength then reject "Limit is 512 characters"
        let calc = sum 0
        if pos <> source.Length then reject "Unexpected character"
        Ok calc
    with InvalidExpression message ->
        Error (sprintf "%s  ·  column %d" message (pos + 1))
