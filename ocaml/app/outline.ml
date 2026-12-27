open Arbor.Expression
open Style

let label node =
  match node.term with
  | Number s -> s
  | Pi -> "π" | E -> "e" | Ans -> "Ans"
  | Neg _ -> "Negate" | Pos _ -> "Positive"
  | Call (fn, _) -> "Call " ^ fst (List.find (fun (_, f) -> f = fn) functions)
  | Binary (op, _, _) ->
      match op with
      | Add -> "+  Add" | Sub -> "−  Subtract" | Mul -> "×  Multiply"
      | Div -> "÷  Divide" | Pow -> "^  Power"

let create (pane : GPack.paned) select =
  let side = GPack.vbox ~width:190 ~spacing:17 ~packing:(pane#pack1 ~resize:false ~shrink:false) () in
  tag side "side";
  let header = GPack.hbox ~spacing:7 ~packing:side#pack () in
  header#set_margin_top 16;
  header#set_margin_start 19;
  tag (GMisc.label ~text:"λ" ~packing:header#pack ()) "lambda";
  tag (GMisc.label ~text:"Arbor" ~packing:header#pack ()) "brand";
  let caption = GMisc.label ~text:"EXPRESSION TREE" ~xalign:0. ~packing:side#pack () in
  tag caption "caption";
  caption#set_margin_start 20;
  let scroll = GBin.scrolled_window ~hpolicy:`AUTOMATIC ~vpolicy:`AUTOMATIC
      ~shadow_type:`NONE ~packing:(side#pack ~expand:true) () in
  scroll#set_margin_start 8;
  let columns = new GTree.column_list in
  let text = columns#add Gobject.Data.string in
  let start = columns#add Gobject.Data.int and stop = columns#add Gobject.Data.int in
  let model = GTree.tree_store columns in
  let tree = GTree.view ~model ~headers_visible:false ~enable_search:false
      ~packing:scroll#add () in
  tree#set_enable_tree_lines true;
  let cell = GTree.cell_renderer_text [`YPAD 7; `XPAD 5] in
  ignore (tree#append_column (GTree.view_column ~renderer:(cell, ["text", text]) ()));
  let guide = GMisc.label ~text:"Select a branch\nto edit its range." ~xalign:0.
      ~packing:side#pack () in
  guide#set_margin_start 20;
  guide#set_margin_bottom 20;
  tag guide "guide";
  let select_current () =
    match tree#selection#get_selected_rows with
    | [] -> ()
    | path :: _ ->
        let row = model#get_iter path in
        select (Span (model#get ~row ~column:start, model#get ~row ~column:stop))
  in
  (* GtkTreeView takes focus after changing selection on button press.
     Return to the editor on release, including a second click on a row. *)
  ignore (tree#selection#connect#changed ~callback:select_current);
  ignore (tree#event#connect#button_release ~callback:(fun _ ->
      select_current ();
      false));
  let rec insert ?parent node =
    let row = model#append ?parent () in
    model#set ~row ~column:text (label node);
    model#set ~row ~column:start node.start;
    model#set ~row ~column:stop node.stop;
    List.iter (insert ~parent:row) (children node)
  in
  fun root ->
    (* A connected model can auto-select another row during deletion,
       moving GtkEntry's caret in the middle of a replacement. *)
    tree#set_model None;
    model#clear ();
    Option.iter insert root;
    tree#set_model (Some (model :> GTree.model));
    tree#misc#set_sensitive (Option.is_some root);
    tree#expand_all ()
