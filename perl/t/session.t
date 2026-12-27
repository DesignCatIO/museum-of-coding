use v5.36;
use Test::More;
use DeskTape::Session;

my $desk = DeskTape::Session->new;
is($desk->total, 0, 'Start with zero');
is($desk->mode, 'DEG', 'Default angle unit');
is($desk->submit('2.5e2/4')->{answer}, '62.5', 'Submit');
is($desk->prefix('8'), '', 'Digit replaces committed formula');
is($desk->prefix('+'), undef, 'Keep typing in the formula');

my $row = $desk->submit('1/3');
is($row->{answer}, '0.33333333333333', 'Round only on display');
is($desk->prefix('*'), 'Ans', 'Continue with operator');
my $times = $desk->submit('Ans*3');
is($times->{answer}, '1', 'Full precision through Ans');
$desk->mode('RAD');
my $formula = $desk->recall($times);
is($desk->mode, 'DEG', 'Recall restores mode');
is($desk->prefix('4'), undef, 'Recalled input is editable');
is($desk->submit($formula)->{answer}, '1', 'Recall uses original Ans');
is($desk->submit('-0')->{answer}, '0', 'No minus zero');
is($desk->submit('1e100')->{answer}, '1e+100', 'Use exponent notation');

for my $invalid ('sqrt(-1)', '2/0', 'exp(1000)', '1;exit') {
    $desk->submit('1/3');
    my $bad = $desk->submit($invalid);
    ok($bad->{error} && !exists $bad->{answer}, 'Show only the error');
    is($bad->{source}, $invalid, 'Retain editable input');
    is($desk->prefix('2'), undef, 'Allow correction');
    is($desk->submit('Ans*3')->{answer}, 1, 'Recover with last valid Ans');
}
$desk->edit;
is($desk->prefix('-'), undef, 'Manual edit cancels continuation');
done_testing;
