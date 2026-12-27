%% A fixed-size instrument face with native wx buttons. The readout and
%% engraved rules are drawn at their final size in an offscreen wx DC.
-module(beam32).
-include_lib("wx/include/wx.hrl").
-export([main/0]).

-define(WIDTH, 550).
-define(HEIGHT, 716).
-define(CASE, {222,220,210}).
-define(INK, {31,46,52}).
-define(GLASS, {19,44,42}).
-define(PHOSPHOR, {194,248,208}).
-define(AMBER, {255,195,82}).

main() ->
    wx:new(),
    try
        {Frame, Screen, Buttons} = wx:batch(fun create/0),
        station:connect(Frame),
        wxFrame:show(Frame),
        render(Frame, Screen, Buttons, equals, register:read(register:new())),
        station:loop(fun(Command, Data) ->
            render(Frame, Screen, Buttons, Command, Data)
        end),
        wxFrame:destroy(Frame)
    after
        wx:destroy()
    end,
    halt().

create() ->
    Style = ?wxDEFAULT_FRAME_STYLE band bnot (?wxRESIZE_BORDER bor ?wxMAXIMIZE_BOX),
    Frame = wxFrame:new(wx:null(), ?wxID_ANY, "BEAM 32", [{style,Style}]),
    wxFrame:setClientSize(Frame, {?WIDTH,?HEIGHT}),
    Panel = wxPanel:new(Frame),
    wxPanel:setBackgroundColour(Panel, ?CASE),
    Screen = plate(Panel, 0, 227, fun(D) -> display(D,register:read(register:new())) end),
    plate(Panel, 227, 26, fun(D) ->
        rule(D, 20, 186, "ANGLE"), rule(D, 192, 530, "MEMORY")
    end),
    plate(Panel, 293, 31, fun(D) -> rule(D, 20, 530, "FUNCTIONS") end),
    plate(Panel, 456, 31, fun(D) -> rule(D, 20, 530, "ENTRY") end),
    Heights = [253,324,370,416,487,541,595,649],
    Rows = lists:zip(Heights, station:buttons()),
    Buttons = [row(Panel, Y, Keys) || {Y,Keys} <- Rows],
    wxFrame:centre(Frame),
    {Frame, Screen, maps:from_list(lists:append(Buttons))}.

row(Panel, Y, Keys) ->
    {Step, H} = case length(Keys) of 6 -> {86,40}; _ -> {103,48} end,
    {Items,_} = lists:mapfoldl(fun({Id,{C,Text}}, X) ->
        Span = case C of 0 -> 2; equals -> 2; _ -> 1 end,
        Width = Span * Step - 6,
        B = wxButton:new(Panel, Id, [{label,Text}, {pos,{X,Y}}, {size,{Width,H}},
                                      {style,?wxBU_EXACTFIT}]),
        {Size, Background} = key_style(C),
        Font = font(Size, ?wxFONTFAMILY_SWISS),
        wxButton:setFont(B, Font),
        wxFont:destroy(Font),
        wxButton:setBackgroundColour(B, Background),
        wxButton:setForegroundColour(B, ?INK),
        wxButton:setToolTip(B, hint(C, Text)),
        {{C,B}, X + Span * Step}
    end, 20, Keys),
    Items.

key_style(equals) -> {18,{255,181,66}};
key_style(C) when is_integer(C); C =:= point -> {16,{255,253,244}};
key_style(C) when C =:= ce; C =:= ac -> {13,{255,195,164}};
key_style({op,power}) -> {13,{206,218,215}};
key_style({op,_}) -> {17,{165,203,201}};
key_style(C) when C =:= deg; C =:= rad -> {11,{189,214,205}};
key_style(C) when C =:= ms; C =:= mr; C =:= mc; C =:= mplus -> {11,{211,206,190}};
key_style(_) -> {12,{206,218,215}}.

hint(ms, _) -> "Store in memory (S)";
hint(mr, _) -> "Recall memory (M)";
hint(mc, _) -> "Clear memory";
hint(mplus, _) -> "Add to memory";
hint(deg, _) -> "Degrees (D)";
hint(rad, _) -> "Radians (R)";
hint(back, _) -> "Remove a digit (Backspace)";
hint(ce, _) -> "Clear entry (Delete)";
hint(ac, _) -> "Clear calculation (Escape)";
hint(sign, _) -> "Change sign (N)";
hint({fn,log}, _) -> "Base-10 logarithm";
hint({fn,ln}, _) -> "Natural logarithm";
hint({fn,fact}, _) -> "Factorial (!)";
hint({op,power}, _) -> "Raise to a power (^)";
hint({fn,asin}, _) -> "Inverse sine";
hint({fn,acos}, _) -> "Inverse cosine";
hint({fn,atan}, _) -> "Inverse tangent";
hint(_, Text) -> Text.

render(Frame, Screen, Buttons, Command, View) ->
    wx:batch(fun() ->
        wxButton:setFocus(maps:get(Command, Buttons)),
        Bitmap = paint(227, fun(D) -> display(D, View) end),
        wxStaticBitmap:setBitmap(Screen, Bitmap),
        wxBitmap:destroy(Bitmap),
        #{display := Value, error := Error, angle := Mode} = View,
        State = case Error of none -> Value; _ -> Error end,
        wxFrame:setTitle(Frame, "BEAM 32  |  " ++ State ++ "  ·  " ++ unit(Mode))
    end).

unit(deg) -> "DEG";
unit(rad) -> "RAD".

plate(Panel, Y, H, Draw) ->
    Bitmap = paint(H, Draw),
    Plate = wxStaticBitmap:new(Panel, ?wxID_ANY, Bitmap, [{pos,{0,Y}}]),
    wxBitmap:destroy(Bitmap),
    Plate.

paint(H, Draw) ->
    Bitmap = wxBitmap:new(?WIDTH, H),
    D = wxMemoryDC:new(Bitmap),
    rect(D, {0,0,?WIDTH,H}, ?CASE),
    Draw(D),
    wxMemoryDC:destroy(D),
    Bitmap.

rule(D, X, End, Name) ->
    Width = text(D, X, 15, 9, ?INK, Name, left, End-X),
    Start = X + Width + 10,
    rect(D, {Start,15,End-Start,1}, {136,145,142}).

display(D, #{display := Value, memory := Memory, waiting := Waiting,
             last := Last, error := Error, angle := Mode}) ->
    rect(D, {0,0,550,48}, ?INK),
    [rect(D, {21+I*9,14+I*3,6,21-I*3}, ?AMBER) || I <- [0,1,2]],
    text(D, 57, 24, 15, {249,246,231}, "BEAM 32", left, 165),
    text(D, 530, 24, 10, {204,221,220}, "SCIENTIFIC REGISTER", right, 290),
    rect(D, {18,60,514,166}, {250,246,230}),
    rect(D, {18,59,514,165}, {87,94,87}),
    rect(D, {21,62,508,159}, ?INK),
    rect(D, {25,66,500,151}, ?GLASS),
    Soft = {143,190,171},
    text(D, 39, 85, 9, Soft, "ACCUMULATOR", left, 132),
    case Memory of
        empty -> lamp(D, 291, false, "MEM");
        _ ->
            text(D, 280, 85, 9, ?AMBER, register:format(Memory), right, 118),
            lamp(D, 291, true, "MEM")
    end,
    lamp(D, 385, Mode =:= deg, "DEG"),
    lamp(D, 454, Mode =:= rad, "RAD"),
    text(D, 509, 126, 31, ?PHOSPHOR, Value, right, 469),
    rect(D, {39,155,471,1}, {62,102,93}),
    text(D, 39, 173, 9, Soft, "WAITING", left, 75),
    text(D, 509, 173, 11, ?AMBER, fallback(Waiting), right, 380),
    case Error of
        none ->
            text(D, 39, 199, 9, Soft, "LAST", left, 75),
            text(D, 509, 199, 10, ?PHOSPHOR, fallback(Last), right, 390);
        _ ->
            Red = {255,163,130},
            text(D, 39, 199, 9, Red, "ERROR", left, 75),
            text(D, 509, 199, 10, Red, Error ++ "  ·  CE to retry", right, 390)
    end.

fallback("") -> "—";
fallback(Text) -> Text.

lamp(D, X, On, Label) ->
    {Light,Ink} = case On of
        true -> {?AMBER, ?PHOSPHOR};
        false -> {{65,99,89}, {136,167,154}}
    end,
    rect(D, {X,81,8,8}, Light),
    text(D, X+14, 85, 9, Ink, Label, left, 44).

rect(D, Box, Color) ->
    Pen = wxPen:new(Color),
    Brush = wxBrush:new(Color),
    wxDC:setPen(D, Pen),
    wxDC:setBrush(D, Brush),
    wxDC:drawRectangle(D, Box),
    wxBrush:destroy(Brush),
    wxPen:destroy(Pen).

font(Size, Family) ->
    wxFont:new(Size, Family, ?wxFONTSTYLE_NORMAL, ?wxFONTWEIGHT_BOLD).

text(D, X, Y, Size, Color, Label, Align, Limit) ->
    Font = font(Size, ?wxFONTFAMILY_TELETYPE),
    wxDC:setFont(D, Font),
    wxFont:destroy(Font),
    {W,H} = wxDC:getTextExtent(D, Label),
    case W > Limit andalso Size > 6 of
        true -> text(D, X, Y, Size-1, Color, Label, Align, Limit);
        false ->
            Left = case Align of left -> X; right -> X-W end,
            wxDC:setTextForeground(D, Color),
            wxDC:drawText(D, Label, {Left, Y-H div 2}),
            W
    end.
