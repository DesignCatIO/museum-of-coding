%% The process that calls connect/1 owns the wx event loop. It receives
%% native button IDs and translated character hooks in a single mailbox.
-module(station).
-include_lib("wx/include/wx.hrl").
-export([connect/1, loop/1, buttons/0, key/1]).

buttons() ->
    {Rows, _} = lists:mapfoldl(fun(Row, Start) ->
        {lists:enumerate(Start, Row), Start + length(Row)}
    end, ?wxID_HIGHEST + 1, rows()),
    Rows.

%% Rows are also the tab order. Each legend has exactly one command and ID.
rows() ->
    [[{deg,"DEG"}, {rad,"RAD"}, {mc,"MC"}, {mr,"MR"}, {ms,"MS"}, {mplus,"M+"}],
     [{{fn,sin},"sin"}, {{fn,cos},"cos"}, {{fn,tan},"tan"},
      {{fn,asin},"asin"}, {{fn,acos},"acos"}, {{fn,atan},"atan"}],
     [{{fn,square},"x²"}, {{fn,sqrt},"√x"}, {{fn,recip},"1/x"},
      {{fn,ln},"ln"}, {{fn,log},"log"}, {{fn,exp},"eˣ"}],
     [{pi,"π"}, {e,"e"}, {{fn,fact},"n!"}, {{op,power},"xʸ"}, {sign,"±"}, {back,"⌫"}],
     [{7,"7"}, {8,"8"}, {9,"9"}, {ce,"CE"}, {ac,"AC"}],
     [{4,"4"}, {5,"5"}, {6,"6"}, {{op,times},"×"}, {{op,over},"÷"}],
     [{1,"1"}, {2,"2"}, {3,"3"}, {{op,plus},"+"}, {{op,minus},"−"}],
     [{0,"0"}, {point,"."}, {equals,"="}]].

connect(Frame) ->
    Owner = self(),
    wxFrame:connect(Frame, close_window),
    wxFrame:connect(Frame, command_button_clicked),
    %% Consume recognized keys here. Skipping Return would also activate
    %% the focused native button, duplicating or changing the calculation.
    wxFrame:connect(Frame, char_hook, [{callback, fun(#wx{event = Event}, Object) ->
        case key(Event) of
            pass -> wxEvent:skip(Object);
            close -> Owner ! close;
            Command -> Owner ! {key, Command}
        end
    end}]).

key(#wxKey{controlDown = true, keyCode = $Q}) -> close;
key(#wxKey{controlDown = true}) -> pass;
key(#wxKey{altDown = true}) -> pass;
key(#wxKey{metaDown = true}) -> pass;
key(#wxKey{keyCode = C}) when C >= ?WXK_NUMPAD0, C =< ?WXK_NUMPAD9 -> C - ?WXK_NUMPAD0;
key(#wxKey{keyCode = C}) when C =:= ?WXK_RETURN; C =:= ?WXK_NUMPAD_ENTER;
                                  C =:= ?WXK_NUMPAD_EQUAL -> equals;
key(#wxKey{keyCode = C}) when C =:= ?WXK_ADD; C =:= ?WXK_NUMPAD_ADD -> {op,plus};
key(#wxKey{keyCode = C}) when C =:= ?WXK_SUBTRACT; C =:= ?WXK_NUMPAD_SUBTRACT -> {op,minus};
key(#wxKey{keyCode = C}) when C =:= ?WXK_MULTIPLY; C =:= ?WXK_NUMPAD_MULTIPLY -> {op,times};
key(#wxKey{keyCode = C}) when C =:= ?WXK_DIVIDE; C =:= ?WXK_NUMPAD_DIVIDE -> {op,over};
key(#wxKey{keyCode = C}) when C =:= ?WXK_DECIMAL; C =:= ?WXK_NUMPAD_DECIMAL -> point;
key(#wxKey{keyCode = ?WXK_ESCAPE}) -> ac;
key(#wxKey{keyCode = ?WXK_DELETE}) -> ce;
key(#wxKey{keyCode = ?WXK_BACK}) -> back;
%% GTK character hooks can report the unshifted key in keyCode.
key(#wxKey{rawCode = C}) when C >= 32, C =< 126 -> printable(C);
key(#wxKey{uniChar = C}) when C >= 32, C =< 126 -> printable(C);
key(#wxKey{keyCode = C}) -> printable(C).

printable(C) when C >= $0, C =< $9 -> C - $0;
printable(C) when C >= $a, C =< $z -> printable(C - 32);
printable($.) -> point;
printable($+) -> {op,plus};
printable($-) -> {op,minus};
printable($*) -> {op,times};
printable($/) -> {op,over};
printable($^) -> {op,power};
printable($=) -> equals;
printable($!) -> {fn,fact};
printable($N) -> sign;
printable($P) -> pi;
printable($E) -> e;
printable($D) -> deg;
printable($R) -> rad;
printable($S) -> ms;
printable($M) -> mr;
printable(_) -> pass.

loop(Render) ->
    Commands = maps:from_list([{Id,C} || {Id,{C,_}} <- lists:append(buttons())]),
    receive_event(Commands, register:new(), Render).

receive_event(Commands, State, Render) ->
    receive
        #wx{event = #wxClose{type = close_window}} -> ok;
        close -> ok;
        #wx{id = Id, event = #wxCommand{type = command_button_clicked}}
            when is_map_key(Id, Commands) ->
            dispatch(maps:get(Id, Commands), Commands, State, Render);
        {key, Command} -> dispatch(Command, Commands, State, Render)
    end.

dispatch(Command, Commands, State, Render) ->
    Next = register:step(Command, State),
    Render(Command, register:read(Next)),
    receive_event(Commands, Next, Render).
