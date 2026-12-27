// GTK 4 APIs missing from the pinned purescript-gjs bindings.
import Gtk from "gi://Gtk?version=4.0";
import Gdk from "gi://Gdk?version=4.0";
import layout from "../../src/arc.ui";
import style from "../../src/arc.css";

export const buildWidgets = () => {
  const css = new Gtk.CssProvider();
  css.load_from_string(style);
  Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), css,
    Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
  const builder = Gtk.Builder.new_from_string(layout, -1);
  return Object.fromEntries(["window", "angle", "toggle", "answer", "entry",
    "status", "pad", "history", "empty"].map(id => [id, builder.get_object(id)]));
};

export const addWindow = app => win => () => app.add_window(win);
export const present = win => () => win.present();
export const attach = grid => button => x => y => w => h => () => grid.attach(button, x, y, w, h);
export const styleKey = button => cls => hint => () => {
  button.add_css_class(cls);
  button.set_tooltip_text(hint);
  button.set_focus_on_click(false);
};
export const buttonText = button => text => () => button.set_label(text);
export const labelText = label => text => () => label.set_label(text);
export const labelStyle = label => classes => () => label.set_css_classes(classes);
export const focus = entry => () => entry.grab_focus_without_selecting();
export const setText = entry => text => () => entry.set_text(text);
export const position = entry => offset => () => entry.set_position(offset);
export const selection = entry => () => {
  const [, start, end] = entry.get_selection_bounds();
  return {start, end};
};
export const capture = win => callback => () => {
  const keys = new Gtk.EventControllerKey();
  keys.set_propagation_phase(Gtk.PropagationPhase.CAPTURE);
  keys.connect("key-pressed", (_, key, code, state) => callback({
    name: Gdk.keyval_name(key),
    text: String.fromCodePoint(Gdk.keyval_to_unicode(key)),
    ctrl: !!(state & Gdk.ModifierType.CONTROL_MASK),
    alt: !!(state & (Gdk.ModifierType.ALT_MASK | Gdk.ModifierType.SUPER_MASK))
  })());
  win.add_controller(keys);
};
