let css = {|
window { background: #f6f6f0; color: #193835; font-family: "Adwaita Sans", sans-serif; }
.side, .side treeview.view { background: #153c38; color: #e3efe9; }
.side label { color: #e3efe9; }
.side .brand { font-size: 26px; font-weight: 800; }
.side .lambda { color: #ffc085; font: bold 30px monospace; }
.side .guide { color: #bad4cb; font-size: 13px; }
.side .caption { color: #bad4cb; }
.side treeview.view { font: 14px monospace; }
.side treeview.view:selected { background: #ffcd99; color: #14302a; }
.side treeview.view:hover:not(:selected) { background: #21534c; }
.side treeview.view expander { color: #bad4cb; }
.side treeview.view expander:selected { color: #14302a; }
paned > separator { background: #73938d; min-width: 3px; }
.caption { font-size: 12px; font-weight: 700; letter-spacing: 1.3px; color: #44605a; }
.result { color: #143c37; font-size: 40px; font-weight: 700; }
.result.long { font-size: 28px; }
.result.issue { font-size: 16px; color: #923019; }
entry {
  font: 21px monospace; color: #112f2c; background: white;
  border: 2px solid #becfc8; border-radius: 9px;
  padding: 7px 13px; box-shadow: none; caret-color: #007264;
}
entry:focus { border-color: #087466; }
entry selection { color: white; background: #08685d; }
button {
  color: #193835; border: 1px solid #ced8d1; border-radius: 9px;
  background: #fff; box-shadow: 0 1px #dce2db; text-shadow: none;
  padding: 4px; font-weight: 600; font-size: 21px; min-height: 35px; min-width: 38px;
}
button.science {
  border-color: transparent; background: #e5ece6; font-size: 16px;
  box-shadow: none; min-height: 30px;
}
button.mode {
  background: #e1ebe5; font-size: 12px; font-weight: 700; min-height: 20px;
  min-width: 45px; box-shadow: none;
}
button.operator { color: #13594c; background: #d0e7dc; font-size: 24px; }
button.edit { color: #7c341b; background: #f8e1d1; font-size: 16px; }
button.recall { font-size: 16px; }
button.equals, button.mode:checked { background: #096456; color: white; border-color: #096456; }
button:hover { background: #bedcd3; color: #0e3931; }
button.equals:hover, button.mode:checked:hover { background: #004438; color: white; }
button:active { background: #ffc085; color: #193835; }
button:focus { outline: 2px solid #b14b0f; outline-offset: -3px; }
|}

let install () =
  let provider = GObj.css_provider () in
  provider#load_from_data css;
  GtkData.StyleContext.add_provider_for_screen (Gdk.Screen.default ())
    provider#as_css_provider GtkData.StyleContext.ProviderPriority.application

let tag (w : #GObj.widget) name = w#misc#style_context#add_class name
