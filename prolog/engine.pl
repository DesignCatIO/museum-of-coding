:- module(engine, [initial/1, toggle/2, commit/4, begin_edit/4, display_number/2]).
:- use_module(library(dcg/basics), [blanks//0, digits//1]).

% Only a successful commit replaces Ans. The editor keeps its own text.
initial(state(deg, 0.0, editing)).
toggle(state(M, A, Phase), state(N, A, Phase)) :-
    ( M == deg -> N = rad ; N = deg ).

begin_edit(state(M, A, Phase), Key, state(M, A, editing), Change) :-
    ( Phase == committed, memberchk(Key, ['+', '-', '−', '*', '×', '/', '÷', '^', '!'])
    -> Change = replace('Ans')
    ; Phase == committed, Key \== edit
    -> Change = replace('')
    ; Change = keep
    ).

commit(state(M, Ans, _), Source, State, Reply) :-
    catch(calculate(Source, M, Ans, Result), Error, diagnose(Error, Result)),
    Reply = Result,
    ( Reply = ok(_, Value) -> State = state(M, Value, committed)
    ; State = state(M, Ans, editing)
    ).

diagnose(issue(Message), error(Message)).
diagnose(error(syntax_error(float_overflow), _), error('Number too large')).
diagnose(error(evaluation_error(float_overflow), _), error('Result too large')).
diagnose(error(evaluation_error(undefined), _), error('Undefined real result')).

calculate(Source, M, Ans, ok(Tree, Value)) :-
    ( atom_length(Source, L), L =< 256 -> true ; issue('Limit is 256 characters') ),
    downcase_atom(Source, Lower),
    atom_codes(Lower, Codes),
    phrase(expression(0, Tree), Codes, Rest),
    ( Rest == [] -> true
    ; Rest = [0')|_] -> issue('Unexpected closing parenthesis')
    ; issue('Expected an operator or end of input')
    ),
    eval(Tree, M, Ans, Value), !.

issue(Message) :- throw(issue(Message)).

% Left folds for + and *, recursion into a signed exponent for right-associative ^.
expression(D, T) --> product(D, First), sums(D, First, T).
sums(D, X, T) --> plus, !, product(D, Y), sums(D, add(X,Y), T).
sums(D, X, T) --> minus, !, product(D, Y), sums(D, sub(X,Y), T).
sums(_, X, X) --> [].

product(D, T) --> unary(D, First), products(D, First, T).
products(D, X, T) --> ("*" ; "×"), !, unary(D, Y), products(D, mul(X,Y), T).
products(D, X, T) --> ("/" ; "÷"), !, unary(D, Y), products(D, div(X,Y), T).
products(_, X, X) --> [].

plus --> "+".
minus --> "-" ; "−".
deeper(D, N) --> { ( D < 32 -> N is D+1 ; issue('Nesting limit is 32') ) }.
unary(D, T) --> blanks, signed(D, T).
signed(D, neg(T)) --> minus, !, deeper(D, N), unary(N, T).
signed(D, T) --> plus, !, deeper(D, N), unary(N, T).
signed(D, T) --> primary(D, X), blanks, suffix(D, X, T).
suffix(D, X, T) --> "!", !, deeper(D, N), blanks, suffix(N, fact(X), T).
suffix(D, X, pow(X,Y)) --> "^", !, deeper(D, N), unary(N, Y).
suffix(_, X, X) --> [].

primary(D, T) --> "(", !, group(D, T).
primary(_, pi) --> "π", !.
primary(D, T) --> [C], {code_type(C, alpha)}, !,
    word(Cs), {atom_codes(Name, [C|Cs])}, named(Name, D, T).
primary(_, X) --> decimal(X).

group(D, T) --> deeper(D, N), expression(N, T),
    ( ")" -> [] ; {issue('Expected a closing parenthesis')} ).

word([C|Rest]) --> [C], {code_type(C, alnum)}, !, word(Rest).
word([]) --> [].
named(Name, _, Name) --> {memberchk(Name, [ans,pi,e])}, !.
named(Name, D, T) -->
    { ( memberchk(Name,[sin,cos,tan,asin,acos,atan,sqrt,sqr,inv,fact,exp,ln,log10,log])
      -> true ; issue('Unknown name or function') ) },
    blanks, ( "(" -> group(D, X) ; {issue('Expected ( after function name')} ),
    {compound_name_arguments(T, Name, [X])}.

decimal(X) -->
    digits(Whole), fraction(Fraction),
    { ( Whole == [], Fraction == [] -> issue('Expected a number, name or (') ; true ) },
    exponent(Exp),
    ( "." -> {issue('Extra decimal point')} ; [] ),
    { append([[0'0],Whole,[0'.],Fraction,[0'0],Exp], Codes),
      number_codes(Float, Codes),
      ( Float =:= 0, (nonzero(Whole) ; nonzero(Fraction))
      -> issue('Number too small') ; true ),
      ( Float =:= round(Float), Float < 1.0e15 -> X is round(Float) ; X = Float )
    }.

nonzero(Digits) :- member(C, Digits), C \== 0'0, !.
fraction(Digits) --> ".", !, digits(Digits).
fraction([]) --> [].
exponent([0'e,Sign|Digits]) --> "e", !,
    ( minus -> {Sign = 0'-} ; (plus -> [] ; []), {Sign = 0'+} ),
    digits(Digits), { ( Digits == [] -> issue('Expected exponent digits') ; true ) }.
exponent([]) --> [].

% Every arithmetic expression below is fixed by the program.
eval(T, M, A, Value) :-
    evaluate(T, M, A, X),
    ( float_class(X, Class), memberchk(Class, [zero,normal,subnormal])
    -> Value = X ; issue('Result out of range') ).

evaluate(X, _, _, V) :- number(X), !, V is float(X).
evaluate(pi, _, _, V) :- V is pi.
evaluate(e, _, _, V) :- V is exp(1.0).
evaluate(ans, _, A, A).
evaluate(add(L,R), M, A, V) :- eval(L,M,A,X), eval(R,M,A,Y), V is X+Y.
evaluate(sub(L,R), M, A, V) :- eval(L,M,A,X), eval(R,M,A,Y), V is X-Y.
evaluate(mul(L,R), M, A, V) :- eval(L,M,A,X), eval(R,M,A,Y), V is X*Y.
evaluate(div(L,R), M, A, V) :- eval(L,M,A,X), eval(R,M,A,Y), divide(X,Y,V).
evaluate(pow(L,R), M, A, V) :-
    eval(L,M,A,X), eval(R,M,A,Y),
    ( X =:= 0, Y =< 0 -> issue('Zero needs a positive exponent')
    ; X < 0, Y =\= truncate(Y) -> issue('Negative base needs an integer exponent')
    ; V is X**Y
    ).
evaluate(neg(T), M, A, V) :- eval(T,M,A,X), V is -X.
evaluate(inv(T), M, A, V) :- eval(T,M,A,X), divide(1.0,X,V).
evaluate(sqr(T), M, A, V) :- eval(T,M,A,X), V is X*X.
evaluate(sqrt(T), M, A, V) :-
    eval(T,M,A,X),
    ( X < 0 -> issue('Square root needs a nonnegative input') ; V is sqrt(X) ).
evaluate(fact(T), M, A, V) :-
    eval(T,M,A,X),
    ( (X < 0 ; X =\= truncate(X)) -> issue('Factorial needs a nonnegative integer')
    ; X > 170 -> issue('Factorial limit is 170')
    ; factorial(X, 1.0, V)
    ).
evaluate(exp(T), M, A, V) :- eval(T,M,A,X), V is exp(X).
evaluate(ln(T), M, A, V) :- eval(T,M,A,X), positive(X), V is log(X).
evaluate(log10(T), M, A, V) :- eval(T,M,A,X), positive(X), V is log10(X).
evaluate(log(T), M, A, V) :- evaluate(log10(T), M, A, V).
evaluate(sin(T), M, A, V) :- eval(T,M,A,X), radians(M,X,R), V is sin(R).
evaluate(cos(T), M, A, V) :- eval(T,M,A,X), radians(M,X,R), V is cos(R).
evaluate(tan(T), M, A, V) :-
    eval(T,M,A,X), radians(M,X,R),
    ( abs(cos(R)) < 2.0e-12 -> issue('Tangent undefined at odd quarter turns')
    ; V is tan(R)
    ).
evaluate(asin(T), M, A, V) :- eval(T,M,A,X), unit(X), R is asin(X), angle(M,R,V).
evaluate(acos(T), M, A, V) :- eval(T,M,A,X), unit(X), R is acos(X), angle(M,R,V).
evaluate(atan(T), M, A, V) :- eval(T,M,A,X), R is atan(X), angle(M,R,V).

divide(X,Y,V) :- ( Y =:= 0 -> issue('Division by zero') ; V is X/Y ).
positive(X) :- ( X > 0 -> true ; issue('Logarithm needs a positive input') ).
unit(X) :- ( abs(X) =< 1 -> true ; issue('Input must be between -1 and 1') ).
factorial(X, Acc, V) :-
    ( X < 2 -> V = Acc
    ; Next is X-1, Product is Acc*X, factorial(Next, Product, V)
    ).

radians(deg, X, R) :- bounded_angle(X), R is (X - 360*round(X/360))*pi/180.
radians(rad, X, X) :- bounded_angle(X).
bounded_angle(X) :- ( abs(X) =< 10000 -> true ; issue('Angle magnitude exceeds 10000') ).
angle(deg, R, V) :- V is R*180/pi.
angle(rad, R, R).

display_number(Value, Text) :-
    ( Value =:= 0 -> Text = '0'
    ; format(atom(Text), '~12g', [Value])
    ).
