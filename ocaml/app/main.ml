open Arbor.Expression
open Arbor.Session
open Style

let () =
  ignore (GMain.init ());
  install ();
  let window = GWindow.window ~title:"Arbor" () in
  window#set_default_size ~width:794 ~height:640;
  ignore (window#connect#destroy ~callback:GMain.quit);
  let pane = GPack.paned `HORIZONTAL ~packing:window#add () in
  let panel = GPack.vbox ~width:472 ~spacing:13 ~border_width:22
      ~packing:(pane#pack2 ~resize:true ~shrink:false) () in
  let top = GPack.hbox ~spacing:4 ~packing:panel#pack () in
  tag (GMisc.label ~text:"EXPRESSION" ~xalign:0. ~packing:(top#pack ~expand:true) ()) "caption";
  let mode_button ?group label =
    let b = GButton.radio_button ?group ~draw_indicator:false ~label ~packing:top#pack () in
    b#set_focus_on_click false;
    tag b "mode";
    b
  in
  let deg = mode_button "DEG" in
  let rad = mode_button ~group:deg#group "RAD" in
  deg#set_active true;
  let entry = GEdit.entry ~width_chars:10 ~xalign:1. ~placeholder_text:"Enter an expression"
      ~packing:panel#pack () in
  let output = GPack.hbox ~spacing:8 ~height:53 ~packing:panel#pack () in
  let caption = GMisc.label ~xalign:0. ~packing:output#pack () in
  tag caption "caption";
  let result = GMisc.label ~xalign:1. ~selectable:true ~packing:(output#pack ~expand:true) () in
  tag result "result";
  let state = ref initial in
  let select where =
    entry#misc#grab_focus ();
    match where with
    | Span (start, stop) -> entry#select_region ~start ~stop
    | Caret pos -> entry#set_position pos
  in
  let position () =
    match entry#selection with
    | None -> Caret entry#position
    | Some (a, b) -> Span (a, b)
  in
  let rebuild = Outline.create pane select in
  pane#set_position 240;
  let render () =
    let t = !state in
    let label, value, issue =
      match t.phase with
      | Committed x -> "RESULT", display x, false
      | Rejected p -> "ERROR", p.message, true
      | Editing when t.source = "" -> "RESULT", "0", false
      | Editing ->
          match compute t with
          | Ok x -> "LIVE", display x, false
          | Error _ -> "EDITING", "…", false
    in
    let style = result#misc#style_context in
    style#remove_class "issue";
    style#remove_class "long";
    if issue then tag result "issue" else if String.length value > 13 then tag result "long";
    caption#set_text label;
    result#set_text value;
    let mode = if t.mode = Deg then "DEG" else "RAD" in
    window#set_title (Printf.sprintf "Arbor · %s · %s" mode value)
  in
  let update source =
    state := edit !state source;
    rebuild (outline !state);
    render ()
  in
  ignore (entry#connect#changed ~callback:(fun () -> update entry#text));
  let set source pos =
    if source = entry#text then update source else entry#set_text source;
    select (Caret pos)
  in
  let press_key key =
    let next, pos = press !state (position ()) key in
    set next.source pos
  in
  let clear () = set "" 0 in
  let calculate () =
    state := commit !state;
    render ();
    match !state.phase with
    | Rejected p -> select p.where
    | Committed _ | Editing -> select (Caret entry#text_length)
  in
  let on_mode mode (b : GButton.radio_button) =
    ignore (b#connect#toggled ~callback:(fun () ->
        if b#active then begin
          state := switch !state mode;
          render ();
          select (position ())
        end))
  in
  on_mode Deg deg;
  on_mode Rad rad;
  let grid () =
    GPack.grid ~row_homogeneous:true ~col_homogeneous:true ~row_spacings:7 ~col_spacings:7
      ~packing:(panel#pack ~expand:true) ()
  in
  let key (grid : GPack.grid) left top ?(width=1) style label tip callback =
    let b = GButton.button ~label ~packing:(grid#attach ~left ~top ~width) () in
    b#set_hexpand true;
    b#set_vexpand true;
    b#set_focus_on_click false;
    b#set_tooltip_text tip;
    tag b style;
    ignore (b#connect#clicked ~callback)
  in
  let science = grid () in
  let fn label name = label, name ^ "(x)", Wrap name in
  let symbol label value = label, value, Insert label in
  List.iteri (fun n (label, tip, action) ->
      key science (n mod 6) (n / 6) "science" label tip (fun () -> press_key action))
    [ fn "sin" "sin"; fn "cos" "cos"; fn "tan" "tan";
      fn "asin" "asin"; fn "acos" "acos"; fn "atan" "atan";
      fn "x²" "square"; fn "√x" "sqrt"; fn "1/x" "inv"; fn "x!" "fact";
      "xʸ", "Raise to a power (^)", Insert "^"; fn "exp" "exp";
      fn "ln" "ln"; fn "log₁₀" "log10"; symbol "π" "Pi"; symbol "e" "Euler's number";
      symbol "(" "Open parenthesis"; symbol ")" "Close parenthesis" ];
  let pad = grid () in
  let input ?width x y style label =
    key pad x y ?width style label label (fun () -> press_key (Insert label))
  in
  List.iteri (fun n digit -> input (n mod 3) (n / 3) "digit" digit)
    ["7"; "8"; "9"; "4"; "5"; "6"; "1"; "2"; "3"];
  input ~width:2 0 3 "digit" "0";
  input 2 3 "digit" ".";
  List.iteri (fun row op -> input 3 row "operator" op) ["÷"; "×"; "−"; "+"];
  key pad 4 0 "edit" "⌫" "Backspace" (fun () -> press_key Backspace);
  key pad 4 1 "edit" "AC" "Clear expression (Escape)" clear;
  input 4 2 "recall" "Ans";
  key pad 4 3 "equals" "=" "Calculate (Enter)" calculate;
  ignore (entry#connect#activate ~callback:calculate);
  ignore (window#event#connect#key_press ~callback:(fun event ->
      let key = GdkEvent.Key.keyval event and mods = GdkEvent.Key.state event in
      if key = GdkKeysyms._Escape then (clear (); true)
      else if List.mem `CONTROL mods && key = GdkKeysyms._q then (window#destroy (); true)
      else false));
  (* Let GtkEntry handle ordinary edits, shortcuts, compose and clipboard.
     Consume only '=' and a single keystroke that starts a new expression. *)
  ignore (entry#event#connect#key_press ~callback:(fun event ->
      let mods = GdkEvent.Key.state event in
      if List.mem `CONTROL mods || List.mem `MOD1 mods then false
      else
        let s = GdkEvent.Key.string event in
        if s = "=" then (calculate (); true)
        else if String.length s = 1 && s.[0] >= ' ' && s.[0] <= '~' then
          let at_end = position () = Caret entry#text_length in
          match continuation !state ~at_end (Insert s) with
          | Some source -> set source (length source); true
          | None -> false
        else false));
  update "";
  window#show ();
  select (Caret 0);
  GMain.main ()
