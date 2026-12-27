module ViewTest exposing (suite)

import Engine exposing (Angle(..))
import Expect
import Html.Attributes as A
import Lab exposing (Msg(..))
import Main
import Test exposing (Test, describe, test)
import Test.Html.Query as Q
import Test.Html.Selector exposing (attribute, class, containing, tag, text)


suite : Test
suite =
    let
        example =
            List.foldl Lab.update Lab.initial [ Edit "1+2", Evaluate, Mode Rad, Edit "6", Move -1 ]
                |> Main.view
                |> Q.fromHtml
    in
    describe "Calculator controls"
        [ test "all scientific keys are visible together" <|
            \_ ->
                example
                    |> Q.find [ class "science" ]
                    |> Q.has
                        (List.map text
                            [ "sin", "cos", "tan", "asin", "acos", "atan", "√x", "x²", "1/x"
                            , "x!", "ln", "log₁₀", "exp", "π", "e", "(", ")", "xʸ"
                            ]
                        )
        , test "one active step amid past and future" <|
            \_ ->
                example
                    |> Q.findAll [ tag "button", attribute (A.attribute "aria-current" "step") ]
                    |> Q.count (Expect.equal 1)
        , test "angle marker reflects snapshot" <|
            \_ ->
                example
                    |> Q.find [ tag "button", attribute (A.attribute "aria-pressed" "true") ]
                    |> Q.has [ text "RAD" ]
        , test "expression and value stay distinct" <|
            \_ ->
                example
                    |> Q.has
                        [ containing [ attribute (A.value "1+2") ]
                        , containing [ attribute (A.value "3") ]
                        ]
        ]
