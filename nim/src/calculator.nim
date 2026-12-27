import owlkettle, owlkettle/bindings/gtk
import engine, session

# Native GTK entry conventions, including selection offsets in characters.
proc gtk_editable_get_position(w: GtkWidget): cint {.importc.}
proc gtk_editable_get_selection_bounds(w: GtkWidget, a, b: ptr cint): cint {.importc.}
proc gtk_entry_grab_focus_without_selecting(w: GtkWidget): cint {.importc.}

viewable Dial:
  calc: Session
  expanded: bool
  editor: GtkWidget
  caret: int = -2
  pending: string

renderable Formula of Entry:
  hooks:
    beforeBuild:
      state.internalWidget = gtk_entry_new()
    afterBuild:
      DialState(state.app).editor = state.internalWidget
    update:
      # The base Entry has now applied any text replacement with signals
      # disconnected. Ordinary keyboard edits retain GTK's own cursor.
      let app = DialState(state.app)
      if app.caret != -2:
        gtk_editable_set_position(state.internalWidget, app.caret.cint)
        app.caret = -2

proc focus(app: DialState, caret = -2) =
  discard gtk_entry_grab_focus_without_selecting(app.editor)
  app.caret = caret

proc finishEdit(data: pointer): cbool {.cdecl.} =
  let app = cast[DialState](data)
  app.pending = ""
  app.caret = -1
  discard app.redraw()
  return 0

proc activate(app: DialState, token: string) =
  case token
  of "C": app.calc.edit("")
  of "=": app.calc.submit()
  of "convert": app.calc.submit(converting = true)
  of "recall": app.calc.recall()
  of "more":
    app.expanded = not app.expanded
    app.focus()
    return
  else:
    var a, b: cint
    if gtk_editable_get_selection_bounds(app.editor, addr a, addr b) == 0:
      a = gtk_editable_get_position(app.editor)
      b = a
    app.focus(app.calc.press(token, a, b))
    return
  app.focus(-1)

type Key = tuple[face, token, hint: string]
const
  functions: array[5, Key] = [
    ("sin", "sin(", "Sine"), ("cos", "cos(", "Cosine"),
    ("tan", "tan(", "Tangent"), ("ln", "ln(", "Natural logarithm"),
    ("π", "π", "Pi")]
  folded: array[10, Key] = [
    ("asin", "asin(", "Inverse sine"), ("acos", "acos(", "Inverse cosine"),
    ("atan", "atan(", "Inverse tangent"), ("log₁₀", "log10(", "Base-10 logarithm"),
    ("e", "e", "Euler’s number"), ("1/x", "inv(", "Reciprocal"),
    ("n!", "!", "Factorial of the preceding value"), ("eˣ", "exp(", "Exponential"),
    ("10ˣ", "10^(", "Power of ten"), ("EE", "E", "Scientific notation, as in 1E−3")]
  pad: array[24, Key] = [
    ("C", "C", "Clear entry (Esc)"), ("(", "(", "Open parenthesis"),
    (")", ")", "Close parenthesis"), ("⌫", "⌫", "Backspace"), ("÷", "÷", "Divide (/)"),
    ("√x", "sqrt(", "Square root"), ("7","7",""), ("8","8",""), ("9","9",""),
    ("×", "×", "Multiply (*)"),
    ("x²", "sq(", "Square"), ("4","4",""), ("5","5",""), ("6","6",""),
    ("−", "−", "Subtract or negate (-)"),
    ("xʸ", "^", "Raise to power (^)"), ("1","1",""), ("2","2",""), ("3","3",""),
    ("+", "+", "Add"),
    ("Ans", "Ans", "Last result"), ("0","0",""), (".",".","Decimal point"),
    ("=", "=", "Evaluate (Enter)")]

proc reading(s: Session): tuple[answer, caption: string] =
  if s.error.len > 0: return ("—", s.error)
  if s.input.len == 0: return ("0", "0 " & $s.unit & "  ≈  0 " & $s.unit.other)
  try:
    let x = s.current()
    result.answer = display(x)
    result.caption = result.answer & " " & $s.unit & "  ≈  " &
                     display(convert(x, s.unit)) & " " & $s.unit.other
  except CalcError:
    if result.answer.len > 0: result.caption = "Conversion out of range"
    else: result = ("…", "Press Enter to check the expression")

method view(app: DialState): Widget =
  let
    s = app.calc
    (answer, caption) = s.reading()
    answerStyle = if answer.len <= 11: "answer" elif answer.len <= 15: "medium" else: "compact"
  result = gui:
    Window:
      title = "Unit Dial"
      defaultSize = (412, 580)
      HeaderBar {.addTitlebar.}:
        Button {.addLeft.}:
          text = "Recall"
          sensitive = s.history.len > 0
          tooltip = "Step back through the last 20 results and angle modes"
          proc clicked() = app.activate("recall")
      Box(orient = OrientY, margin = 16, spacing = 10):
        Box(orient = OrientY, spacing = 3) {.expand: false.}:
          Formula:
            placeholder = "Enter an expression"
            xAlign = 1.0
            text = if app.pending.len > 0: app.pending else: s.input
            style = [StyleClass("formula")]
            tooltip = "Type a formula, then press Enter"
            proc changed(text: string) =
              app.calc.edit(text)
              if app.calc.input != text:
                # GTK must finish the current undo transaction before we
                # replace the formula with a fresh input or Ans operation.
                app.pending = text
                discard g_idle_add_full(-100, finishEdit, cast[pointer](app), nil)
            proc activate() = app.activate("=")
          Box(orient = OrientX, spacing = 8):
            Label {.expand: false.}:
              text = if s.error.len > 0: "Error"
                     elif s.committed: "Ans"
                     elif s.input.len > 0: "Live"
                     else: ""
              style = [LabelHeading]
            Label:
              xAlign = 1.0
              text = answer
              sizeRequest = (-1, 58)
              style = [StyleClass(answerStyle)]
          Label:
            xAlign = 1.0
            text = caption
            wrap = true
            style = [StyleClass(if s.error.len > 0: "problem" else: "conversion")]
        Box(orient = OrientX, spacing = 6) {.expand: false.}:
          Box(style = [BoxLinked]) {.expand: false.}:
            for unit in [DEG, RAD]:
              ToggleButton:
                state = s.unit == unit
                text = $unit
                tooltip = "Use " & $unit & " for trigonometry"
                proc changed(active: bool) =
                  app.calc.unit = unit
                  app.focus()
          Button:
            text = "Convert to " & $s.unit.other
            sensitive = s.input.len > 0
            tooltip = "Convert the displayed value and switch unit"
            style = [ButtonFlat]
            proc clicked() = app.activate("convert")
          Button {.expand: false.}:
            text = if app.expanded: "Less ▴" else: "More ▾"
            tooltip = "Inverse trig, logs, powers, factorial and reciprocal"
            proc clicked() = app.activate("more")
        Grid {.expand: false.}:
          columnHomogeneous = true
          columnSpacing = 7
          rowSpacing = 7
          for i, key in functions:
            Button {.x: i, y: 0, hExpand: true.}:
              text = key.face
              style = [StyleClass("function")]
              tooltip = key.hint
              proc clicked() = app.activate(key.token)
          if app.expanded:
            for i, key in folded:
              Button {.x: i mod 5, y: 1 + i div 5, hExpand: true.}:
                text = key.face
                style = [StyleClass("function")]
                tooltip = key.hint
                proc clicked() = app.activate(key.token)
        Grid:
          rowHomogeneous = true
          columnHomogeneous = true
          rowSpacing = 7
          columnSpacing = 7
          for i, key in pad:
            let group = if key.token == "=": ButtonSuggested
                        elif i == 0: StyleClass("clear")
                        elif i mod 5 == 4: StyleClass("operator")
                        elif i < 5 or i mod 5 == 0: StyleClass("utility")
                        else: StyleClass("digit")
            Button {.x: i mod 5, y: i div 5, width: (if i == 23: 2 else: 1),
                     hExpand: true, vExpand: true.}:
              text = key.face
              tooltip = key.hint
              style = [StyleClass("key"), group]
              shortcut = if i == 0: "Escape" else: ""
              proc clicked() = app.activate(key.token)

proc initialFocus(state: WidgetState) =
  DialState(state).focus()

const Styles = staticRead("dial.css")
brew(gui(Dial()), startupEvents = [ApplicationEvent(initialFocus)],
     stylesheets = [newStylesheet(Styles)])
