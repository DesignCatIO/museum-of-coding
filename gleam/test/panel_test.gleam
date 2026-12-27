import arcdesk
import desk
import gleam/dict
import gleam/list
import gleam/option.{Some}
import gleam/string
import panel
import plushie/command
import plushie/event
import plushie/node.{DictVal, FloatVal, StringVal}
import plushie/tree

pub fn layout_test() {
  let root = panel.view(desk.initial()) |> tree.normalize
  assert dict.get(root.props, "width") == Ok(FloatVal(512.0))
  let assert Ok(DictVal(minimum)) = dict.get(root.props, "min_size")
  assert dict.get(minimum, "height") == Ok(FloatVal(700.0))
  let assert Some(input) = tree.find(root, panel.field)
  assert input.kind == "text_input"
  let assert Some(screen) = tree.find(root, "panel/body/readout")
  assert dict.get(screen.props, "size") == Ok(FloatVal(44.0))
  let buttons = tree.find_all(root, fn(node) { node.kind == "button" })
  assert list.length(buttons) == 40
  list.each(buttons, fn(button) {
    let assert Ok(StringVal(label)) = dict.get(button.props, "label")
    assert label != ""
    let assert [id, ..] = list.reverse(string.split(button.id, "/"))
    assert panel.action(id) != desk.Ignore
  })
}

pub fn focus_and_react_test() {
  let msg = arcdesk.message(event.WidgetClick("√x", []))
  let #(editing, commands) = arcdesk.react(desk.initial(), msg)
  assert editing.input == "sqrt("
  let assert command.Batch([
    command.SendAfter(110, desk.Preview(1)),
    command.Batch([command.Focus(id), _]),
  ]) = commands
  assert id == panel.field
  let invalid = desk.update(editing, desk.Commit)
  let root = panel.view(invalid) |> tree.normalize
  let assert Some(status) = tree.find(root, "panel/body/status")
  assert dict.get(status.props, "style") == Ok(StringVal("danger"))
  let corrected =
    invalid |> desk.update(desk.Edit("sqrt(4)")) |> desk.update(desk.Commit)
  let root = panel.view(corrected) |> tree.normalize
  assert tree.exists(root, "panel/body/history/result-0")
  let assert Some(screen) = tree.find(root, "panel/body/readout")
  assert dict.get(screen.props, "content") == Ok(StringVal("2"))
}
