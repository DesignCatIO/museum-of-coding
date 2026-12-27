%% Immediate execution. Only entry holds user text. All computed values,
%% including the left register and memory, stay at double precision.
-module(register).
-export([new/0, step/2, read/1, format/1]).

-record(reg, {value = 0.0, entry = none, pending = none, waiting = false,
              mode = deg, memory = empty, last = "", error = none}).

new() -> #reg{}.

read(#reg{value = X, entry = E, pending = P, mode = Mode, memory = M,
          last = Last, error = Error}) ->
    Display = case E of none -> format(X); _ -> E end,
    Waiting = case P of
        none -> "";
        {Op, A} -> format(A) ++ " " ++ symbol(Op)
    end,
    #{display => Display, value => X, waiting => Waiting, angle => Mode,
      memory => M, last => Last, error => Error}.

%% An error rolls back the whole key, even during a chained operation.
step(Command, S) ->
    try apply_key(Command, S#reg{error = none})
    catch
        throw:{invalid, Why} -> S#reg{error = Why};
        error:badarith -> S#reg{error = "Overflow"}
    end.

invalid(Why) -> throw({invalid, Why}).

apply_key(ac, #reg{memory = M, mode = Mode}) -> #reg{memory = M, mode = Mode};
apply_key(ce, S) -> edit("0", S);
apply_key(back, #reg{entry = none} = S) -> S;
apply_key(back, #reg{entry = E} = S) ->
    case lists:droplast(E) of
        "" -> edit("0", S);
        "-" -> edit("0", S);
        Rest -> edit(Rest, S)
    end;
apply_key(sign, #reg{entry = none, value = X} = S) -> result(-X, "± " ++ format(X), S);
apply_key(sign, #reg{entry = [$- | E]} = S) -> edit(E, S);
apply_key(sign, #reg{entry = E} = S) -> edit("-" ++ E, S);
apply_key(K, #reg{entry = E} = S) when K =:= point; is_integer(K) ->
    Base = case E of none -> "0"; _ -> E end,
    edit(append(Base, K), S);
apply_key(Mode, S) when Mode =:= deg; Mode =:= rad -> S#reg{mode = Mode};
apply_key(mc, S) -> S#reg{memory = empty};
apply_key(mr, #reg{memory = empty}) -> invalid("Memory is empty");
apply_key(mr, #reg{memory = M} = S) -> result(M, "MR  " ++ format(M), S);
apply_key(ms, #reg{value = X} = S) -> S#reg{memory = X};
apply_key(mplus, #reg{memory = empty} = S) -> apply_key(ms, S);
apply_key(mplus, #reg{memory = M, value = X} = S) -> S#reg{memory = M + X};
apply_key(pi, S) -> result(math:pi(), "π", S);
apply_key(e, S) -> result(math:exp(1), "e", S);
apply_key(equals, S) -> (finish(S))#reg{entry = none};
apply_key({op, Op}, S) ->
    %% If still waiting, finish is a no-op: the new operator replaces the old.
    R = finish(S),
    R#reg{entry = none, pending = {Op, R#reg.value}, waiting = true};
apply_key({fn, Fn}, #reg{value = X, mode = Mode} = S) ->
    Y = unary(Fn, X, Mode),
    Unit = case lists:member(Fn, [sin, cos, tan, asin, acos, atan]) of
        true when Mode =:= deg -> " DEG";
        true -> " RAD";
        false -> ""
    end,
    result(Y, symbol(Fn) ++ "(" ++ format(X) ++ ")" ++ Unit ++ " = " ++ format(Y), S).

append(E, point) ->
    case lists:member($., E) of true -> E; false -> E ++ "." end;
append("0", D) -> [$0 + D];
append("-0", D) -> [$-, $0 + D];
append(E, D) -> E ++ [$0 + D].

edit(E, S) ->
    length([C || C <- E, C >= $0, C =< $9]) > 15 andalso invalid("15 digits maximum"),
    X = case lists:member($., E) of
        true -> list_to_float(E ++ "0");
        false -> float(list_to_integer(E))
    end,
    S#reg{value = X, entry = E, waiting = false}.

finish(#reg{pending = {Op, A}, value = B, waiting = false} = S) ->
    Y = binary(Op, A, B),
    Line = format(A) ++ " " ++ symbol(Op) ++ " " ++ format(B) ++ " = " ++ format(Y),
    result(Y, Line, S#reg{pending = none});
finish(S) -> S.

result(Y, Last, S) ->
    S#reg{value = Y, entry = none, waiting = false, last = Last}.

symbol(plus) -> "+";
symbol(minus) -> "−";
symbol(times) -> "×";
symbol(over) -> "÷";
symbol(power) -> "^";
symbol(sqrt) -> "√";
symbol(square) -> "sqr";
symbol(recip) -> "1/";
symbol(fact) -> "fact";
symbol(Fn) -> atom_to_list(Fn).

binary(plus, A, B) -> A + B;
binary(minus, A, B) -> A - B;
binary(times, A, B) -> checked(A * B, A /= 0 andalso B /= 0);
binary(over, _, B) when B == 0 -> invalid("Division by zero");
binary(over, A, B) -> checked(A / B, A /= 0);
binary(power, A, B) when A == 0, B =< 0 -> invalid("Undefined power of zero");
binary(power, A, B) when A < 0, trunc(B) /= B -> invalid("Non-real power");
binary(power, A, B) -> checked(math:pow(A, B), A /= 0).

checked(Y, true) when Y == 0 -> invalid("Underflow");
checked(Y, _) -> Y.

unary(square, X, _) -> binary(times, X, X);
unary(sqrt, X, _) when X < 0 -> invalid("Square root needs x ≥ 0");
unary(sqrt, X, _) -> math:sqrt(X);
unary(recip, X, _) -> binary(over, 1.0, X);
unary(fact, X, _) when X < 0; trunc(X) /= X -> invalid("Factorial needs a whole x ≥ 0");
unary(fact, X, _) when X > 170 -> invalid("Overflow · factorial limit is 170");
unary(fact, X, _) -> float(lists:foldl(fun erlang:'*'/2, 1, lists:seq(1, trunc(X))));
unary(F, X, _) when (F =:= ln orelse F =:= log), X =< 0 -> invalid("Logarithm needs x > 0");
unary(ln, X, _) -> math:log(X);
unary(log, X, _) -> math:log10(X);
unary(exp, X, _) -> checked(math:exp(X), true);
unary(F, X, _) when (F =:= asin orelse F =:= acos), abs(X) > 1 ->
    invalid("Inverse needs −1 ≤ x ≤ 1");
unary(asin, X, M) -> angle(math:asin(X), M);
unary(acos, X, M) -> angle(math:acos(X), M);
unary(atan, X, M) -> angle(math:atan(X), M);
unary(F, X, M) ->
    %% Reduce in the selected unit, so exact quarter turns survive conversion.
    Quarter = case M of deg -> 90.0; rad -> math:pi() / 2 end,
    abs(X) > 1.0e9 andalso invalid("Angle limit is 10⁹"),
    N = round(X / Quarter),
    case X == 0 orelse (N /= 0 andalso abs(X - N * Quarter) =< 1.0e-14) of
        true -> cardinal(F, (N rem 4 + 4) rem 4);
        false ->
            R = case M of deg -> math:fmod(X, 360.0) * math:pi() / 180; rad -> X end,
            case F of sin -> math:sin(R); cos -> math:cos(R); tan -> math:tan(R) end
    end.

angle(R, deg) -> R * 180 / math:pi();
angle(R, rad) -> R.

cardinal(sin, I) -> element(I + 1, {0.0, 1.0, 0.0, -1.0});
cardinal(cos, I) -> element(I + 1, {1.0, 0.0, -1.0, 0.0});
cardinal(tan, I) when I rem 2 =:= 1 -> invalid("Undefined tangent");
cardinal(tan, _) -> 0.0.

%% Round once to twelve significant digits, then place the decimal point.
format(X) when X == 0 -> "0";
format(X) when X < 0 -> "-" ++ format(-X);
format(X) ->
    [Mantissa, Exponent] = string:split(float_to_list(X, [{scientific, 11}]), "e"),
    N = list_to_integer(Exponent),
    [First, $. | Tail] = Mantissa,
    Digits = [First | Tail],
    if
        N < -6; N > 11 -> trim(Mantissa) ++ "e" ++ integer_to_list(N);
        N < 0 -> trim("0." ++ lists:duplicate(-N - 1, $0) ++ Digits);
        true ->
            {Whole, Fraction} = lists:split(N + 1, Digits),
            trim(Whole ++ "." ++ Fraction)
    end.

trim(Text) -> string:trim(string:trim(Text, trailing, "0"), trailing, ".").
