package DeskTape::Session;

use v5.36;
use utf8;
use DeskTape::Parser;

sub new ($class) {
    return bless { ans => 0, mode => 'DEG', committed => 0 }, $class;
}

sub mode ($self, $mode = undef) {
    $self->{mode} = $mode if defined $mode;
    return $self->{mode};
}

sub total ($self) {
    return sprintf('%.14g', $self->{ans});
}

sub submit ($self, $source) {
    my $row = { source => $source, mode => $self->mode, prior => $self->{ans} };
    my $result = eval {
        DeskTape::Parser->calculate($source, $row->{mode}, $row->{prior});
    };
    if (my $error = $@) {
        chomp $error;
        $self->{committed} = 0;
        $row->{error} = $error;
    } else {
        $self->{committed} = 1;
        $self->{ans} = $result;
        $row->{answer} = $self->total;
    }
    return $row;
}

sub edit ($self) {
    $self->{committed} = 0;
}

# The Entry keeps its own cursor and selection. Only request replacement
# when starting the first keystroke after a successful calculation.
sub prefix ($self, $text) {
    return undef unless $self->{committed};
    $self->edit;
    return $text =~ m{\A[+*/^!×÷−-]} ? 'Ans' : '';
}

sub recall ($self, $row) {
    $self->edit;
    $self->mode($row->{mode});
    my $source = $row->{source};
    # A recalled formula must still use the value it was written against.
    my $prior = sprintf('(%.17g)', $row->{prior});
    $source =~ s/\bans\b/$prior/gi;
    return $source;
}

1;
