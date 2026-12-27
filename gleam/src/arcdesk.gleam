import desk.{type Message, type Model}
import gleam/dynamic/decode
import gleam/erlang/process
import gleam/io
import gleam/option.{Some}
import gleam/string
import panel
import plushie
import plushie/app
import plushie/command
import plushie/event
import plushie/prop/theme
import plushie/subscription

pub fn message(ev: event.Event) -> Message {
  case ev {
    event.WidgetClick(id, ..) -> panel.action(id)
    event.WidgetInput(_, _, value) | event.WidgetPaste(_, _, value) ->
      desk.Edit(value)
    event.WidgetSubmit(..) -> desk.Commit
    event.KeyPress(key: "Escape", ..) -> desk.Clear
    event.KeyPress(key: "q", modifiers: event.Modifiers(ctrl: True, ..), ..) ->
      desk.Close
    event.WindowOpened(..) -> desk.Focus
    event.WindowCloseRequested(_)
    | event.WindowClosed(_)
    | event.AllWindowsClosed -> desk.Close
    _ -> desk.Ignore
  }
}

pub fn react(model: Model, msg: Message) -> #(Model, command.Command(Message)) {
  let next = desk.update(model, msg)
  let preview = case
    next.reading == desk.Pending && next.revision != model.revision
  {
    True -> command.send_after(110, desk.Preview(next.revision))
    False -> command.none()
  }
  let focus = case msg {
    desk.Edit(source) if source == next.input -> command.none()
    desk.Preview(_) | desk.Ignore | desk.Close -> command.none()
    _ ->
      command.batch([
        command.focus(panel.field),
        command.MoveCursorToEnd(panel.field),
      ])
  }
  #(next, command.batch([preview, focus]))
}

@external(erlang, "erlang", "halt")
fn halt(status: Int) -> Nil

pub fn main() {
  let done = process.new_subject()
  let application =
    app.application(
      fn() { #(desk.initial(), command.focus(panel.field)) },
      fn(model, msg) {
        case msg {
          desk.Close -> process.send(done, 0)
          _ -> Nil
        }
        react(model, msg)
      },
      panel.view,
      message,
    )
    |> app.with_settings(fn() {
      app.Settings(..app.default_settings(), theme: Some(theme.CatppuccinMocha))
    })
    |> app.with_subscriptions(fn(_) {
      [
        subscription.on_key_press("keys"),
        subscription.on_window_open("opened"),
        subscription.on_window_close("closed"),
      ]
    })
    |> app.with_on_renderer_exit(fn(model, exit) {
      case decode.run(exit, decode.int) {
        Ok(0) -> process.send(done, 0)
        _ -> {
          io.println_error("Plushie renderer exited: " <> string.inspect(exit))
          process.send(done, 1)
        }
      }
      model
    })
  let opts =
    plushie.StartOpts(
      ..plushie.default_start_opts(),
      binary_path: Some("./plushie-renderer"),
    )
  case plushie.start(application, opts) {
    Error(err) -> {
      io.println_error(plushie.start_error_to_string(err))
      halt(1)
    }
    Ok(instance) -> {
      let supervisor = plushie.supervisor_pid(instance)
      process.unlink(supervisor)
      let status =
        process.new_selector()
        |> process.select(done)
        |> process.select_specific_monitor(process.monitor(supervisor), fn(_) {
          1
        })
        |> process.selector_receive_forever
      plushie.stop(instance)
      let _ =
        process.new_selector()
        |> process.select_monitors(fn(_) { Nil })
        |> process.selector_receive(1500)
      halt(status)
    }
  }
}
