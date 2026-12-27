import desk.{type Message, type Model}
import engine.{Degrees, Radians}
import gleam/dict
import gleam/int
import gleam/list
import gleam/string
import plushie/node.{type Node, DictVal, FloatVal}
import plushie/prop/alignment.{Center, Right}
import plushie/prop/font.{Monospace}
import plushie/prop/length.{Fill, Fixed}
import plushie/prop/padding
import plushie/ui
import plushie/widget/button
import plushie/widget/text
import plushie/widget/text_input
import plushie/widget/window

pub const field = "panel/body/input"

const keys = [
  ["sin", "cos", "tan", "asin", "acos", "atan"],
  ["√x", "x²", "1/x", "ln", "log10", "exp"],
  ["π", "e", "(", ")", "^", "!"],
  ["7", "8", "9", "÷", "Clear"],
  ["4", "5", "6", "×", "Del"],
  ["1", "2", "3", "−", "Ans"],
  ["0", ".", "E", "+", "="],
]

pub fn action(id: String) -> Message {
  case id {
    "DEG" -> desk.SetAngle(Degrees)
    "RAD" -> desk.SetAngle(Radians)
    "Clear" -> desk.Clear
    "Del" -> desk.Backspace
    "=" -> desk.Commit
    "√x" -> desk.Append("sqrt(")
    "x²" -> desk.Append("sq(")
    "reciprocal" -> desk.Append("inv(")
    "sin" | "cos" | "tan" | "asin" | "acos" | "atan" | "ln" | "log10" | "exp" ->
      desk.Append(id <> "(")
    "result-" <> index ->
      case int.parse(index) {
        Ok(n) -> desk.SelectResult(n)
        _ -> desk.Ignore
      }
    _ ->
      case list.any(keys, fn(line) { list.contains(line, id) }) {
        True -> desk.Append(id)
        False -> desk.Ignore
      }
  }
}

fn key(label: String) -> Node {
  let style = case label {
    "=" -> button.Success
    "Clear" -> button.Danger
    "+" | "−" | "×" | "÷" -> button.Primary
    "0" | "1" | "2" | "3" | "4" | "5" | "6" | "7" | "8" | "9" | "." ->
      button.Secondary
    _ -> button.Subtle
  }
  let id = case label {
    "1/x" -> "reciprocal"
    _ -> label
  }
  button.new(id, label)
  |> button.style(style)
  |> button.width(Fill)
  |> button.height(Fixed(42.0))
  |> button.build
}

fn mode_button(mode: engine.Angle, selected: engine.Angle) -> Node {
  let label = mode_name(mode)
  let style = case mode == selected {
    True -> button.Primary
    False -> button.Secondary
  }
  button.new(label, label)
  |> button.width(Fixed(72.0))
  |> button.height(Fixed(34.0))
  |> button.style(style)
  |> button.build
}

fn mode_name(mode: engine.Angle) -> String {
  case mode {
    Degrees -> "DEG"
    Radians -> "RAD"
  }
}

fn result_button(entry: desk.Entry, index: Int) -> Node {
  let source = case string.length(entry.source) > 18 {
    True -> string.slice(entry.source, 0, 17) <> "…"
    False -> entry.source
  }
  let label =
    mode_name(entry.angle)
    <> "    "
    <> source
    <> "    =    "
    <> engine.display(entry.value)
  button.new("result-" <> int.to_string(index), label)
  |> button.width(Fill)
  |> button.height(Fixed(30.0))
  |> button.padding(padding.xy(3.0, 8.0))
  |> button.style(button.Subtle)
  |> button.build
}

pub fn view(model: Model) -> Node {
  let #(reading, caption, style) = case model.reading {
    desk.Invalid(error) -> #("—", error, text.DangerStyle)
    desk.Pending -> #("…", "Editing", text.SecondaryStyle)
    desk.Estimate(value) -> #(
      engine.display(value),
      "Preview",
      text.PrimaryStyle,
    )
    desk.Saved -> #(
      engine.display(model.ans),
      "Saved to Ans",
      text.SuccessStyle,
    )
    desk.Ready -> #(
      "0",
      "Enter to save   ·   Esc to clear",
      text.SecondaryStyle,
    )
  }
  let size = case string.length(reading) > 14 {
    True -> 34.0
    False -> 44.0
  }
  let header =
    ui.row("angles", [ui.spacing(8), ui.align_y(Center), ui.width(Fill)], [
      mode_button(Degrees, model.angle),
      mode_button(Radians, model.angle),
      ui.space("spacer", [ui.width(Fill)]),
      text.new("ans", "Ans  " <> engine.display(model.ans))
        |> text.size(15.0)
        |> text.font(Monospace)
        |> text.build,
    ])
  let screen =
    text.new("readout", reading)
    |> text.align_x(Right)
    |> text.width(Fill)
    |> text.height(Fixed(56.0))
    |> text.align_y(Center)
    |> text.size(size)
    |> text.font(Monospace)
    |> text.build
  let input =
    text_input.new("input", model.input)
    |> text_input.width(Fill)
    |> text_input.padding(padding.all(10.0))
    |> text_input.size(20.0)
    |> text_input.font(Monospace)
    |> text_input.placeholder("Expression")
    |> text_input.on_submit(True)
    |> text_input.build
  let status =
    text.new("status", caption)
    |> text.size(15.0)
    |> text.style(style)
    |> text.height(Fixed(20.0))
    |> text.build
  let keypad =
    list.index_map(keys, fn(line, index) {
      ui.row(
        "keys-" <> int.to_string(index),
        [ui.width(Fill), ui.spacing(6)],
        list.map(line, key),
      )
    })
  let history =
    ui.column(
      "history",
      [ui.width(Fill), ui.height(Fixed(122.0)), ui.spacing(4)],
      [
        text.new("recent", "RECENT   /   select a value for Ans")
          |> text.size(13.0)
          |> text.font(Monospace)
          |> text.style(text.PrimaryStyle)
          |> text.build,
        ..list.index_map(model.history, result_button)
      ],
    )
  let body =
    ui.column(
      "body",
      [
        ui.width(Fill),
        ui.max_width(540.0),
        ui.spacing(8),
        ui.padding(padding.all(16.0)),
      ],
      list.flatten([[header, screen, input, status], keypad, [history]]),
    )
  let title = "Arcdesk   ·   " <> mode_name(model.angle) <> "   ·   " <> reading
  // Dimensions in a window update resize it again. Send them only on launch.
  let frame = case model.revision {
    0 -> window.new("main") |> window.width(512.0) |> window.height(720.0)
    _ -> window.new("main")
  }
  frame
  |> window.title(title)
  |> window.push(
    ui.container(
      "panel",
      [ui.width(Fill), ui.height(Fill), ui.align_x(Center), ui.align_y(Center)],
      [body],
    ),
  )
  |> window.build
  // Renderer 0.5.1 reads an object here, while window.min_size sends a list.
  |> node.with_prop(
    "min_size",
    DictVal(
      dict.from_list([#("width", FloatVal(480.0)), #("height", FloatVal(700.0))]),
    ),
  )
}
