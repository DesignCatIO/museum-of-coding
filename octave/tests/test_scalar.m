function test_scalar ()
  cases = {
    "2+3*4", 14; "(2+3)*4", 20; "2^3^2", 512; "-2^2", -4;
    "1e-3*1000", 1; "2^-2", .25; "(-2)^2", 4; "1/+2/2", .25;
    ".5E+2 + 3.", 53; "2 × 3 − 6 ÷ 2", 3; "10-2-1", 7;
    "sin(30)", .5; "cos(60)", .5; "asin(0.5)", 30; "acos(0)", 90;
    "tan(45)", 1; "atan(-1)", -45; "sin(asin(.25))", .25;
    "log10(1000)", 3; "ln(e)", 1; "0!", 1; "5!", 120; "2^3!", 64;
    "factorial(4)", 24; "inv(square(sqrt(2)))", .5; "exp(0)", 1;
    "Ans + pi", 7 + pi; "sqrt(Ans + 2)", 3
  };
  for row = cases'
    assert (scalar (row{1}, "DEG", 7), row{2}, 1e-12);
  endfor
  assert (scalar ("cos(π)", "RAD", 0), -1, 1e-12);
  assert (scalar ("sin(pi)", "RAD", 0), 0);
  assert (scalar ("sin(1e-100)", "RAD", 0), 1e-100, 1e-114);
  assert (scalar ("sin(1e-12)", "DEG", 0), 1e-12 * pi / 180, 1e-28);
  assert (scalar ("asin(.5)", "RAD", 0), pi / 6, 1e-12);
  assert (scalar ("atan(1)", "RAD", 0), pi / 4, 1e-12);
  [v, t] = scalar ("cos(60)", "DEG", 0);
  assert ([v, t.x, t.y], [.5, 60, .5], 1e-12);
  [v, t] = scalar ("cos(pi/3)", "RAD", 0);
  assert ([v, t.x, t.y], [.5, pi/3, .5], 1e-12);
  bad = {"1xyz", "1.2.3", "1+", "1e-", "(2", "2)", "2 2", ...
         "()", "2^", "1+*3", "system(1)", "2;3", "1/0", "inv(0)", ...
         "sqrt(-1)", "ln(0)", "log10(-1)", "asin(2)", "acos(-2)", ...
         "(-1)!", "2.5!", "171!", "1e999", "exp(1000)", "1e300*1e30", ...
         "(-1)^.5", "0^-1", "tan(-270)", "tan(90)", "sin(1e99)", ...
         repmat("1", 1, 385), [repmat("-", 1, 41), "1"]};
  for item = bad
    fail (@() scalar (item{1}, "DEG", 0));
  endfor
  fail (@() scalar ("tan(pi/2)", "RAD", 0));
  disp ("Scalar tests passed");
endfunction

function fail (calculate)
  try
    calculate ();
  catch
    return;
  end_try_catch
  error ("Expected rejection from %s", func2str (calculate));
endfunction
