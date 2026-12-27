open Arbor.Expression

let parse_ok s =
  match parse s with
  | Ok tree -> tree
  | Error e -> failwith (s ^ " failed to parse. " ^ e.message)

let approx s expected = function
  | Ok x when abs_float (x -. expected) <= 1e-12 *. max 1. (abs_float expected) -> ()
  | Ok x -> failwith (Printf.sprintf "%s gave %.17g instead of %.17g" s x expected)
  | Error e -> failwith (s ^ " failed. " ^ e.message)

let solve ?(mode=Deg) s expected =
  approx s expected (evaluate ~mode ~ans:None (parse_ok s))

let () =
  List.iter (fun (s, result) -> solve s result)
    [ "2+3*4", 14.; "(2+3)*4", 20.; "2^3^2", 512.; "-2^2", -4.;
      "1e-3*1000", 1.; "+.5E+1", 5.; "2^−2", 0.25; "−1×2÷.5", -4.;
      "sin(30)", 0.5; "asin(0.5)", 30.; "acos(0)", 90.; "atan(1)", 45.;
      "tan(-45)", -1.; "log10(1000)", 3.; "ln(e)", 1.; "0!", 1.; "5!", 120.;
      "sqrt(square(-4))", 4.; "inv(2)", 0.5; "exp(ln(3))", 3. ];
  solve ~mode:Rad "cos(π)" (-1.);
  solve ~mode:Rad "asin(1)" (Float.pi /. 2.);
  assert (evaluate ~mode:Rad ~ans:None (parse_ok "cos(-11*pi/2)") = Ok 0.);
  assert (evaluate ~mode:Deg ~ans:None (parse_ok "sin(-180)") = Ok 0.);
  solve ~mode:Rad "tan(pi/2 - 1e-5)" (tan (Float.pi /. 2. -. 1e-5));
  List.iter (fun s ->
      match parse s with
      | Error _ -> ()
      | Ok _ -> failwith ("Unexpected parse of " ^ s))
    [ "2 + 3 abc"; "(1+2"; "1+2)"; "1..2"; "."; "1e+"; "2+"; "*3";
      "1 2"; "sin()"; "bogus(4)"; "2(4)"; "1;exit"; "4😶";
      String.make 513 '1'; String.make 65 '-' ^ "1"; "1" ^ String.make 65 '!' ];
  List.iter (fun (mode, s) ->
      match evaluate ~mode ~ans:None (parse_ok s) with
      | Error _ -> ()
      | Ok _ -> failwith ("Unexpected result for " ^ s))
    [ Deg, "1/0"; Deg, "inv(0)"; Deg, "ln(0)"; Deg, "sqrt(-4)";
      Deg, "asin(2)"; Deg, "(-1)!"; Deg, "0.5!"; Deg, "171!";
      Deg, "exp(900)"; Deg, "1e999/2"; Deg, "(-2)^.5"; Deg, "0^-1";
      Deg, "tan(-270)"; Rad, "tan(3*pi/2)"; Rad, "tan(-11*pi/2)";
      Rad, "cos(1e10)"; Deg, "Ans" ];
  assert (display (-0.) = "0");
  (match (parse_ok "2^3^2").term with
   | Binary (Pow, {term=Number "2"; _}, {term=Binary (Pow, _, _); start=2; stop=5}) -> ()
   | _ -> failwith "Wrong exponent tree");
  print_endline "Expression checks passed"

open Arbor.Session

let submit t source = commit (edit t source)
let expect t expected =
  match t.phase with
  | Committed x -> approx t.source expected (Ok x)
  | Editing | Rejected _ -> failwith ("Expected success for " ^ t.source)

let () =
  let t = edit initial "2*(3+4)" in
  let addition =
    match outline t with
    | Some {term=Binary (Mul, _, ({term=Binary (Add, _, _); _} as sub)); _} -> sub
    | _ -> failwith "Missing addition subtree"
  in
  let range = Span (addition.start, addition.stop) in
  let replaced, caret = press t range (Insert "5") in
  assert (replaced.source = "2*5" && caret = 3);
  expect (commit replaced) 10.;
  let wrapped, _ = press t range (Wrap "square") in
  assert (wrapped.source = "2*square((3+4))");
  expect (commit wrapped) 98.;
  assert (outline (edit t "2*(") = None);
  let u = edit t "π÷(1+2)" in
  let u, pos = press u (Span (2, 7)) (Insert "2") in
  assert (u.source = "π÷2" && pos = 3);
  let u, _ = press u (Caret 2) Backspace in
  assert (u.source = "π2");
  let t = submit initial "1/3" in
  let next, _ = press t (Caret 3) (Insert "×") in
  assert (next.source = "Ans×");
  let next, _ = press next (Caret 4) (Insert "3") in
  let result = commit next in
  assert (result.ans = Some 1. && commit result = result);
  let fresh, _ = press result (Caret 5) (Insert "9") in
  assert (fresh.source = "9");
  let edited, _ = press result (Span (4, 5)) (Insert "6") in
  assert (edited.source = "Ans×6");
  List.iter (fun bad ->
      let failed = submit result bad in
      assert (match failed.phase with Rejected _ -> true | _ -> false);
      assert (failed.ans = result.ans);
      expect (submit failed "Ans+4") 5.)
    ["sqrt(-2)"; "1/0"; "1e300^2"; "1+"];
  let rad = switch (submit initial "sin(30)") Rad in
  assert (rad.phase = Editing && rad.ans = Some (sin (Float.pi /. 6.)));
  expect (submit rad "cos(pi)") (-1.);
  print_endline "Session checks passed"
