module Engine exposing (Angle(..), evaluate, limit)

import Char


type Angle
    = Deg
    | Rad


limit : Int
limit =
    256


type alias Context =
    { angle : Angle, answer : Float }


type alias Parse =
    Result String ( Float, String )


evaluate : Angle -> Float -> String -> Result String Float
evaluate angle answer source =
    if String.length source > limit then
        Err "Expression exceeds 256 characters"

    else
        source
            |> String.toLower
            |> String.replace "π" "pi"
            |> String.replace "×" "*"
            |> String.replace "÷" "/"
            |> String.replace "−" "-"
            |> expression { angle = angle, answer = answer } 0 0
            |> Result.andThen
                (\( value, tail ) ->
                    if String.isEmpty tail then
                        Ok value

                    else
                        Err ("Unexpected input near " ++ String.left 9 tail)
                )


-- Binding powers: sum 1, product 2, prefix sign 3, power 4, factorial 5.
expression : Context -> Int -> Int -> String -> Parse
expression context depth minimum source =
    if depth > 32 then
        Err "Expression nested too deeply"

    else
        primary context (depth + 1) (String.trimLeft source)
            |> Result.andThen (continue context depth minimum)


continue : Context -> Int -> Int -> ( Float, String ) -> Parse
continue context depth minimum ( left, rest ) =
    let
        tail =
            String.trimLeft rest

        done =
            Ok ( left, tail )

        binary precedence calculate =
            if precedence < minimum then
                done

            else
                expression context (depth + 1)
                    (if precedence == 4 then
                        precedence

                     else
                        precedence + 1
                    )
                    (String.dropLeft 1 tail)
                    |> Result.andThen
                        (\( right, remaining ) ->
                            calculate left right
                                |> Result.andThen (attach remaining)
                                |> Result.andThen (continue context depth minimum)
                        )
    in
    case String.left 1 tail of
        "+" ->
            binary 1 (\a b -> Ok (a + b))

        "-" ->
            binary 1 (\a b -> Ok (a - b))

        "*" ->
            binary 2 (\a b -> Ok (a * b))

        "/" ->
            binary 2 divide

        "^" ->
            binary 4 power

        "!" ->
            factorial left
                |> Result.andThen (attach (String.dropLeft 1 tail))
                |> Result.andThen (continue context depth minimum)

        _ ->
            done


attach : String -> Float -> Parse
attach rest value =
    if isNaN value then
        Err "Outside the real domain"

    else if isInfinite value then
        Err "Numeric overflow"

    else
        Ok ( value, rest )


primary : Context -> Int -> String -> Parse
primary context depth source =
    let
        signed sign tail =
            expression context depth 3 tail
                |> Result.map (Tuple.mapFirst ((*) sign))
    in
    case String.uncons source of
        Just ( '-', tail ) ->
            signed -1 tail

        Just ( '+', tail ) ->
            signed 1 tail

        Just ( '(', tail ) ->
            group context depth tail

        Just ( first, _ ) ->
            if Char.isAlpha first then
                let
                    ( name, tail ) =
                        span Char.isAlphaNum source
                in
                case name of
                    "pi" ->
                        Ok ( pi, tail )

                    "e" ->
                        Ok ( e, tail )

                    "ans" ->
                        Ok ( context.answer, tail )

                    _ ->
                        case String.uncons (String.trimLeft tail) of
                            Just ( '(', argument ) ->
                                group context depth argument
                                    |> Result.andThen
                                        (\( x, rest ) ->
                                            apply context.angle name x
                                                |> Result.andThen (attach rest)
                                        )

                            _ ->
                                Err "Expected a constant or function call"

            else
                number source

        Nothing ->
            Err "Expected a value"


group : Context -> Int -> String -> Parse
group context depth source =
    expression context depth 0 source
        |> Result.andThen
            (\( x, rest ) ->
                if String.startsWith ")" rest then
                    Ok ( x, String.dropLeft 1 rest )

                else
                    Err "Expected a closing parenthesis"
            )


span : (Char -> Bool) -> String -> ( String, String )
span matches source =
    let
        scan index remaining =
            case String.uncons remaining of
                Just ( ch, tail ) ->
                    if matches ch then
                        scan (index + 1) tail

                    else
                        ( String.left index source, remaining )

                Nothing ->
                    ( source, "" )
    in
    scan 0 source


number : String -> Parse
number source =
    let
        ( mantissa, tail ) =
            span (\ch -> Char.isDigit ch || ch == '.') source

        ( exponent, rest ) =
            case String.uncons tail of
                Just ( 'e', digits ) ->
                    let
                        sign =
                            if List.member (String.left 1 digits) [ "-", "+" ] then
                                String.left 1 digits

                            else
                                ""

                        ( magnitude, remaining ) =
                            span Char.isDigit (String.dropLeft (String.length sign) digits)
                    in
                    ( "e" ++ sign ++ magnitude, remaining )

                _ ->
                    ( "", tail )
    in
    case String.toFloat (mantissa ++ exponent) of
        Just x ->
            attach rest x

        Nothing ->
            Err "Expected a valid decimal number"


divide : Float -> Float -> Result String Float
divide x y =
    if y == 0 then
        Err "Division by zero"

    else
        Ok (x / y)


power : Float -> Float -> Result String Float
power x y =
    if x == 0 && y <= 0 then
        Err "Undefined power of zero"

    else
        Ok (x ^ y)


factorial : Float -> Result String Float
factorial x =
    if x < 0 || x /= toFloat (round x) then
        Err "Factorial requires a nonnegative integer"

    else if x > 170 then
        Err "Factorial overflows above 170"

    else
        List.range 2 (round x) |> List.map toFloat |> List.product |> Ok


apply : Angle -> String -> Float -> Result String Float
apply angle name x =
    let
        radians =
            if angle == Deg then
                x * (pi / 180)

            else
                x

        inverse f =
            if abs x > 1 && name /= "atan" then
                Err "Argument must be between −1 and 1"

            else if angle == Deg then
                Ok (f x * (180 / pi))

            else
                Ok (f x)

        logarithm base =
            if x <= 0 then
                Err "Logarithms require a positive argument"

            else
                Ok (logBase base x)
    in
    case name of
        "sq" ->
            Ok (x * x)

        "sqrt" ->
            if x < 0 then
                Err "Square root needs a nonnegative argument"

            else
                Ok (sqrt x)

        "inv" ->
            divide 1 x

        "fact" ->
            factorial x

        "ln" ->
            logarithm e

        "log" ->
            logarithm 10

        "log10" ->
            logarithm 10

        "exp" ->
            Ok (e ^ x)

        "sin" ->
            Ok (sin radians)

        "cos" ->
            Ok (cos radians)

        "tan" ->
            if abs radians > 1.0e9 then
                Err "Tangent angle too large"

            else if abs (cos radians) < max 1.0e-12 (abs radians * 1.0e-15) then
                Err "Tangent undefined at this angle"

            else
                Ok (tan radians)

        "asin" ->
            inverse asin

        "acos" ->
            inverse acos

        "atan" ->
            inverse atan

        _ ->
            Err "Unknown function"
