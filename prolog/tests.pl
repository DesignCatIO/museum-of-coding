:- use_module(library(plunit)).
:- use_module(engine).

:- begin_tests(term_explorer).

test(single_tree) :-
    initial(S),
    findall(R, commit(S, '2+3*4', _, R), [ok(add(2,mul(3,4)),14.0)]).

test(arithmetic, [forall(member(Source-Expected, [
    '(2+3)*4'-20, '2^3^2'-512, '-2^2'-(-4), '2^-2'-0.25,
    '1e-3*1000'-1, '-.2E+1 + 4.'-2, '10-3-2'-5, '12/3/2'-2,
    '2 × (5 − 2) ÷ +3'-2, '2^3!'-64, '3!^2'-36, '0!'-1, '5!'-120,
    'sin(30)'-0.5, 'cos(60)'-0.5, 'tan(45)'-1, 'asin(.5)'-30,
    'acos(0)'-90, 'atan(1)'-45, 'sin(asin(.2))'-0.2,
    'ln(e)'-1, 'log10(1000)'-3, 'log(10)'-1,
    'sqrt(sqr(-4))+inv(2)+exp(0)'-5.5
]))]) :-
    initial(S), commit(S, Source, _, ok(_,V)),
    assertion(abs(V-Expected) < 1.0e-12).

test(radians) :-
    initial(S), toggle(S,R),
    commit(R, 'cos(π)', T, ok(_,V)), assertion(abs(V+1) < 1.0e-12),
    commit(T, 'asin(1)', U, ok(_,W)), assertion(abs(W-pi/2) < 1.0e-12),
    commit(U, 'tan(3*pi/2)', _, error(_)),
    commit(U, 'tan(5231*pi/2)', _, error(_)).

test(reject_and_recover, [forall(member(Bad, [
    '', 'halt.', '?- halt.', 'call(halt)', '2abc', '1.2.3', '1..2', '(2+4',
    '3)', '()', '.', '4+', '3^', '4*', '1e-', '1 2', '4**2',
    '1/0', 'inv(0)', '(-1)!', '0.5!', '171!', 'exp(999)', '1e309',
    '1e-999', '10^400', 'sqrt(-1)', 'ln(0)', 'log(-9)', 'acos(2)',
    'asin(-2)', 'tan(90)', 'tan(-270)', 'sin(1e250)', '(-2)^0.5', '0^-1'
]))]) :-
    initial(S), commit(S, '7', T, ok(_,7.0)),
    commit(T, Bad, U, error(Message)), assertion(atom(Message)),
    commit(U, 'Ans * 2', _, ok(_,14.0)).

test(bounds) :-
    initial(S),
    length(Signs,33), maplist(=('−'),Signs), atomic_list_concat(Signs, Prefix),
    atom_concat(Prefix, '1', Deep), commit(S, Deep, _, error('Nesting limit is 32')),
    length(Digits,257), maplist(=('1'),Digits), atomic_list_concat(Digits,Long),
    commit(S, Long, _, error('Limit is 256 characters')).

test(edit_after_success) :-
    initial(S), commit(S, '1/3', T, ok(_,V)),
    display_number(V,'0.333333333333'),
    begin_edit(T, '*', U, replace('Ans')),
    begin_edit(T, '7', U, replace('')),
    begin_edit(T, edit, U, keep),
    begin_edit(U, '1', U, keep),
    commit(U, 'Ans*3', _, ok(_,1.0)).

test(display) :-
    display_number(-0.0, '0'),
    display_number(1.0e100, Large), assertion(atom_length(Large,6)).

:- end_tests(term_explorer).
