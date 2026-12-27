module Display exposing (format)


-- Round the decimal digits, so even a subnormal value never needs scaling.
format : Float -> String
format value =
    if value == 0 then
        "0"

    else if value < 0 then
        "-" ++ format -value

    else
        let
            ( significand, exponent ) =
                case String.split "e" (String.fromFloat value) of
                    [ mantissa, power ] ->
                        ( mantissa, String.toInt power |> Maybe.withDefault 0 )

                    _ ->
                        ( String.fromFloat value, 0 )

            point =
                String.split "." significand |> List.head |> Maybe.withDefault "" |> String.length

            raw =
                String.replace "." "" significand

            digits =
                stripZeros raw

            rounded =
                if String.length digits <= 12 then
                    digits

                else
                    let
                        lead =
                            String.left 12 digits |> String.toInt |> Maybe.withDefault 0
                    in
                    if String.slice 12 13 digits >= "5" then
                        String.fromInt (lead + 1)

                    else
                        String.fromInt lead

            order =
                exponent + point - 1 - (String.length raw - String.length digits) + max 0 (String.length rounded - 12)

            trimmed =
                rounded |> String.reverse |> stripZeros |> String.reverse
        in
        if order >= 12 || order < -4 then
            decimal 1 trimmed ++ "e" ++ String.fromInt order

        else
            decimal (order + 1) trimmed


stripZeros : String -> String
stripZeros digits =
    if String.startsWith "0" digits then
        stripZeros (String.dropLeft 1 digits)

    else
        digits


decimal : Int -> String -> String
decimal position digits =
    if position <= 0 then
        "0." ++ String.repeat -position "0" ++ digits

    else if position >= String.length digits then
        String.padRight position '0' digits

    else
        String.left position digits ++ "." ++ String.dropLeft position digits
