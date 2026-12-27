:- module(gui, [main/0]).
:- use_module(library(pce)).
:- use_module(library(pce_main)).
:- use_module(engine).

main :- pce_main_loop(open_explorer).
open_explorer(_) :-
    new(D, term_explorer),
    send(D, open_centered),
    send(D, keyboard_focus, D?entry).

:- pce_begin_class(formula_item, text_item).

% XPCE delivers event objects from the keyboard and IDs from the keypad.
typed(I, Key:'event|event_id') :->
    get(I, device, D),
    ( object(Key) -> get(Key, id, Id) ; Id = Key ),
    ( memberchk(Id, ['RET',13,10,61]) -> send(D, calculate)
    ; memberchk(Id, ['ESC',27]) -> send(D, clear_entry)
    ; Id == 17 -> send(D, destroy)
    ; ( integer(Id), Id >= 32, Id \== 127 -> char_code(Char, Id) ; Char = edit ),
      send(D, prepare, Char),
      send_super(I, typed, Key)
    ).

event(I, Ev:event) :->
    ( send(Ev, is_a, ms_left_down) -> send(I?device, prepare, edit) ; true ),
    send_super(I, event, Ev).

:- pce_end_class.

:- pce_begin_class(term_explorer, dialog).
variable(memory, prolog, both).
variable(entry, formula_item, both).
variable(answer, label, both).
variable(status_line, label, both).
variable(history, list_browser, both).

initialise(D) :->
    send_super(D, initialise, 'Term explorer  |  SWI-Prolog'),
    initial(State), send(D, memory, State),
    send(D?frame, can_resize, @off),
    send(D, size, size(692,660)),
    send(D, background, colour('#edf1f6')),
    send(D, display, new(Panel, box(692,156)), point(0,0)),
    send(Panel, pen, 0), send(Panel, fill, colour('#182844')),
    caption(D, prompt, '?-', font(mono,bold,16), '#6ee7d1', 20,21,_),
    send(D, display, new(I, formula_item(expression,'')), point(72,18)),
    send(I, show_label, @off), send(I, value_font, font(mono,normal,14)),
    send(I, value_width, 600), send(I, placeholder, 'Enter an expression'),
    send(D, entry, I),
    caption(D, ans, 'Ans', font(mono,bold,13), '#6ee7d1', 20,76,_),
    caption(D, answer, '0', font(mono,bold,23), '#ffffff', 72,65,A),
    send(D, answer, A),
    caption(D, feedback, 'Enter to evaluate    ·    Esc to clear',
            font(sans,normal,11), '#c1d1eb', 72,118,S),
    send(D, status_line, S),
    keypad(D),
    caption(D, title, 'Term history', font(sans,bold,13), '#182844', 20,463,_),
    caption(D, hint, 'Select a row to edit its expression',
            font(sans,normal,10), '#405672', 364,467,_),
    send(D, display, new(H,list_browser(@default,55,6)), point(20,500)),
    send(H, font, font(mono,normal,11)), send(H, size, size(652,140)),
    send(H, select_message, message(D, recall, @arg1?object)),
    send(D, history, H).

prepare(D, Key:name) :->
    get(D, memory, State), begin_edit(State, Key, Edited, Action),
    send(D, memory, Edited),
    ( Action = replace(Text) -> send(D, set_entry, Text) ; true ),
    send(D, note, 'Enter to evaluate    ·    Esc to clear').

set_entry(D, Text:name) :->
    get(D, entry, I), send(I, displayed_value, Text),
    atom_length(Text, End), send(I, caret, End).

clear_entry(D) :->
    send(D, prepare, edit), send(D, set_entry, '').

press(D, Key:name) :->
    get(D, entry, I),
    ( Key == mode ->
        get(D, memory, State), toggle(State, New), send(D, memory, New),
        New = state(M,_,_), upcase_atom(M, Label),
        get(D, member, mode, B), send(B, label, Label),
        send(B, size, size(74,48))
    ; Key == clear -> send(D, clear_entry)
    ; Key == delete -> send(I, typed, 8)
    ; Key == evaluate -> send(D, calculate)
    ; atom_codes(Key, Codes), forall(member(C,Codes),send(I, typed, C))
    ),
    send(D, keyboard_focus, I).

calculate(D) :->
    get(D?entry?displayed_value, value, Source),
    get(D, memory, State), commit(State, Source, Next, Reply),
    send(D, memory, Next),
    ( Reply = error(Why) ->
        send(D?status_line, colour, colour('#ffb7a8')),
        send(D?status_line, selection, Why)
    ; Reply = ok(Tree, Value),
      display_number(Value, Text), send(D?answer, selection, Text),
      State = state(Mode,_,_), upcase_atom(Mode, Unit),
      format(atom(Row), '~w   ~w = ~w', [Unit, Tree, Text]),
      get(D, history, H),
      send(H?dict, append, new(Item,dict_item(@default,Row,Source))),
      send(H, normalise, Item),
      send(D, note, 'Saved    ·    Type an operator to continue with Ans')
    ).

note(D, Text:name) :->
    send(D?status_line, colour, colour('#c1d1eb')),
    send(D?status_line, selection, Text).

recall(D, Text:name) :->
    send(D, prepare, edit), send(D, set_entry, Text),
    send(D, note, 'Recalled    ·    Enter to evaluate in the current mode'),
    send(D, keyboard_focus, D?entry).

:- pce_end_class.

caption(D, Name, Text, Font, Ink, X,Y,L) :-
    send(D, display, new(L,label(Name,Text,Font)), point(X,Y)),
    send(L, length, 0), send(L, colour, colour(Ink)).

keypad(D) :-
    Rows = [
        [sin-'sin(', cos-'cos(', tan-'tan(', 'DEG'-mode, 'C'-clear, 'Del'-delete, 'xʸ'-'^', '÷'-'÷'],
        [asin-'asin(', acos-'acos(', atan-'atan(', 'π'-'π', '7','8','9','×'],
        [ln-'ln(', log10-'log10(', exp-'exp(', e, '4','5','6','−'],
        ['x²'-'sqr(', '√x'-'sqrt(', '1/x'-'inv(', 'x!'-'!', '1','2','3','+'],
        ['(', ')', 'E', 'Ans', '0', '.', '='-evaluate]
    ],
    forall((nth0(R,Rows,Row),nth0(C,Row,Spec)), key(D,R,C,Spec)).

key(D,R,C,Spec) :-
    ( Spec = Label-Key -> true ; Label = Spec, Key = Spec ),
    X is 20+82*C+4*(C//4), Y is 174+56*R,
    send(D, display, new(B,button(Key,message(D,press,Key))), point(X,Y)),
    send(B, label, Label),
    ( Key == evaluate -> W=156, F=font(sans,bold,17), send(B, default_button, @on)
    ; W=74, ( C<4 -> F=font(sans,bold,11) ; F=font(sans,bold,14) )
    ),
    send(B, font, F),
    ( Key == clear -> send(B, danger, @on)
    ; Key == mode -> send(B, colour, colour('#036455'))
    ; C < 4 -> send(B, colour, colour('#324e80'))
    ; true
    ), send(B, size, size(W,48)).
