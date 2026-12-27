module Test.Main where

import Prelude
import Data.Array (replicate)
import Data.Either (Either(..))
import Data.Foldable (fold, traverse_)
import Data.Number as N
import Effect (Effect)
import Effect.Console (log)
import Effect.Exception (throw)
import Engine (Angle(..), Problem(..), describe, display, evaluate)
import Model (Event(..), Phase(..), initial, step)

assert :: String -> Boolean -> Effect Unit
assert label ok = unless ok (throw label)

check :: Angle -> String -> Number -> Effect Unit
check mode text expected = case evaluate mode 7.0 text of
  Left err -> throw (text <> " failed with " <> describe err)
  Right x -> assert (text <> " gave " <> show x) (N.abs (x - expected) <= 1.0e-11)

main :: Effect Unit
main = do
  let
    deg = check Degrees
    rejects text err = assert text (evaluate Degrees 0.0 text == Left err)
  deg "2+3*4" 14.0
  deg "(2+3)*4" 20.0
  deg "2^3^2" 512.0
  deg "-2^2" (-4.0)
  deg "1e-3*1000" 1.0
  deg "2^-3" 0.125
  deg "−.5 × +4. ÷ 2" (-1.0)
  deg "sin(30)" 0.5
  check Radians "cos(π)" (-1.0)
  check Radians "atan(1)" (N.pi / 4.0)
  deg "asin(0.5)" 30.0
  deg "acos(-1)" 180.0
  deg "tan(45)" 1.0
  deg "log10(1000)" 3.0
  deg "ln(e)" 1.0
  deg "Exp(ln(Ans))" 7.0
  deg "0!" 1.0
  deg "5!" 120.0
  deg "sqrt(square(-3)) + inv(2)" 3.5
  traverse_ (\text -> case evaluate Degrees 0.0 text of
    Left _ -> pure unit
    Right x -> throw (text <> " accepted as " <> show x))
    [ "2garbage", "2 3", "2(", "(3", "5)", "1.2.3", "3+", "1e", "1e+", ".", "sin()", "foo(2)" ]
  rejects "6/0" DivisionByZero
  rejects "0^-1" DivisionByZero
  rejects "(-1)!" BadFactorial
  rejects "2.3!" BadFactorial
  rejects "tan(-270)" UndefinedTangent
  assert "tan(pi/2)" (evaluate Radians 0.0 "tan(pi/2)" == Left UndefinedTangent)
  rejects "ln(0)" (Domain "ln")
  rejects "sqrt(-1)" (Domain "sqrt")
  rejects "asin(2)" (Domain "asin")
  rejects "(-1)^.5" (Domain "power")
  traverse_ (flip rejects Overflow) [ "171!", "1e999", "1e200^2", "exp(1000)" ]
  rejects (fold (replicate 257 "1")) TooLong
  rejects (fold (replicate 33 "-") <> "1") TooDeep
  assert "negative zero" (display (-0.0) == "0")
  log "Engine tests passed"
  let
    solve text = step (Edit text) >>> step Submit
    third = solve "1/3" initial
    end = { start: 3, end: 3 }
    failed = solve "6/0" third
    fixed = step Submit (step (Insert { start: 2, end: 3 } "2") failed)
  assert "typed error retained" (failed.phase == Failed DivisionByZero && failed.expression == "6/0")
  assert "replace divisor" (fixed.expression == "3" && fixed.phase == Committed)
  assert "rounded view" (third.expression == "0.333333333333")
  let times = step (Insert end "×") third
  assert "continue at full precision"
    ((step Submit (step (Insert { start: 4, end: 4 } "3") times)).answer == 1.0)
  assert "wrap answer" ((step (Insert end "inv(") third).expression == "inv(Ans)")
  assert "digit after toggles"
    ((step (Insert end "8") (step ToggleHistory (step ToggleHistory third))).expression == "8")
  assert "recall" ((step (Recall 1) fixed).answer == third.answer)
  assert "correction" ((step (Backspace end) failed).expression == "6/")
  assert "mode" ((step ChangeAngle fixed).angle == Radians)
  traverse_ (\text -> do
    let bad = solve text fixed
    assert text (bad.answer == 3.0 && bad.history == fixed.history)
    assert "recover with Ans" ((solve "Ans+1" (step Clear bad)).answer == 4.0))
    [ "sqrt(-1)", "1/0", "exp(999)" ]
  log "Transition tests passed"
