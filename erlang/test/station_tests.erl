-module(station_tests).
-include_lib("wx/include/wx.hrl").
-include_lib("eunit/include/eunit.hrl").

owner_test() ->
    Parent = self(),
    {Owner, Ref} = spawn_monitor(fun() ->
        station:loop(fun(C, View) -> Parent ! {render, C, View} end)
    end),
    Send = fun(Event) ->
        Owner ! Event,
        receive {render, _, View} -> View after 1000 -> error(timeout) end
    end,
    Key = fun(K) -> Send({key, station:key(#wxKey{keyCode = K})}) end,
    Buttons = [{Id,C} || {Id,{C,_}} <- lists:append(station:buttons())],
    Click = fun(Command) ->
        {Id,_} = lists:keyfind(Command, 2, Buttons),
        Send(#wx{id = Id, event = #wxCommand{type = command_button_clicked}})
    end,
    Key($7), Key($*), Click(8),
    ?assertMatch(#{value := 56.0}, Key(?WXK_RETURN)),
    ?assertMatch(#{memory := 56.0}, Click(ms)),
    Key($/), Key($0),
    ?assertMatch(#{error := "Division by zero"}, Key(?WXK_NUMPAD_ENTER)),
    Key(?WXK_DELETE),
    ?assertMatch(#{value := 56.0, error := none, waiting := "56 ÷"}, Click(mr)),
    Owner ! #wx{event = #wxClose{type = close_window}},
    receive {'DOWN', Ref, process, Owner, Reason} -> ?assertEqual(normal, Reason)
    after 1000 -> error(timeout)
    end.

keyboard_test() ->
    ?assertEqual(pass, station:key(#wxKey{keyCode = ?WXK_TAB})),
    ?assertEqual(pass, station:key(#wxKey{keyCode = $7, controlDown = true})),
    ?assertEqual({op,plus}, station:key(#wxKey{keyCode = $=, rawCode = $+})),
    ?assertEqual({op,power}, station:key(#wxKey{keyCode = $6, uniChar = $^})),
    ?assertEqual(9, station:key(#wxKey{keyCode = ?WXK_NUMPAD9})),
    ?assertEqual(close, station:key(#wxKey{keyCode = $Q, controlDown = true})).
