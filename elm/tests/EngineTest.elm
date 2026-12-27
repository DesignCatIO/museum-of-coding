module EngineTest exposing (suite)

import Engine exposing (Angle(..), evaluate)
import Expect
import Test exposing (Test, describe, test)


example : Angle -> ( String, Float ) -> Test
example mode ( text, expected ) =
    test text <|
        \_ ->
            case evaluate mode 7 text of
                Ok n ->
                    Expect.within (Expect.Absolute 1.0e-10) expected n

                Err detail ->
                    Expect.fail detail


suite : Test
suite =
    describe "Scientific expressions"
        [ describe "Degrees"
            (List.map (example Deg)
                [ ( "2+3*4", 14 )
                , ( "(2+3)*4", 20 )
                , ( "2^3^2", 512 )
                , ( "-2^2", -4 )
                , ( "2^-3", 0.125 )
                , ( "1e-3*1000", 1 )
                , ( "-.5E+2", -50 )
                , ( "1−3×6÷2", -8 )
                , ( "sin(30)", 0.5 )
                , ( "cos(60)", 0.5 )
                , ( "tan(45)", 1 )
                , ( "asin(.5)", 30 )
                , ( "acos(.5)", 60 )
                , ( "atan(1)", 45 )
                , ( "log10(1000)", 3 )
                , ( "ln(e)", 1 )
                , ( "exp(1)", e )
                , ( "0!", 1 )
                , ( "5!", 120 )
                , ( "-3!^2", -36 )
                , ( "sqrt( sq(Ans) ) + inv(4)", 7.25 )
                , ( "20/2/5", 2 )
                ]
            )
        , describe "Radians"
            (List.map (example Rad)
                [ ( "cos(π)", -1 )
                , ( "asin(1)", pi / 2 )
                , ( "tan(atan(3))", 3 )
                ]
            )
        , describe "Reject"
            (List.map
                (\text -> test text (\_ -> evaluate Deg 7 text |> Expect.err))
                [ "5x", "4.2.3", "(3", "2)", "1+", "1e-", "foo(2)", "1 2"
                , "1/0", "inv(0)", "0^-1", "sqrt(-1)", "ln(0)", "log(-1)"
                , "acos(-2)", "asin(2)", "tan(90)", "tan(-270)", "tan(180000090)", "(-2)^.5"
                , "(-2)!", ".5!", "171!", "1e309", "1e308*10", "exp(1000)"
                , String.repeat 257 "1", String.repeat 33 "-" ++ "1"
                ]
            )
        , test "Radian pole" (\_ -> evaluate Rad 0 "tan(pi/2)" |> Expect.err)
        ]
