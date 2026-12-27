import engine.{type Angle, Degrees}
import gleam/list
import gleam/string

pub type Entry {
  Entry(source: String, angle: Angle, value: Float)
}

pub type Reading {
  Ready
  Pending
  Estimate(Float)
  Invalid(String)
  Saved
}

pub type Model {
  Model(
    input: String,
    angle: Angle,
    ans: Float,
    reading: Reading,
    revision: Int,
    history: List(Entry),
  )
}

pub type Message {
  Edit(String)
  Append(String)
  Backspace
  Clear
  SetAngle(Angle)
  Preview(Int)
  Commit
  SelectResult(Int)
  Focus
  Ignore
  Close
}

pub fn initial() -> Model {
  Model("", Degrees, 0.0, Ready, 0, [])
}

pub fn update(model: Model, message: Message) -> Model {
  case message {
    Edit(source) -> edit(model, source)
    Append(fragment) -> edit(model, model.input <> fragment)
    Backspace -> edit(model, string.drop_end(model.input, 1))
    Clear -> edit(model, "")
    SetAngle(angle) -> {
      let changed = Model(..model, angle:)
      case model.input {
        "" -> changed
        _ -> edit(changed, model.input)
      }
    }
    Preview(id) if id == model.revision && model.reading == Pending -> {
      let reading = case calculate(model) {
        Ok(value) -> Estimate(value)
        Error(reason) -> Invalid(reason)
      }
      Model(..model, reading:)
    }
    Commit if model.input != "" -> {
      case calculate(model) {
        Error(reason) ->
          Model(..model, reading: Invalid(reason), revision: model.revision + 1)
        Ok(value) -> {
          let entry = Entry(model.input, model.angle, value)
          save(
            Model(..model, history: [entry, ..list.take(model.history, 2)]),
            value,
          )
        }
      }
    }
    SelectResult(index) ->
      case list.drop(model.history, index) {
        [entry, ..] if index >= 0 -> save(model, entry.value)
        _ -> model
      }
    _ -> model
  }
}

fn calculate(model: Model) {
  engine.evaluate(model.input, model.angle, model.ans)
}

fn save(model: Model, value: Float) -> Model {
  Model(
    ..model,
    ans: value,
    input: "",
    reading: Saved,
    revision: model.revision + 1,
  )
}

fn edit(model: Model, source: String) -> Model {
  let input = case model.reading, string.pop_grapheme(source) {
    Saved, Ok(#(op, _)) ->
      case string.contains("+-*/^!×÷−", op) {
        True -> "Ans" <> source
        False -> source
      }
    _, _ -> source
  }
  let #(input, reading) = case input {
    "" -> #("", Ready)
    _ ->
      case
        string.code_unit_size(input) > 4 * engine.limit
        || string.length(input) > engine.limit
      {
        True -> #("", Invalid("Limit is 256 characters"))
        False -> #(input, Pending)
      }
  }
  Model(..model, input:, reading:, revision: model.revision + 1)
}
