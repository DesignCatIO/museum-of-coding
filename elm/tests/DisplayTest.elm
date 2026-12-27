module DisplayTest exposing (suite)

import Display
import Expect
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Decimal display"
        (List.map
            (\( n, expected ) ->
                test expected (\_ -> Expect.equal expected (Display.format n))
            )
            [ ( -0.0, "0" )
            , ( 1 / 3, "0.333333333333" )
            , ( sin (pi / 6), "0.5" )
            , ( 999.99999999999, "1000" )
            , ( 1.0e-5, "1e-5" )
            , ( -1.0e308, "-1e308" )
            , ( 5.0e-324, "5e-324" )
            , ( 123456789012.6, "123456789013" )
            , ( 0.000123, "0.000123" )
            , ( pi * 1.0e15, "3.14159265359e15" )
            ]
        )
