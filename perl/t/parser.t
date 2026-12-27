use v5.36;
use utf8;
use Test::More;
use DeskTape::Parser;

my $builder = Test::More->builder;
binmode $builder->output, ":utf8";
for my $case (
    ['2+3*4',14], ['(2+3)*4',20], ['2^3^2',512], ['-2^2',-4],
    ['1e-3*1000',1], ['2.5e2/4',62.5], ['-.25E+2',-25], ['2^-2',0.25],
    ['−2×4÷2',-4], ['(-2)^3',-8], ['1.+.2',1.2], ['Ans*2',14],
    ['sin(30)',0.5], ['asin(.5)',30], ['cos(π)',-1,'RAD'], ['ln(e)',1],
    ['log10(1000)',3], ['0!',1], ['5!',120], ['2^3!',64], ['fact(3)',6],
    ['inv(sqrt(sq(-4)))',0.25], ['ln(exp(3))',3], ['log(10)',1],
    ['atan(1)',45], ['acos(-1)',180], ['tan(45)',1], ['sin(180)',0],
    ['acos(0)',1.5707963267948966,'RAD'], ['tan(pi/4)',1,'RAD'],
    ['sin(asin(0.23))',0.23,'RAD'], ['cos(-90)',0], ['-0',0],
) {
    my ($source, $expected, $mode) = @$case;
    my $got = DeskTape::Parser->calculate($source, $mode // 'DEG', 7);
    cmp_ok(abs($got - $expected), '<', 1e-12, $source);
}

for my $source ('', ' ', '1a', '1..2', '1.1.1', '1e+', '(3', '3)', '2^',
    '4+', '5(', '2 3', '3pi', 'sin()', 'pi()', 'abs(5)', '3;exit',
    '1/0', 'inv(0)', 'sqrt(-1)', 'ln(0)', 'log(-2)', 'acos(2)', 'asin(-2)',
    '(-1)!', '1.2!', '171!', '10^400', 'exp(1000)', '1e309', '1e-999',
    '1e308 * 10', '(-2)^0.5', '0^-1', '0^0', 'tan(-90)', 'tan(270)',
    'cos(1e12)', '(' x 50 . '1' . ')' x 50, '-' x 100 . '1', '2^' x 60 . '3',
    '0' x 513, 'tan(pi/2)', 'tan(-7*pi/2)') {
    my $mode = $source =~ /pi\// ? 'RAD' : 'DEG';
    my $ok = eval { DeskTape::Parser->calculate($source, $mode); 1 };
    ok(!$ok && length($@), "Reject $source");
}

our $changed = 0;
eval { DeskTape::Parser->calculate(q{do { $main::changed++; 42 }}); };
like($@, qr/Invalid character/, 'Reject punctuation as data');
is($changed, 0, 'No side effects');
done_testing;
