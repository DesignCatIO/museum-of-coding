open Expression

type phase = Editing | Committed of float | Rejected of problem

type t = {
  source : string;
  parsed : (expr, problem) result;
  mode : mode;
  ans : float option;
  phase : phase;
}

let initial = {
  source = ""; parsed = parse ""; mode = Deg; ans = None; phase = Editing
}

let edit t source = { t with source; parsed = parse source; phase = Editing }
let switch t mode = if mode = t.mode then t else { t with mode; phase = Editing }
let outline t = Result.to_option t.parsed

let compute t = Result.bind t.parsed (evaluate ~mode:t.mode ~ans:t.ans)

let commit t =
  match t.phase with
  | Committed _ -> t
  | Editing | Rejected _ ->
      match compute t with
      | Ok x -> { t with ans = Some x; phase = Committed x }
      | Error p -> { t with phase = Rejected p }

type key = Insert of string | Wrap of string | Backspace

(* A continuing operator references the saved float. Never parse a rounded
   display value back into the expression. Manual selections take priority. *)
let continuation t ~at_end key =
  match t.phase, at_end with
  | (Editing | Rejected _), _ | Committed _, false -> None
  | Committed _, true ->
    match key with
    | Insert ("+" | "-" | "−" | "*" | "×" | "/" | "÷" | "^" | "!" as op) ->
        Some ("Ans" ^ op)
    | Insert ")" | Backspace -> None
    | Insert s -> Some s
    | Wrap name -> Some (name ^ "(Ans)")

let length text = String.fold_left (fun n c ->
    if Char.code c land 0xc0 = 0x80 then n else n + 1) 0 text

let byte_index text offset =
  let rec walk i n =
    if n = 0 then i
    else walk (i + Uchar.utf_decode_length (String.get_utf_8_uchar text i)) (n - 1)
  in
  walk 0 offset

let press t where key =
  let size = length t.source in
  match continuation t ~at_end:(where = Caret size) key with
  | Some source -> edit t source, length source
  | None ->
      let start, stop =
        match where, key with
        | Caret i, Backspace -> max 0 (i - 1), i
        | Caret i, _ -> i, i
        | Span (a, b), _ -> min a b, max a b
      in
      let a = byte_index t.source start and b = byte_index t.source stop in
      let replacement =
        match key with
        | Backspace -> ""
        | Insert s -> s
        | Wrap name when a = b -> name ^ "("
        | Wrap name -> name ^ "(" ^ String.sub t.source a (b - a) ^ ")"
      in
      let source =
        String.sub t.source 0 a ^ replacement ^
        String.sub t.source b (String.length t.source - b)
      in
      edit t source, start + length replacement
