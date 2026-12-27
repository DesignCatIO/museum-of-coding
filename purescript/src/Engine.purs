module Engine (Angle(..), Problem(..), describe, evaluate, display, maxLength) where

import Prelude
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Number as N
import Data.Number.Format as F
import Data.String (Pattern(..), Replacement(..), replaceAll, toLower, trim)
import Data.String.CodeUnits as S

data Angle = Degrees | Radians
derive instance Eq Angle

instance Show Angle where
  show Degrees = "DEG"
  show Radians = "RAD"

data Problem
  = InvalidNumber
  | MissingOperand
  | MissingClose
  | UnexpectedText
  | UnknownFunction
  | DivisionByZero
  | Domain String
  | BadFactorial
  | UndefinedTangent
  | Overflow
  | TooLong
  | TooDeep

derive instance Eq Problem

describe :: Problem -> String
describe = case _ of
  InvalidNumber -> "Check decimal or exponent"
  MissingOperand -> "Expected a value"
  MissingClose -> "Missing closing parenthesis"
  UnexpectedText -> "Unexpected text or missing operator"
  UnknownFunction -> "Check function name and parentheses"
  DivisionByZero -> "Cannot divide by zero"
  Domain name -> "Outside the real domain of " <> name
  BadFactorial -> "Factorial needs a nonnegative integer"
  UndefinedTangent -> "Tangent undefined at this angle"
  Overflow -> "Number too large"
  TooLong -> "Limit of 256 characters"
  TooDeep -> "Expression nested too deeply"

maxLength :: Int
maxLength = 256

-- Round only the presentation. Parsing back removes insignificant zeroes.
display :: Number -> String
display x
  | x == 0.0 = "0"
  | otherwise = F.toString (fromMaybe x (N.fromString (F.toStringWith (F.precision 12) x)))

type Result = Either Problem Number
type Parsed = Either Problem { value :: Number, rest :: String }

finite :: Number -> Result
finite x
  | N.isNaN x = Left (Domain "power")
  | N.isFinite x = Right x
  | otherwise = Left Overflow

factorial :: Number -> Result
factorial x
  | x < 0.0 || N.floor x /= x = Left BadFactorial
  | x > 170.0 = Left Overflow
  | otherwise = Right (go x 1.0)
  where
  go n product = if n < 2.0 then product else go (n - 1.0) (product * n)

divide :: Number -> Number -> Result
divide _ 0.0 = Left DivisionByZero
divide a b = finite (a / b)

callFunction :: Angle -> String -> Number -> Result
callFunction angle name x = case name of
  "sqrt" | x >= 0.0 -> Right (N.sqrt x)
  "sqrt" -> domain
  "square" -> finite (x * x)
  "inv" -> divide 1.0 x
  "fact" -> factorial x
  "exp" -> finite (N.exp x)
  "ln" | x > 0.0 -> Right (N.log x)
  "ln" -> domain
  "log" -> callFunction angle "log10" x
  "log10" | x > 0.0 -> Right (N.log x / N.ln10)
  "log10" -> domain
  "sin" -> Right (N.sin radians)
  "cos" -> Right (N.cos radians)
  "tan" | N.abs (N.cos radians) < 1.0e-14 -> Left UndefinedTangent
  "tan" -> finite (N.tan radians)
  "asin" | N.abs x <= 1.0 -> Right (N.asin x / unitAngle)
  "asin" -> domain
  "acos" | N.abs x <= 1.0 -> Right (N.acos x / unitAngle)
  "acos" -> domain
  "atan" -> Right (N.atan x / unitAngle)
  _ -> Left UnknownFunction
  where
  domain = Left (Domain name)
  unitAngle = if angle == Degrees then N.pi / 180.0 else 1.0
  radians = if angle == Degrees then N.remainder x 360.0 * unitAngle else x

digit :: Char -> Boolean
digit c = c >= '0' && c <= '9'

-- Validate the entire literal before calling the standard number conversion.
literal :: String -> Parsed
literal text = do
  let
    whole = S.takeWhile digit text
    decimal = S.drop (S.length whole) text
    dot = S.take 1 decimal == "."
    fraction = if dot then S.takeWhile digit (S.drop 1 decimal) else ""
    mantissa = whole <> (if dot then "." else "") <> fraction
    suffix = S.drop (S.length mantissa) text
    exponent = S.take 1 suffix == "e"
    sign = case S.take 1 (S.drop 1 suffix) of
      "-" -> "-"
      "+" -> "+"
      _ -> ""
    digits = S.takeWhile digit (S.drop (1 + S.length sign) suffix)
    token = mantissa <> (if exponent then "e" <> sign <> digits else "")
  if (whole == "" && fraction == "") || (exponent && digits == "") then Left InvalidNumber
  else case N.fromString token of
    Nothing -> Left Overflow
    Just value -> Right { value, rest: S.drop (S.length token) text }

precedence :: String -> Int
precedence = case _ of
  "+" -> 1
  "-" -> 1
  "*" -> 2
  "/" -> 2
  "^" -> 4
  "!" -> 5
  _ -> 0

binary :: String -> Number -> Number -> Result
binary op a b = case op of
  "+" -> finite (a + b)
  "-" -> finite (a - b)
  "*" -> finite (a * b)
  "/" -> divide a b
  "^" | a == 0.0 && b < 0.0 -> Left DivisionByZero
  "^" -> finite (N.pow a b)
  _ -> Left UnexpectedText

evaluate :: Angle -> Number -> String -> Result
evaluate angle ans raw
  | S.length raw > maxLength = Left TooLong
  | otherwise = do
      result <- parse 0 1 (normalize raw)
      if trim result.rest == "" then Right result.value else Left UnexpectedText
  where
  substitute old new = replaceAll (Pattern old) (Replacement new)
  normalize = toLower >>> substitute "−" "-" >>> substitute "÷" "/" >>> substitute "×" "*"

  -- Power accepts another power to its right. Unary signs parse from rank 3.
  parse :: Int -> Int -> String -> Parsed
  parse depth floorRank input
    | depth > 32 = Left TooDeep
    | otherwise = prefix depth (trim input) >>= extend
    where
    extend { value, rest } =
      let
        text = trim rest
        op = S.take 1 text
        rank = precedence op
        tail = S.drop 1 text
      in
        if rank < floorRank then Right { value, rest: text }
        else if op == "!" then do
          next <- factorial value
          extend { value: next, rest: tail }
        else do
          rhs <- parse (depth + 1) (if op == "^" then rank else rank + 1) tail
          next <- binary op value rhs.value
          extend { value: next, rest: rhs.rest }

  prefix :: Int -> String -> Parsed
  prefix depth text = case S.uncons text of
    Nothing -> Left MissingOperand
    Just { head: c, tail }
      | c == '-' || c == '+' -> do
          unary <- parse (depth + 1) 3 tail
          pure (if c == '-' then unary { value = -unary.value } else unary)
      | c == '(' -> group depth tail
      | c == 'π' -> Right { value: N.pi, rest: tail }
      | digit c || c == '.' -> literal text
      | otherwise ->
          let
            name = S.takeWhile (\ch -> (ch >= 'a' && ch <= 'z') || digit ch) text
            rest = trim (S.drop (S.length name) text)
          in case name of
            "" -> Left MissingOperand
            "ans" -> Right { value: ans, rest }
            "pi" -> Right { value: N.pi, rest }
            "e" -> Right { value: N.e, rest }
            _ | S.take 1 rest == "(" -> do
              arg <- group depth (S.drop 1 rest)
              value <- callFunction angle name arg.value
              Right { value, rest: arg.rest }
            _ -> Left UnknownFunction

  group :: Int -> String -> Parsed
  group depth text = do
    inner <- parse (depth + 1) 1 text
    if S.take 1 inner.rest == ")" then Right (inner { rest = S.drop 1 inner.rest })
    else Left MissingClose
