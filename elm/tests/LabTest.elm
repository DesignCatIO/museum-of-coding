module LabTest exposing (suite)

import Engine exposing (Angle(..))
import Expect
import Lab exposing (Model, Msg(..), Phase(..), initial, update)
import Test exposing (Test, describe, test)


run : List Msg -> Model
run messages =
    List.foldl update initial messages


suite : Test
suite =
    describe "Snapshots"
        [ test "undo evaluation, replace digit and branch" <|
            \_ ->
                let
                    before =
                        run [ Insert "1", Insert "+", Insert "2", Evaluate, Move -1 ]

                    after =
                        List.foldl update before [ Backspace, Insert "4", Evaluate ]
                in
                Expect.equal
                    ( ( "1+2", Editing ), ( "1+4", 5 ), [] )
                    ( ( before.now.entry, before.now.phase ), ( after.now.entry, after.now.answer ), after.future )
        , test "undo and redo include angle, entry and answer" <|
            \_ ->
                let
                    end =
                        run [ Edit "1", Evaluate, Mode Rad, Edit "2", Evaluate ]

                    back =
                        update (Move -3) end
                in
                Expect.equal
                    ( ( Deg, "1", 1 ), end )
                    ( ( back.now.angle, back.now.entry, back.now.answer ), update (Move 3) back )
        , test "continuation uses the full answer, then a digit starts fresh" <|
            \_ ->
                let
                    end =
                        run [ Edit "1/3", Evaluate, Insert "*", Insert "3", Evaluate ]
                in
                Expect.equal ( "Ans*3", 1, "9" ) ( end.now.entry, end.now.answer, (update (Insert "9") end).now.entry )
        , test "committed results do not drift with repeated Enter" <|
            \_ ->
                run [ Edit "Ans+2", Evaluate, Evaluate, Insert "sq(", Evaluate ]
                    |> .now
                    |> .answer
                    |> Expect.equal 4
        , test "256 characters and 64 undo steps" <|
            \_ ->
                let
                    end =
                        run (List.repeat 257 (Insert "1"))
                in
                Expect.equal ( 256, 64 ) ( String.length end.now.entry, List.length end.past )
        , describe "Preserve the answer and allow correction"
            (List.map
                (\entry ->
                    test entry <|
                        \_ ->
                            let
                                failed =
                                    run [ Edit "6", Evaluate, Edit entry, Evaluate ]

                                fixed =
                                    List.foldl update failed [ Clear, Edit "Ans+1", Evaluate ]
                            in
                            case failed.now.phase of
                                Problem _ ->
                                    Expect.equal ( entry, 6, 7 ) ( failed.now.entry, failed.now.answer, fixed.now.answer )

                                _ ->
                                    Expect.fail "Expected a diagnostic"
                )
                [ "1/0", "sqrt(-1)", "10^500", "tan(90)" ]
            )
        ]
