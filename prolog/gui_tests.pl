:- use_module(library(plunit)).
:- use_module(library(pce)).
:- use_module(gui).

:- begin_tests(xpce).

test(dialog, [setup(new(D, term_explorer)), cleanup(send(D, destroy))]) :-
    send(D, open_centered),
    send(D, keyboard_focus, D?entry),
    get(D, entry, I),
    get(D, keyboard_focus, I),
    send(D, press, '2+3*4'), send(I, typed, 'RET'),
    get(D?history?dict?members, size, 1),
    get(D?history?dict?members, head, History),
    get(History, label, 'DEG   add(2,mul(3,4)) = 14'),
    get(D?answer?selection, value, '14'),
    send(D, press, '/0'), send(D, press, evaluate),
    get(D?entry?displayed_value, value, 'Ans/0'),
    get(D?status_line?selection, value, 'Division by zero'),
    send(D, press, delete), send(D, press, '2'), send(D, press, evaluate),
    get(D?answer?selection, value, '7'),
    get(D?history?dict?members, tail, Division),
    get(Division, label, 'DEG   div(ans,2) = 7'),
    send(I, typed, 'ESC'), get(D?entry?displayed_value, value, ''),
    send(D, press, mode), send(D, press, 'cos(π)'), send(D, press, evaluate),
    get(D?answer?selection, value, '-1'),
    send(D, recall, History?object), get(D?entry?displayed_value, value, '2+3*4'),
    send(D, press, clear), send(D, press, '-1.23456789123e+308'),
    send(D, press, evaluate),
    get(D?answer?selection, value, '-1.23456789123e+308'),
    get(D?history?dict?members, size, 4),
    chain_list(D?graphicals, Widgets),
    forall(member(W, Widgets), fits(W)).

fits(W) :-
    get(W,x,X), get(W,y,Y), get(W,width,Width), get(W,height,Height),
    assertion(X >= 0), assertion(Y >= 0),
    assertion(X + Width =< 692), assertion(Y + Height =< 660),
    ( send(W, instance_of, button)
    -> assertion(Height == 48), assertion(memberchk(Width,[74,156]))
    ; true ).

:- end_tests(xpce).
