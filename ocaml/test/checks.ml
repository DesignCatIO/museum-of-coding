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
      Deg, "tan(-270)"; Rad, "tan(3*pi/2)"; Deg, "Ans" ];
  assert (display (-0.) = "0");
  (match (parse_ok "2^3^2").term with
   | Binary (Pow, {term=Number "2"; _}, {term=Binary (Pow, _, _); start=2; stop=5}) -> ()
   | _ -> failwith "Wrong exponent tree");
  print_endline "Expression checks passed"
