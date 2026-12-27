package DeskTape::Parser;

use v5.36;
use utf8;
use POSIX qw(asin acos atan tan isfinite fmod strtod);

use constant PI => 4 * atan2(1, 1);
use constant MAX_LENGTH => 512;
use constant MAX_DEPTH => 48;

my %precedence = ('+' => 1, '-' => 1, '*' => 2, '/' => 2, '^' => 4);
my %unary = (
    sq   => sub ($x) { $x * $x },
    sqrt => sub ($x) { die "Square root needs x ≥ 0\n" if $x < 0; sqrt $x },
    inv  => sub ($x) { divide(1, $x) },
    fact => \&factorial,
    exp  => sub ($x) { exp $x },
    ln   => sub ($x) { natural_log($x) },
    log  => sub ($x) { natural_log($x) / log(10) },
    log10 => sub ($x) { natural_log($x) / log(10) },
);

sub calculate ($class, $source, $mode = 'DEG', $ans = 0) {
    die "Use DEG or RAD\n" unless $mode eq 'DEG' || $mode eq 'RAD';
    die "Limit is 512 characters\n" if length($source) > MAX_LENGTH;
    $source =~ tr{−×÷}{-*/};
    my $self = bless { source => $source, degree => $mode eq 'DEG', ans => $ans }, $class;
    $self->advance;
    my $result = $self->expression(0, 0);
    die "Unexpected input at $self->{column}\n" if length $self->{token};
    return $result == 0 ? 0 : $result;
}

sub advance ($self) {
    for ($self->{source}) {
        /\G\s*/gc;
        $self->{column} = pos() + 1;
        if (/\G((?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?)/gc) {
            $self->{token} = $1;
        } elsif (/\G([A-Za-z][A-Za-z0-9]*|[π()+*\/!^-])/gc) {
            $self->{token} = lc $1;
        } elsif (/\G\z/) {
            $self->{token} = '';
        } else {
            die "Invalid character at $self->{column}\n";
        }
    }
}

# A prefix sign consumes powers but leaves products to its caller.
# Only ^ admits an operator of equal precedence on its right.
sub expression ($self, $minimum, $depth) {
    die "Too many nested operations\n" if $depth > MAX_DEPTH;
    my $token = $self->{token};
    my $column = $self->{column};
    $self->advance;
    my $left;
    if ($token eq '-' || $token eq '+') {
        $left = $self->expression(3, $depth + 1);
        $left = -$left if $token eq '-';
    } elsif ($token =~ /\A[0-9.]/) {
        my ($number) = strtod($token);
        die "Number too small\n" if !$number && $token =~ /\A[0.]*[1-9]/;
        $left = checked($number);
    } elsif ($token eq 'pi' || $token eq 'π') {
        $left = PI;
    } elsif ($token eq 'e') {
        $left = exp(1);
    } elsif ($token eq 'ans') {
        $left = $self->{ans};
    } elsif ($token eq '(' || $token =~ /\A[a-z]/) {
        if ($token ne '(') {
            die "Expected ( at $self->{column}\n" unless $self->{token} eq '(';
            $self->advance;
        }
        $left = $self->expression(0, $depth + 1);
        die "Expected ) at $self->{column}\n" unless $self->{token} eq ')';
        $self->advance;
        $left = checked($self->function($token, $left)) unless $token eq '(';
    } else {
        die "Expected a value at $column\n";
    }

    while (1) {
        my $op = $self->{token};
        if ($op eq '!') {
            $self->advance;
            $left = factorial($left);
            next;
        }
        my $rank = $precedence{$op};
        last unless defined $rank && $rank >= $minimum;
        $self->advance;
        my $right = $self->expression($rank + ($op ne '^'), $depth + 1);
        if    ($op eq '+') { $left += $right }
        elsif ($op eq '-') { $left -= $right }
        elsif ($op eq '*') { $left *= $right }
        elsif ($op eq '/') { $left = divide($left, $right) }
        else {
            die "Undefined power of zero\n" if !$left && $right <= 0;
            die "Power has no real result\n" if $left < 0 && int($right) != $right;
            $left **= $right;
        }
        checked($left);
    }
    return $left;
}

sub checked ($value) {
    die "Numeric overflow\n" unless isfinite($value);
    return $value;
}

sub divide ($a, $b) {
    die "Division by zero\n" if $b == 0;
    return $a / $b;
}

sub natural_log ($x) {
    die "Log needs x > 0\n" unless $x > 0;
    return log $x;
}

sub factorial ($x) {
    die "Use a whole number ≥ 0\n" if $x < 0 || $x != int($x);
    die "Factorial limit is 170\n" if $x > 170;
    my $product = 1;
    $product *= $_ for 2 .. $x;
    return $product;
}

sub function ($self, $name, $x) {
    return $unary{$name}->($x) if exists $unary{$name};
    if ($name =~ /\A(?:asin|acos|atan)\z/) {
        die "Use a value from −1 to 1\n" if $name ne 'atan' && abs($x) > 1;
        my $angle = $name eq 'asin' ? asin($x) : $name eq 'acos' ? acos($x) : atan($x);
        return $self->{degree} ? $angle * 180 / PI : $angle;
    }
    die "Unknown function\n" unless $name =~ /\A(?:sin|cos|tan)\z/;
    die "Angle too large\n" if abs($x) > 1e9;
    my $quarter = $self->{degree} ? 90 : PI / 2;
    my $turns = $x / $quarter;
    my $nearest = int(abs($turns) + 0.5);
    if (abs(abs($turns) - $nearest) <= 4e-16 * abs($turns)) {
        die "Tangent is undefined\n" if $name eq 'tan' && $nearest % 2;
        return 0 if $name eq "cos" ? $nearest % 2 : !($nearest % 2);
    }
    my $angle = $self->{degree} ? fmod($x, 360) * PI / 180 : $x;
    return $name eq 'sin' ? sin($angle) : $name eq 'cos' ? cos($angle) : tan($angle);
}

1;
