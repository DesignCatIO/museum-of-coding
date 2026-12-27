module Main exposing (main, view)

import Browser
import Browser.Dom
import Browser.Events
import Display
import Engine exposing (Angle(..))
import Html exposing (Html, button, div, input, span, text)
import Html.Attributes exposing (attribute, class, disabled, id, placeholder, readonly, spellcheck, title, value)
import Html.Events exposing (custom, on, onInput)
import Json.Decode as D
import Lab exposing (Model, Phase(..), Snapshot)
import Task


type Msg
    = Send Lab.Msg
    | Press Lab.Msg
    | Focused


main : Program () Model Msg
main =
    Browser.element
        { init = \_ -> ( Lab.initial, focusEditor )
        , view = view
        , update = update
        , subscriptions = \_ -> Browser.Events.onKeyDown globalKey
        }


focusEditor : Cmd Msg
focusEditor =
    Task.attempt (\_ -> Focused) (Browser.Dom.focus "entry")


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        Send action ->
            ( Lab.update action model, Cmd.none )

        Press action ->
            ( Lab.update action model, focusEditor )

        Focused ->
            ( model, Cmd.none )


type alias Key =
    { key : String, target : String, control : Bool, shift : Bool, alt : Bool }


keyEvent : D.Decoder Key
keyEvent =
    D.map5 Key
        (D.field "key" D.string)
        (D.at [ "target", "id" ] D.string)
        (D.map2 (||) (D.field "ctrlKey" D.bool) (D.field "metaKey" D.bool))
        (D.field "shiftKey" D.bool)
        (D.field "altKey" D.bool)


-- Native text editing owns the input. The subscription only handles keys
-- outside it, leaving Space and Enter to activate focused buttons once.
globalKey : D.Decoder Msg
globalKey =
    keyEvent
        |> D.andThen
            (\event ->
                if event.target == "entry" || event.control || event.alt then
                    D.fail "native input"

                else if event.key == "Enter" then
                    D.at [ "target", "tagName" ] D.string
                        |> D.andThen
                            (\tag ->
                                if tag == "BUTTON" then
                                    D.fail "native button activation"

                                else
                                    D.succeed (Press Lab.Evaluate)
                            )

                else if event.key == "Escape" then
                    D.succeed (Press Lab.Clear)

                else if event.key == "Backspace" then
                    D.succeed (Press Lab.Backspace)

                else if isToken event.key then
                    D.succeed (Press (Lab.Insert event.key))

                else
                    D.fail "other key"
            )


isToken : String -> Bool
isToken token =
    String.length token == 1 && String.contains token "0123456789.+-*/^()!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZπ×÷−"


shortcut : Snapshot -> Html.Attribute Msg
shortcut current =
    let
        handle action =
            D.succeed { message = Send action, preventDefault = True, stopPropagation = True }

        native =
            D.fail "native keyboard behavior"

        dispatch event =
            if event.alt then
                native

            else if event.control then
                case String.toLower event.key of
                    "z" ->
                        handle (Lab.Move (if event.shift then 1 else -1))

                    "y" ->
                        handle (Lab.Move 1)

                    _ ->
                        native

            else if event.key == "Escape" then
                handle Lab.Clear

            else if event.key == "=" || (event.key == "Enter" && List.member event.target [ "entry", "answer" ]) then
                handle Lab.Evaluate

            else if event.target == "entry" && current.phase == Solved && isToken event.key then
                D.at [ "target", "selectionStart" ] D.int
                    |> D.andThen
                        (\start ->
                            if start == String.length current.entry then
                                handle (Lab.Insert event.key)

                            else
                                native
                        )

            else
                native
    in
    custom "keydown" (D.andThen dispatch keyEvent)


control : List (Html.Attribute Msg) -> Lab.Msg -> List (Html Msg) -> Html Msg
control attrs action children =
    let
        click count =
            if count == 0 then
                Send action

            else
                Press action
    in
    button (on "click" (D.map click (D.field "detail" D.int)) :: attrs) children


view : Model -> Html Msg
view model =
    let
        now =
            model.now

        mode angle label =
            control
                [ attribute "aria-pressed" (bool (angle == now.angle)) ]
                (Lab.Mode angle)
                [ text label ]
    in
    Html.main_ [ shortcut now ]
        [ Html.header []
            [ div [ class "symbol", attribute "aria-hidden" "true" ] []
            , Html.h1 [] [ text "Step" ]
            , span [ class "edition" ] [ text "ELM / 42" ]
            , div [ class "modes" ] [ mode Deg "DEG", mode Rad "RAD" ]
            ]
        , display now
        , timeline model
        , div [ class "science" ] science
        , div [ class "keypad" ] keypad
        ]


bool : Bool -> String
bool condition =
    if condition then
        "true"

    else
        "false"


display : Snapshot -> Html Msg
display now =
    let
        ( status, result, style ) =
            case now.phase of
                Solved ->
                    ( "Result", Display.format now.answer, "" )

                Editing ->
                    if now.entry == "" then
                        ( "Ready", "0", "" )

                    else
                        case Engine.evaluate now.angle now.answer now.entry of
                            Ok preview ->
                                ( "Preview", Display.format preview, "" )

                            Err _ ->
                                ( "Editing", "…", "" )

                Problem problem ->
                    ( "Check entry", problem, "problem" )
    in
    div [ class ("display " ++ style) ]
        [ div [ class "state" ]
            [ span [] [ text status ]
            , span [ title (String.fromFloat now.answer) ] [ text ("Ans  " ++ Display.format now.answer) ]
            ]
        , input
            [ id "entry"
            , attribute "aria-label" "Expression"
            , attribute "autocomplete" "off"
            , spellcheck False
            , placeholder "Type an expression"
            , value now.entry
            , onInput (Send << Lab.Edit)
            ]
            []
        , input
            [ id "answer"
            , class (if String.length result > 14 then "compact" else "")
            , attribute "aria-label" status
            , attribute "aria-live" "polite"
            , readonly True
            , value result
            ]
            []
        ]


timeline : Model -> Html Msg
timeline model =
    let
        now =
            model.now

        label state =
            case state.phase of
                Solved ->
                    "= " ++ Display.format state.answer

                _ ->
                    if state.entry == "" then
                        "·"

                    else
                        state.entry

        step state =
            let
                caption =
                    label state

                position =
                    String.fromInt state.step

                mode =
                    if state.angle == Deg then "DEG" else "RAD"
            in
            control
                [ attribute "aria-current" (if state == now then "step" else "false")
                , title (position ++ "  " ++ mode ++ "  " ++ caption)
                ]
                (Lab.Move (state.step - now.step))
                [ span [] [ text (position ++ " " ++ mode) ]
                , Html.b [] [ text caption ]
                ]

        before =
            List.take (max 2 (4 - List.length model.future)) model.past

        after =
            List.take (4 - List.length before) model.future
    in
    Html.nav [ attribute "aria-label" "Timeline" ]
        [ control [ disabled (List.isEmpty model.past), title "Ctrl Z" ] (Lab.Move -1) [ text "↶ Undo" ]
        , div [ class "steps" ] (List.map step (List.reverse before ++ [ now ] ++ after))
        , control [ disabled (List.isEmpty model.future), title "Ctrl Shift Z" ] (Lab.Move 1) [ text "Redo ↷" ]
        ]


key : String -> String -> String -> Html Msg
key style caption token =
    control [ class style, title token ] (Lab.Insert token) [ text caption ]


science : List (Html Msg)
science =
    [ key "" "sin" "sin("
    , key "" "cos" "cos("
    , key "" "tan" "tan("
    , key "" "ln" "ln("
    , key "" "log₁₀" "log10("
    , key "" "exp" "exp("
    , key "inverse" "asin" "asin("
    , key "inverse" "acos" "acos("
    , key "inverse" "atan" "atan("
    , key "" "x²" "sq("
    , key "" "√x" "sqrt("
    , key "" "1/x" "inv("
    , key "" "π" "π"
    , key "" "e" "e"
    , key "" "x!" "!"
    , key "" "(" "("
    , key "" ")" ")"
    , key "" "xʸ" "^"
    ]


keypad : List (Html Msg)
keypad =
    let
        digit x =
            key "" x x
    in
    [ digit "7", digit "8", digit "9"
    , control [ class "erase", title "Backspace" ] Lab.Backspace [ text "⌫" ]
    , control [ class "erase", title "Clear · Esc" ] Lab.Clear [ text "AC" ]
    , digit "4", digit "5", digit "6"
    , key "operator" "×" "*", key "operator" "÷" "/"
    , digit "1", digit "2", digit "3"
    , key "operator" "+" "+", key "operator" "−" "-"
    , digit "0", digit ".", key "ans" "Ans" "Ans"
    , control [ class "evaluate", title "Enter" ] Lab.Evaluate [ text "=" ]
    ]
