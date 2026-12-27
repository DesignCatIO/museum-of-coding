module Model where

import Prelude
import Data.Array as A
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.String as S
import Data.String.CodeUnits as CodeUnits
import Engine (Angle(..), Problem(..), display, evaluate, maxLength)

type Range = { start :: Int, end :: Int }
type Answer = { expression :: String, angle :: Angle, value :: Number }

data Phase = Editing | Failed Problem | Committed
derive instance Eq Phase

data Event
  = Edit String
  | Insert Range String
  | Backspace Range
  | Clear
  | Submit
  | ChangeAngle
  | ToggleHistory
  | Recall Int

type State =
  { expression :: String
  , caret :: Int
  , phase :: Phase
  , angle :: Angle
  , answer :: Number
  , history :: Array Answer
  , expanded :: Boolean
  }

initial :: State
initial =
  { expression: "", caret: 0, phase: Editing, angle: Degrees
  , answer: 0.0, history: [], expanded: false
  }

historySize :: Int
historySize = 5

continues :: String -> Boolean
continues token = A.elem token [ "+", "-", "−", "*", "×", "/", "÷", "^", "!" ]

-- GtkEditable indexes Unicode code points. Native edits already move its caret.
step :: Event -> State -> State
step event s = case event of
  Edit text -> edit text (S.length text)
  Clear -> edit "" 0
  Insert range token
    | s.phase == Committed ->
        let
          text
            | continues token = "Ans" <> token
            | CodeUnits.takeRight 1 token == "(" && token /= "(" = token <> "Ans)"
            | otherwise = token
        in edit text (S.length text)
    | otherwise -> replace range token
  Backspace { start, end } ->
    replace { start: if start == end then max 0 (start - 1) else start, end } ""
  ChangeAngle -> s { angle = if s.angle == Degrees then Radians else Degrees }
  ToggleHistory -> s { expanded = not s.expanded }
  Recall index -> case A.index s.history index of
    Nothing -> s
    Just item -> commit item.value
  Submit
    | s.phase == Committed -> s
    | otherwise -> case evaluate s.angle s.answer s.expression of
        Left problem -> s { phase = Failed problem }
        Right value ->
          let item = { expression: s.expression, angle: s.angle, value }
          in (commit value) { history = A.take historySize (A.cons item s.history) }
  where
  edit text caret = s
    { expression = text, caret = caret
    , phase = if CodeUnits.length text > maxLength then Failed TooLong else Editing
    }
  replace { start, end } token =
    edit (S.take start s.expression <> token <> S.drop end s.expression) (start + S.length token)
  commit value = s
    { expression = display value, caret = S.length (display value)
    , phase = Committed, answer = value
    }
