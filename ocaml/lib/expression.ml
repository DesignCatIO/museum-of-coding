type mode = Deg | Rad
type position = Caret of int | Span of int * int
type problem = { where : position; message : string }
exception Invalid of problem

let fail where message = raise (Invalid { where; message })
let limit = 512
let depth_limit = 64

type binary = Add | Sub | Mul | Div | Pow
type fn =
  | Sin | Cos | Tan | Asin | Acos | Atan
  | Sqrt | Square | Inv | Fact | Log10 | Ln | Exp

let functions =
  [ "sin", Sin; "cos", Cos; "tan", Tan; "asin", Asin; "acos", Acos;
    "atan", Atan; "sqrt", Sqrt; "square", Square; "inv", Inv; "fact", Fact;
    "log10", Log10; "log", Log10; "ln", Ln; "exp", Exp ]

type expr = { start : int; stop : int; term : term }
and term =
  | Number of string | Pi | E | Ans
  | Neg of expr | Pos of expr
  | Call of fn * expr
  | Binary of binary * expr * expr

let children node =
  match node.term with
  | Number _ | Pi | E | Ans -> []
  | Neg arg | Pos arg | Call (_, arg) -> [arg]
  | Binary (_, left, right) -> [left; right]

(* GTK entry offsets count Unicode characters. Keep one scanner byte per
   character, including when operators and pi came from the keypad. *)
let normalize source =
  let buf = Buffer.create 32 in
  let rec loop i =
    let at = Buffer.length buf in
    if i = String.length source then Buffer.contents buf
    else if at >= limit then fail (Caret at) "Limit of 512 characters"
    else
      let d = String.get_utf_8_uchar source i in
      let c =
        match Uchar.to_int (Uchar.utf_decode_uchar d) with
        | 0x2212 -> '-' | 0xd7 -> '*' | 0xf7 -> '/' | 0x3c0 -> '\128'
        | n when n < 128 -> Char.chr n
        | _ -> fail (Span (at, at + 1)) "Unsupported character"
      in
      Buffer.add_char buf c;
      loop (i + Uchar.utf_decode_length d)
  in
  loop 0

type token = Literal of string | Name of string | Op of binary
           | Open | Close | Bang | End
type located = { first : int; last : int; token : token }

let digit = function '0'..'9' -> true | _ -> false
let letter = function 'a'..'z' | 'A'..'Z' -> true | _ -> false

let lexer s =
  let i = ref 0 and n = String.length s in
  let peek () = if !i < n then s.[!i] else '\000' in
  let skip f = while !i < n && f s.[!i] do incr i done in
  fun () ->
    skip (function ' ' | '\t' | '\n' | '\r' -> true | _ -> false);
    let first = !i in
    let slice () = String.sub s first (!i - first) in
    let token =
      if !i = n then End
      else
        match peek () with
        | '0'..'9' | '.' ->
            skip digit;
            if peek () = '.' then begin
              incr i;
              if !i = first + 1 && not (digit (peek ())) then
                fail (Caret !i) "Expected a digit";
              skip digit
            end;
            if peek () = 'e' || peek () = 'E' then begin
              incr i;
              if peek () = '-' || peek () = '+' then incr i;
              if not (digit (peek ())) then fail (Caret !i) "Missing exponent";
              skip digit
            end;
            Literal (slice ())
        | c when letter c ->
            skip (fun c -> letter c || digit c);
            Name (String.lowercase_ascii (slice ()))
        | c ->
            incr i;
            match c with
            | '+' -> Op Add | '-' -> Op Sub | '*' -> Op Mul | '/' -> Op Div
            | '^' -> Op Pow | '(' -> Open | ')' -> Close | '!' -> Bang
            | '\128' -> Name "pi"
            | _ -> fail (Span (first, !i)) "Unsupported character"
    in
    { first; last = !i; token }

let parse source =
  try
    let next = lexer (normalize source) in
    let current = ref (next ()) in
    let take () = let t = !current in current := next (); t in
    let unexpected message =
      let { first; last; _ } = !current in
      fail (if first = last then Caret first else Span (first, last)) message
    in
    let rec expression depth min_prec =
      if depth > depth_limit then unexpected "Nesting exceeds 64 levels";
      let nested = expression (depth + 1) in
      let group () =
        if !current.token <> Open then unexpected "Expected an opening parenthesis";
        ignore (take ());
        let arg = nested 0 in
        if !current.token <> Close then unexpected "Expected a closing parenthesis";
        let close = take () in
        arg, close.last
      in
      let start = !current.first in
      let node stop term = { start; stop; term } in
      let initial =
        match !current.token with
        | Literal value -> node (take ()).last (Number value)
        | Name name ->
            let t = take () in
            (match name with
             | "pi" -> node t.last Pi
             | "e" -> node t.last E
             | "ans" -> node t.last Ans
             | _ ->
                 match List.assoc_opt name functions with
                 | None -> fail (Span (start, t.last)) "Unknown name"
                 | Some fn -> let arg, stop = group () in node stop (Call (fn, arg)))
        | Open -> let arg, stop = group () in node stop arg.term
        | Op (Add | Sub as op) ->
            ignore (take ());
            let arg = nested 3 in
            node arg.stop (if op = Sub then Neg arg else Pos arg)
        | Op (Mul | Div | Pow) | Close | Bang | End -> unexpected "Expected a value"
      in
      let rec extend lhs =
        match !current.token with
        | Bang -> extend (node (take ()).last (Call (Fact, lhs)))
        | Op op ->
            let prec = match op with Add | Sub -> 1 | Mul | Div -> 2 | Pow -> 3 in
            if prec < min_prec then lhs
            else begin
              ignore (take ());
              let rhs = nested (if op = Pow then prec else prec + 1) in
              extend (node rhs.stop (Binary (op, lhs, rhs)))
            end
        | Literal _ | Name _ | Open | Close | End -> lhs
      in
      extend initial
    in
    let root = expression 0 0 in
    if !current.token <> End then unexpected "Unexpected trailing input";
    (* Also bound flat chains, which become deep left-branching trees. *)
    let rec check depth node =
      if depth > depth_limit then fail (Caret node.start) "Tree exceeds 64 levels";
      List.iter (check (depth + 1)) (children node)
    in
    check 0 root;
    Ok root
  with Invalid problem -> Error problem

let evaluate ~mode ~ans root =
  let output x = match mode with Rad -> x | Deg -> x *. (180. /. Float.pi) in
  let rec eval node =
    let error = fail (Span (node.start, node.stop)) in
    let divide a b = if b = 0. then error "Division by zero" else a /. b in
    (* Reducing radians modulo pi first loses the low bits at 11*pi/2.
       Recognize quarter-turns before reduction, within binary64 roundoff. *)
    let angle x =
      let a, quarter, tolerance =
        match mode with
        | Deg -> mod_float x 360., 90., 0.
        | Rad ->
            if abs_float x > 1e9 then error "Angle exceeds 1e9 radians";
            x, Float.pi /. 2., 2. *. Float.epsilon *. abs_float x
      in
      let n = Float.round (a /. quarter) in
      if abs_float (a -. n *. quarter) <= tolerance then
        Some ((int_of_float n mod 4 + 4) mod 4)
      else None
    in
    let radians x =
      match mode with Rad -> x | Deg -> mod_float x 360. *. (Float.pi /. 180.)
    in
    let call fn x =
      match fn with
      | Sin ->
          (match angle x with
           | Some q -> [|0.; 1.; 0.; -1.|].(q)
           | None -> sin (radians x))
      | Cos ->
          (match angle x with
           | Some q -> [|1.; 0.; -1.; 0.|].(q)
           | None -> cos (radians x))
      | Tan ->
          (match angle x with
           | Some (1 | 3) -> error "Tangent is undefined"
           | Some _ -> 0.
           | None -> tan (radians x))
      | Asin -> output (asin x) | Acos -> output (acos x) | Atan -> output (atan x)
      | Sqrt -> sqrt x | Square -> x *. x | Inv -> divide 1. x
      | Fact ->
          if x < 0. || not (Float.is_integer x) then error "Use a nonnegative integer";
          if x > 170. then error "Factorial limit is 170";
          let rec product n acc =
            if n < 2 then acc else product (n - 1) (acc *. float_of_int n)
          in
          product (int_of_float x) 1.
      | Log10 | Ln ->
          if x <= 0. then error "Log requires a positive value";
          if fn = Ln then log x else log10 x
      | Exp -> exp x
    in
    let value =
      match node.term with
      | Number text -> float_of_string text
      | Pi -> Float.pi | E -> Float.exp 1.
      | Ans -> (match ans with Some x -> x | None -> error "No previous answer")
      | Neg x -> -. eval x | Pos x -> eval x
      | Call (fn, x) -> call fn (eval x)
      | Binary (op, left, right) ->
          let a = eval left in
          let b = eval right in
          match op with
          | Add -> a +. b | Sub -> a -. b | Mul -> a *. b | Div -> divide a b
          | Pow ->
              if a = 0. && b <= 0. then error "Undefined power";
              if a < 0. && not (Float.is_integer b) then error "No real power";
              a ** b
    in
    if Float.is_nan value then error "Outside the real domain";
    if not (Float.is_finite value) then error "Numeric overflow";
    if value = 0. then 0. else value
  in
  try Ok (eval root) with Invalid problem -> Error problem

let display x = Printf.sprintf "%.12g" (if x = 0. then 0. else x)
