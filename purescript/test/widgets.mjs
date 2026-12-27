// External GTK test driver. Inspect the bundled program without any app test hooks.
import GLib from "gi://GLib";
import Gio from "gi://Gio";
import Gtk from "gi://Gtk?version=4.0";

function assert(ok, message) {
  if (!ok) throw new Error(message);
}
const display = GLib.getenv("ARC_TEST_DISPLAY");
assert(display && display === GLib.getenv("DISPLAY"), "Run test/gui.sh");

function* walk(widget) {
  yield widget;
  for (let c = widget.get_first_child(); c; c = c.get_next_sibling())
    yield* walk(c);
}
function xdo(...args) {
  const process = Gio.Subprocess.new(["xdotool", ...args], Gio.SubprocessFlags.STDOUT_PIPE);
  const [, output] = process.communicate_utf8(null, null);
  assert(process.get_successful(), "xdotool " + args.join(" "));
  return output.trim();
}

function* exercise(win) {
  const objects = [...walk(win)];
  const find = id => objects.find(w => w.get_buildable_id() === id);
  const entry = find("entry");
  const status = find("status");
  const pad = find("pad");
  const history = find("history");
  const angle = find("angle");
  const toggle = find("toggle");
  const id = xdo("search", "--all", "--onlyvisible", "--pid",
    String(new Gio.Credentials().get_unix_pid()), "--name", "^Arc$");
  const keys = (...args) => xdo("windowfocus", "--sync", id, "key", "--delay", "25", ...args);
  const expect = text => assert(entry.text === text, "Expected " + text + ", saw " + entry.text);
  const button = label => [...walk(pad)].find(w => w instanceof Gtk.Button && w.label === label);
  const tap = label => button(label).emit("clicked");
  assert(entry.get_alignment() === 1 && entry.get_width() > 300, "readout geometry");
  assert(win.get_focus().is_ancestor(entry), "initial focus");
  assert(angle.label === "DEG" && !history.visible, "initial controls");
  for (let y = 0; y < 8; ++y)
    for (let x = 0; x < 5; ++x) {
      const b = pad.get_child_at(x, y);
      assert(b.get_mapped() && b.get_width() >= 40 && b.get_height() >= 30 && b.label, "grid");
      assert(!b.get_child().get_layout().is_ellipsized(), b.label + " truncated");
    }
  for (const name of ["sin","cos","tan","asin","acos","atan","π","e","ln","log₁₀",
    "x²","√x","1/x","exp","x!","xʸ","Ans"]) assert(button(name), "missing " + name);
  print("Layout and focus passed at " + win.get_width() + " × " + win.get_height());
  const six = button("6");
  const [, x, y] = six.translate_coordinates(win, six.get_width() / 2, six.get_height() / 2);
  const [dx, dy] = win.get_surface_transform();
  xdo("mousemove", "--window", id, String(Math.round(x + dx)), String(Math.round(y + dy)),
    "click", "1");
  yield;
  expect("6");
  tap("÷"); tap("0"); tap("=");
  expect("6÷0");
  assert(status.label === "Cannot divide by zero" && status.has_css_class("fault"), "typed error");
  keys("BackSpace", "2", "Return");
  yield;
  expect("3");
  assert(!status.has_css_class("fault"), "error cleared");
  keys("plus", "4", "Return");
  yield;
  expect("7");
  for (let i = 0; i < 3; ++i) {
    toggle.emit("clicked");
    yield;
    assert(history.get_mapped() && history.get_height() > 30, "expand history");
    toggle.emit("clicked");
    yield;
    assert(!history.get_mapped(), "collapse history");
  }
  keys("8");
  yield;
  expect("8");
  keys("Escape");
  yield;
  expect("");
  tap("sin"); tap("3"); tap("0"); tap(")"); tap("=");
  expect("0.5");
  angle.emit("clicked");
  assert(angle.label === "RAD", "angle toggle");
  tap("AC"); tap("cos"); tap("π"); tap(")"); tap("=");
  expect("-1");
  toggle.emit("clicked");
  yield;
  const records = [...walk(history)].filter(w => w instanceof Gtk.Button && w.get_mapped());
  assert(records[0].label.startsWith("RAD") && records[1].label.startsWith("DEG"), "angle history");
  records[1].emit("clicked");
  expect("0.5");
  print("Pointer, keyboard, correction, history, recall and angles passed");
}

let failure, driver, finished = false;
GLib.timeout_add(GLib.PRIORITY_DEFAULT, 250, () => {
  const win = Gtk.Window.list_toplevels().find(w => w.title === "Arc");
  if (!win?.get_mapped()) return GLib.SOURCE_CONTINUE;
  try {
    driver ??= exercise(win);
    if (!driver.next().done) return GLib.SOURCE_CONTINUE;
    finished = true;
  } catch (error) {
    failure = error;
  }
  win.close();
  return GLib.SOURCE_REMOVE;
});
await import("../bin/calc-gui");
if (failure) throw failure;
assert(finished, "Unexpected application exit");
