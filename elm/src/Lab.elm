module Lab exposing (Model, Msg(..), Phase(..), Snapshot, initial, update)

import Engine exposing (Angle(..))


type Phase
    = Editing
    | Solved
    | Problem String


type alias Snapshot =
    { entry : String
    , angle : Angle
    , answer : Float
    , phase : Phase
    , step : Int
    }


type alias Model =
    { past : List Snapshot
    , now : Snapshot
    , future : List Snapshot
    }


initial : Model
initial =
    { past = []
    , now = Snapshot "" Deg 0 Editing 0
    , future = []
    }


type Msg
    = Edit String
    | Insert String
    | Backspace
    | Clear
    | Evaluate
    | Mode Angle
    | Move Int


update : Msg -> Model -> Model
update msg model =
    let
        current =
            model.now

        record next =
            if next == current then
                model

            else
                { past = current :: List.take 63 model.past
                , now = { next | step = current.step + 1 }
                , future = []
                }

        edit entry =
            if String.length entry > Engine.limit then
                record { current | phase = Problem "Limit reached · 256 characters" }

            else
                record { current | entry = entry, phase = Editing }
    in
    case msg of
        Edit entry ->
            edit entry

        Insert token ->
            if current.phase /= Solved then
                edit (current.entry ++ token)

            else if List.member token [ "+", "-", "*", "/", "^", "!", "×", "÷", "−" ] then
                edit ("Ans" ++ token)

            else if String.endsWith "(" token && token /= "(" then
                edit (token ++ "Ans)")

            else
                edit token

        Backspace ->
            edit (String.dropRight 1 current.entry)

        Clear ->
            edit ""

        Evaluate ->
            if current.phase == Solved then
                model

            else
                case Engine.evaluate current.angle current.answer current.entry of
                    Ok value ->
                        record { current | answer = value, phase = Solved }

                    Err message ->
                        record { current | phase = Problem message }

        Mode angle ->
            record { current | angle = angle }

        Move n ->
            move n model


-- Both stacks hold complete snapshots with the closest neighbor first.
move : Int -> Model -> Model
move n model =
    if n < 0 then
        case model.past of
            previous :: older ->
                move (n + 1) (Model older previous (model.now :: model.future))

            [] ->
                model

    else if n > 0 then
        case model.future of
            next :: later ->
                move (n - 1) (Model (model.now :: model.past) next later)

            [] ->
                model

    else
        model
