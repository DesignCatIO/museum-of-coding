## State shared by the expression entry, keypad, and angle controls.
import std/[strutils, unicode]
import engine

type
  Record* = object
    input*: string
    unit*: Angle
    value*: float
  Session* = object
    input*, error*: string
    unit*: Angle
    ans*: float
    committed*: bool
    history*: seq[Record]
    cursor: int

proc edit*(s: var Session, text: string) =
  # Native changes before the end (including backspace) are corrections.
  # An appended token after Enter starts a new computation instead.
  var next = text
  if s.committed and text.len > s.input.len and text.startsWith(s.input):
    let suffix = text[s.input.len..^1]
    next = suffix
    for op in ["+", "-", "−", "*", "×", "/", "÷", "^", "!"]:
      if suffix.startsWith(op):
        next = "Ans" & suffix
        break
  s.input = next
  s.committed = false
  s.error = if next.len > MaxInput: "Input exceeds 512 bytes" else: ""

proc press*(s: var Session, key: string, first, last: int): int =
  ## Replace a GTK selection, using character offsets even for π, × or ÷.
  let start = if first == last and key == "⌫": max(0, first - 1) else: first
  let prefix = s.input.runeSubStr(0, start)
  let suffix = s.input.runeSubStr(last)
  let token = if key == "⌫": "" else: key
  if first != last or last != s.input.runeLen: s.committed = false
  s.edit(prefix & token & suffix)
  s.input.runeLen - suffix.runeLen

proc current*(s: Session): float =
  if s.committed: s.ans
  else: evaluate(s.input, s.unit, s.ans)

proc submit*(s: var Session, converting = false) =
  if s.committed and not converting: return
  try:
    var value = s.current()
    if converting:
      value = convert(value, s.unit)
      s.unit = s.unit.other
      s.input = display(value)
    s.error = ""
    s.committed = true
    s.ans = value
    s.history.add Record(input: s.input, unit: s.unit, value: value)
    if s.history.len > 20: s.history.delete(0)
    s.cursor = s.history.len
  except CalcError as exc:
    s.error = exc.msg

proc recall*(s: var Session) =
  if s.history.len == 0: return
  if s.cursor == 0: s.cursor = s.history.len
  dec s.cursor
  let record = s.history[s.cursor]
  s.input = record.input
  s.unit = record.unit
  s.ans = record.value
  s.error = ""
  s.committed = true
