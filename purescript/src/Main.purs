module Main where

import Prelude
import Data.Array as A
import Data.Foldable (sequence_, traverse_)
import Data.Traversable (sequence)
import Data.Maybe (Maybe(..))
import Data.String as S
import Effect (Effect)
import Effect.Ref as Ref
import Engine (describe, display)
import GObject (connect)
import Gtk4 as Gtk
import Gtk4.Application as App
import Gtk4.Box as Box
import Gtk4.Button as Button
import Gtk4.Entry as Entry
import Gtk4.EntryBuffer as Buffer
import Gtk4.Label (Label)
import Gtk4.Window as Window
import Model (Event(..), Phase(..), Range, State, continues, historySize, initial, step)

foreign import data Grid :: Type

type Widgets =
  { window :: Window.Window, pad :: Grid, entry :: Entry.Entry
  , status :: Label, answer :: Label, angle :: Button.Button, toggle :: Button.Button
  , history :: Box.Box, empty :: Label
  }

type Key = { name :: String, text :: String, ctrl :: Boolean, alt :: Boolean }

foreign import buildWidgets :: Effect Widgets
foreign import addWindow :: App.Application -> Window.Window -> Effect Unit
foreign import present :: Window.Window -> Effect Unit
foreign import attach :: Grid -> Button.Button -> Int -> Int -> Int -> Int -> Effect Unit
foreign import styleKey :: Button.Button -> String -> String -> Effect Unit
foreign import buttonText :: Button.Button -> String -> Effect Unit
foreign import labelText :: Label -> String -> Effect Unit
foreign import labelStyle :: Label -> Array String -> Effect Unit
foreign import capture :: Window.Window -> (Key -> Effect Boolean) -> Effect Unit
foreign import focus :: Entry.Entry -> Effect Unit
foreign import setText :: Entry.Entry -> String -> Effect Unit
foreign import selection :: Entry.Entry -> Effect Range
foreign import position :: Entry.Entry -> Int -> Effect Unit

visible :: forall w. Gtk.Widget w => w -> Boolean -> Effect Unit
visible widget yes = if yes then Gtk.show widget else Gtk.hide widget

type Dispatch = Event -> Effect Unit

makePad :: Widgets -> Dispatch -> Effect Unit
makePad ui send = do
  let
    key x y width height cls label hint action = do
      button <- Button.new_with_label label
      styleKey button cls hint
      void (connect button "clicked" action)
      attach ui.pad button x y width height
    insert token = selection ui.entry >>= \range -> send (Insert range token)
    regular x y cls label token = key x y 1 1 cls label token (insert token)
    fn x y label token = regular x y "function" label (token <> "(")
    digit x y n = regular x y "digit" n n
    op x y token = regular x y "operation" token token
  fn 0 0 "sin" "sin"
  fn 1 0 "cos" "cos"
  fn 2 0 "tan" "tan"
  regular 3 0 "function" "π" "π"
  regular 4 0 "function" "e" "e"
  regular 0 1 "inverse" "asin" "asin("
  regular 1 1 "inverse" "acos" "acos("
  regular 2 1 "inverse" "atan" "atan("
  fn 3 1 "ln" "ln"
  fn 4 1 "log₁₀" "log10"
  fn 0 2 "x²" "square"
  fn 1 2 "√x" "sqrt"
  fn 2 2 "1/x" "inv"
  fn 3 2 "exp" "exp"
  key 4 2 1 1 "function" "x!" "Factorial" (insert "!")
  regular 0 3 "function" "(" "("
  regular 1 3 "function" ")" ")"
  key 2 3 1 1 "function" "xʸ" "Power" (insert "^")
  key 3 3 1 1 "edit" "⌫" "Backspace" (selection ui.entry >>= send <<< Backspace)
  key 4 3 1 1 "edit" "AC" "Clear expression" (send Clear)
  digit 0 4 "7"
  digit 1 4 "8"
  digit 2 4 "9"
  op 3 4 "÷"
  regular 4 4 "function" "Ans" "Ans"
  digit 0 5 "4"
  digit 1 5 "5"
  digit 2 5 "6"
  op 3 5 "×"
  op 4 5 "−"
  digit 0 6 "1"
  digit 1 6 "2"
  digit 2 6 "3"
  key 3 6 1 2 "operation" "+" "Add" (insert "+")
  key 4 6 1 2 "submit" "=" "Evaluate" (send Submit)
  key 0 7 2 1 "digit" "0" "Zero" (insert "0")
  digit 2 7 "."

render :: Widgets -> Array Button.Button -> State -> Effect Unit
render ui rows s = do
  buttonText ui.angle (show s.angle)
  buttonText ui.toggle (if s.expanded then "History ▴" else "History ▾")
  labelText ui.answer ("Ans  " <> display s.answer)
  labelStyle ui.status (case s.phase of
    Failed _ -> [ "status", "fault" ]
    _ -> [ "status" ])
  labelText ui.status (case s.phase of
    Failed problem -> describe problem
    Committed -> "Answer saved"
    Editing | s.expression == "" -> "Type an expression"
    Editing -> "Enter to evaluate")
  visible ui.history s.expanded
  visible ui.empty (A.null s.history)
  sequence_ $ A.mapWithIndex (\i button -> case A.index s.history i of
    Nothing -> Gtk.hide button
    Just item -> do
      let
        expr = if S.length item.expression > 13 then S.take 12 item.expression <> "…" else item.expression
        text = show item.angle <> "   " <> expr <> "  =  " <> display item.value
      buttonText button text
      styleKey button "record" (item.expression <> " = " <> display item.value)
      Gtk.show button) rows

-- Editing and input methods stay native. Consume only shortcuts and the first
-- printable key after a result, before GTK can insert that same key a second time.
handleKey :: Widgets -> Ref.Ref State -> Dispatch -> Key -> Effect Boolean
handleKey ui model send key = do
  s <- Ref.read model
  let handled action = action $> true
  if key.alt then pure false
  else if key.ctrl then
    if key.text == "q" then handled (Window.close ui.window) else pure false
  else if key.name == "Escape" then handled (send Clear)
  else if key.text == "=" then handled (send Submit)
  else if s.phase == Committed && (continues key.text || key.text > " ") then
    handled (selection ui.entry >>= \range -> send (Insert range key.text))
  else pure false

open :: App.Application -> Effect Window.Window
open app = do
  ui <- buildWidgets
  addWindow app ui.window
  model <- Ref.new initial
  painting <- Ref.new false
  buffer <- Entry.get_buffer ui.entry
  rows <- sequence (A.replicate historySize Button.new)
  traverse_ (Box.append ui.history) rows
  let
    send event = do
      old <- Ref.read model
      let next = step event old
      Ref.write next model
      case event of
        Edit _ -> pure unit
        _ -> do
          Ref.write true painting
          focus ui.entry
          when (old.expression /= next.expression) (setText ui.entry next.expression)
          case event of
            ChangeAngle -> pure unit
            ToggleHistory -> pure unit
            Submit | next.phase /= Committed -> pure unit
            _ -> position ui.entry next.caret
          Ref.write false painting
      render ui rows next
  makePad ui send
  sequence_ $ A.mapWithIndex
    (\i b -> void (connect b "clicked" (send (Recall i)))) rows
  void (connect ui.angle "clicked" (send ChangeAngle))
  void (connect ui.toggle "clicked" (send ToggleHistory))
  void (connect ui.entry "changed" do
    updating <- Ref.read painting
    unless updating (Buffer.get_text buffer >>= send <<< Edit))
  void (connect ui.entry "activate" (send Submit))
  capture ui.window (handleKey ui model send)
  render ui rows initial
  focus ui.entry
  pure ui.window

main :: Effect Unit
main = do
  app <- App.new "org.museumofcoding.Arc"
  active <- Ref.new Nothing
  void (connect app "activate" do
    existing <- Ref.read active
    case existing of
      Just win -> present win
      Nothing -> do
        win <- open app
        Ref.write (Just win) active
        present win)
  App.run app
