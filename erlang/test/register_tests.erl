-module(register_tests).
-include_lib("eunit/include/eunit.hrl").

run(Keys) -> register:read(lists:foldl(fun register:step/2, register:new(), Keys)).
value(Keys) ->
    #{value := V, error := none} = run(Keys),
    V.
near(Expect, Keys) -> ?assert(abs(Expect - value(Keys)) < 1.0e-12).

arithmetic_test() ->
    ?assertEqual(20.0, value([2, {op,plus}, 3, {op,times}, 4, equals])),
    ?assertEqual(8.0, value([2, {op,power}, 3, equals])),
    ?assertEqual(12.0, value([3, {op,minus}, {op,times}, 4, equals, equals])),
    ?assertEqual(6.0, value([2, {op,plus}, 1, equals, {op,times}, 2, equals])),
    ?assertEqual(5.0, value([2, {op,plus}, 1, equals, 5])),
    ?assertEqual(7.0, value([9, {op,minus}, 4, {fn,sqrt}, equals])).

entry_test() ->
    near(-0.5, [0, point, 5, sign]),
    near(-0.5, [0, sign, point, 5]),
    near(1.25, [1, point, 2, point, 5]),
    near(1.25, [1, point, 3, back, 2, 5]),
    near(3.0, [1, {op,plus}, 8, ce, 2, equals]),
    near(2.0, [1, {op,plus}, 8, ac, 2, equals]),
    ?assertMatch(#{error := "15 digits maximum"}, run(lists:duplicate(16, 1))).

functions_test() ->
    near(0.5, [3,0,{fn,sin}]),
    near(-1.0, [rad,pi,{fn,cos}]),
    near(30.0, [point,5,{fn,asin}]),
    near(60.0, [point,5,{fn,acos}]),
    near(45.0, [1,{fn,atan}]),
    near(math:pi()/6, [rad,point,5,{fn,asin}]),
    near(1.0, [4,5,{fn,tan}]),
    near(3.0, [1,0,0,0,{fn,log}]),
    near(1.0, [e,{fn,ln}]),
    near(math:exp(2), [2,{fn,exp}]),
    near(1.0, [0,{fn,fact}]),
    near(120.0, [5,{fn,fact}]),
    near(0.25, [2,{fn,square},{fn,recip}]).

failure_test() ->
    Cases = [[2,sign,{fn,sqrt}], [2,sign,{fn,fact}], [2,point,5,{fn,fact}],
             [0,{fn,recip}], [0,{fn,ln}], [1,sign,{fn,log}], [2,{fn,asin}],
             [1,sign,{op,power},point,5,equals], [0,{op,power},0,equals],
             [9,0,{fn,tan}], [2,7,0,sign,{fn,tan}],
             [rad,pi,{op,over},2,equals,{fn,tan}],
             [1,7,1,{fn,fact}], [1,7,0,{fn,fact},{fn,square}],
             [1,0,0,0,{fn,exp}], [1,0,0,0,sign,{fn,exp}],
             [1,0,{op,power},9,9,9,equals]],
    lists:foreach(fun(Keys) ->
        Before = run(lists:droplast(Keys)),
        After = run(Keys),
        ?assertNotEqual(none, maps:get(error, After)),
        ?assertEqual(Before, After#{error => none}, Keys),
        near(2.0, Keys ++ [ce,2])
    end, Cases).

memory_test() ->
    Failed = [7,{op,times},8,equals,ms,{op,over},0,equals],
    ?assertMatch(#{error := "Division by zero", memory := 56.0,
                   waiting := "56 ÷", last := "7 × 8 = 56"}, run(Failed)),
    near(56.0, Failed ++ [ce,mr]),
    near(1.0, Failed ++ [ce,mr,equals]),
    near(112.0, Failed ++ [ce,mr,mplus,ac,mr]),
    ?assertMatch(#{memory := empty, waiting := "56 ÷"}, run(Failed ++ [mc])),
    ?assertMatch(#{memory := 56.0, waiting := "", angle := rad}, run(Failed ++ [rad,ac])).

precision_test() ->
    ?assertEqual("0", register:format(-0.0)),
    ?assertEqual("1.23456789012e15", register:format(1.234567890123456e15)),
    ?assertEqual("-1e-9", register:format(-1.0e-9)),
    ?assertEqual("100000000000", register:format(1.0e11)),
    ?assertEqual("0.333333333333", maps:get(display, run([3,{fn,recip}]))),
    ?assertEqual(1.0, value([3,{fn,recip},{op,times},3,equals])).
