package DeskTape::Window;

use v5.36;
use utf8;
use Tk;
use DeskTape::Session;

my $case = '#30283e';
my $ink = '#292037';
my $paper = '#fff6df';
my $gold = '#ffbd62';
my $orchid = '#dbc1fa';
my $wine = '#9e2642';
my $white = '#fffafd';
my $mono = 'DejaVu Sans Mono';
my $sans = 'DejaVu Sans';

sub new ($class) {
    my $root = MainWindow->new(-title => 'Perl Desk Tape');
    my $self = bless { root => $root, desk => DeskTape::Session->new, count => 0 }, $class;
    $root->configure(-background => $case);
    $root->optionAdd('*Font', [$sans, -14]);
    $root->optionAdd('*Button.highlightColor', $gold);
    $root->optionAdd('*Button.highlightBackground', $case);
    $root->optionAdd('*Button.highlightThickness', 2);
    $root->optionAdd('*Button.borderWidth', 2);

    my $panel = $root->Frame(-bg => $case)->pack(
        -side => 'left', -fill => 'both', -expand => 1, -padx => 17, -pady => 15);
    $self->display($panel);
    $self->keypad($panel);
    $self->receipt;
    $self->bindings;
    $self->sync_mode;
    $root->update('idletasks');
    $root->minsize($root->reqwidth, $root->reqheight);
    $self->show_answer;
    $self->{entry}->focus;
    return $self;
}

sub display ($self, $panel) {
    my $bar = $panel->Frame(-bg => $case)->pack(-fill => 'x', -pady => [0, 11]);
    $bar->Label(-text => '$perl', -fg => $gold, -bg => $case,
        -font => [$mono, -22, 'bold'])->pack(-side => 'left');
    $bar->Label(-text => 'Desk Tape', -fg => $white, -bg => $case,
        -font => [$sans, -20, 'bold'])->pack(-side => 'left', -padx => 5);
    for my $unit (qw(RAD DEG)) {
        $self->{$unit} = $bar->Button(-text => $unit, -font => [$mono, -14, 'bold'],
            -width => 5, -activebackground => $orchid,
            -command => [\&change_mode, $self, $unit])->pack(-side => 'right');
    }

    my $lcd = $panel->Frame(-bg => $paper, -relief => 'sunken', -bd => 3)
        ->pack(-fill => 'x', -padx => 3, -pady => [0, 12]);
    $self->{entry} = $lcd->Entry(-font => [$mono, -20], -width => 30,
        -highlightthickness => 2, -highlightcolor => '#845498',
        -highlightbackground => '#dfd4c6', -selectbackground => '#573778',
        -borderwidth => 0, -bg => '#fffdf4', -fg => $ink, -insertwidth => 2)
        ->pack(-fill => 'x', -padx => 9, -pady => [9, 2], -ipady => 8);
    my $line = $lcd->Frame(-bg => $paper)->pack(-fill => 'x', -padx => 9, -pady => [2, 6]);
    $self->{indicator} = $line->Label(-text => 'ANS', -fg => '#6c5a69', -bg => $paper,
        -font => [$mono, -13, 'bold'])->pack(-side => 'left');
    $self->{total} = $line->Canvas(-bg => $paper, -highlightthickness => 0,
        -height => 34, -width => 370)
        ->pack(-fill => 'x', -expand => 1);
    $self->{total}->bind('<Configure>', sub { $self->draw_total });
}

sub keypad ($self, $panel) {
    my @rows = (
        [qw(sin cos tan ln log exp)],
        [qw(asin acos atan x^2 sqrt 1/x)],
        ['(', ')', 'pi', 'e', 'x^y', 'x!'],
        [qw(7 8 9 / DEL)],
        [qw(4 5 6 * C)],
        [qw(1 2 3 - Ans)],
        [qw(0 . EE + =)],
    );
    for my $i (0 .. $#rows) {
        my $row = $panel->Frame(-bg => $case)->pack(
            -fill => 'both', -expand => 1, -pady => [$i == 3 ? 10 : 1, 1]);
        for my $key (@{$rows[$i]}) {
            my ($bg, $fg, $size) = $i < 3 ? ('#58476d', $white, 15)
                : $key eq '=' ? ($gold, $ink, 23)
                : $key =~ /\A[0-9.]\z/ ? ('#f7edf6', $ink, 21)
                : $key =~ m{\A[/*+-]\z} ? ('#774d68', '#ffdb99', 22)
                : ($orchid, $ink, 16);
            $row->Button(-text => $key, -width => 1, -fg => $fg, -bg => $bg,
                -activebackground => '#ffdb99', -activeforeground => $ink,
                -font => [$sans, -$size, 'bold'], -padx => 1, -pady => $i < 3 ? 9 : 13,
                -command => [\&press, $self, $key])->pack(
                    -side => 'left', -expand => 1, -fill => 'both', -padx => 1);
        }
    }
}

sub receipt ($self) {
    my $sheet = $self->{root}->Frame(-bg => $paper)->pack(-side => 'right',
        -fill => 'both', -expand => 1, -padx => [0, 19], -pady => 17);
    my $top = $sheet->Frame(-bg => $paper)->pack(-fill => 'x', -padx => 12, -pady => 9);
    $top->Label(-text => 'RECEIPT', -fg => $ink, -bg => $paper,
        -font => [$mono, -17, 'bold'])->pack(-side => 'left');
    $top->Button(-text => 'Clear tape', -fg => '#654962', -bg => $paper,
        -highlightbackground => $paper, -activebackground => $orchid,
        -font => [$sans, -13, 'bold'], -command => [\&clear_tape, $self])
        ->pack(-side => 'right');
    $sheet->Frame(-height => 2, -bg => '#cdbfae')->pack(-fill => 'x');
    my $scroll = $sheet->Scrollbar(-width => 12, -bg => '#cfbfd0',
        -troughcolor => '#eee3cd')->pack(-side => 'right', -fill => 'y');
    my $text = $self->{text} = $sheet->Text(-state => 'disabled', -bg => $paper,
        -font => [$mono, -15], -width => 36, -height => 15, -wrap => 'char',
        -fg => $ink, -borderwidth => 0, -highlightcolor => '#845498',
        -highlightbackground => $paper, -padx => 11, -pady => 8,
        -selectbackground => '#573778', -yscrollcommand => ['set', $scroll])
        ->pack(-expand => 1, -fill => 'both');
    $scroll->configure(-command => ['yview', $text]);
    $text->tagConfigure('number', -font => [$mono, -13, 'bold'], -foreground => '#716271');
    $text->tagConfigure('action', -font => [$mono, -13, 'bold'], -foreground => '#634383',
        -underline => 1);
    $text->tagConfigure('formula', -spacing1 => 4);
    $text->tagConfigure('amount', -justify => 'right', -font => [$mono, -18, 'bold'],
        -spacing1 => 3, -spacing3 => 12, -foreground => '#164a46');
    $text->tagConfigure('error', -foreground => $wine, -spacing3 => 12, -spacing1 => 3,
        -font => [$sans, -14, 'bold']);
    $text->tagBind('action', '<Enter>', sub { $text->configure(-cursor => 'hand2') });
    $text->tagBind('action', '<Leave>', sub { $text->configure(-cursor => 'xterm') });
}

sub record ($self, $row) {
    my $text = $self->{text};
    my $id = ++$self->{count};
    $text->configure(-state => 'normal');
    $text->insert('end', sprintf("%03d  %s    ", $id, $row->{mode}), 'number');
    $text->insert('end', 'Recall', ['action', "recall$id"]);
    $text->tagBind("recall$id", '<ButtonRelease-1>', sub { $self->recall($row) });
    unless ($row->{error}) {
        $text->insert('end', '   ', 'number');
        $text->insert('end', 'Copy', ['action', "copy$id"]);
        $text->tagBind("copy$id", '<ButtonRelease-1>', sub { $self->copy_answer($row) });
    }
    my $line = $row->{source};
    $line =~ s/[\r\n\t]/ /g;
    $text->insert('end', "\n", 'number', "$line\n", 'formula');
    if ($row->{error}) {
        $text->insert('end', "!  $row->{error}\n", 'error');
    } else {
        $text->insert('end', "=  $row->{answer}\n", 'amount');
    }
    $text->configure(-state => 'disabled');
    $text->see('end');
}

sub clear_tape ($self) {
    my $text = $self->{text};
    $text->configure(-state => 'normal');
    $text->delete('1.0', 'end');
    $text->tagDelete("recall$_", "copy$_") for 1 .. $self->{count};
    $self->{count} = 0;
    $text->configure(-state => 'disabled');
    $self->{entry}->focus;
}

sub recall ($self, $row) {
    $self->replace($self->{desk}->recall($row));
    $self->sync_mode;
    $self->show_answer;
    $self->{entry}->focus;
}

sub copy_answer ($self, $row) {
    $self->{text}->clipboardSet('--', $row->{answer});
}

sub sync_mode ($self) {
    for my $unit (qw(DEG RAD)) {
        my $on = $unit eq $self->{desk}->mode;
        $self->{$unit}->configure(-bg => $on ? $gold : '#58476d',
            -fg => $on ? $ink : $white, -relief => $on ? 'sunken' : 'raised');
    }
}

sub change_mode ($self, $unit) {
    $self->{desk}->mode($unit);
    $self->sync_mode;
    $self->{entry}->focus;
}

sub replace ($self, $source) {
    my $entry = $self->{entry};
    $entry->delete(0, 'end');
    $entry->Insert($source);
}

sub show_answer ($self) {
    $self->{error} = undef;
    $self->draw_total;
}

# Some X11 servers expose only the 6x13 core bitmap font. A small segment
# display keeps all 14 significant digits legible there and on larger screens.
my %segments = (
    0 => 'abcdef', 1 => 'bc', 2 => 'abdeg', 3 => 'abcdg', 4 => 'bcfg',
    5 => 'acdfg', 6 => 'acdefg', 7 => 'abc', 8 => 'abcdefg', 9 => 'abcdfg',
    e => 'adefg', '-' => 'g', '+' => 'gh', '.' => 'i',
);
my %strokes = (
    a => [2, 4, 10, 4], b => [12, 6, 12, 15], c => [12, 19, 12, 28],
    d => [2, 30, 10, 30], e => [0, 19, 0, 28], f => [0, 6, 0, 15],
    g => [2, 17, 10, 17], h => [6, 12, 6, 22], i => [6, 28, 6, 30],
);

sub draw_total ($self) {
    my $face = $self->{total};
    $face->delete('all');
    my $x = $face->width - 5;
    if ($self->{error}) {
        $self->{indicator}->configure(-text => 'ERR', -fg => $wine);
        $face->createText($x, 17, -anchor => 'e', -text => $self->{error},
            -fill => $wine, -font => [$sans, -16, 'bold']);
        return;
    }
    $self->{indicator}->configure(-text => 'ANS', -fg => '#6c5a69');
    for my $digit (reverse split //, $self->{desk}->total) {
        $x -= 12;
        for my $segment (split //, $segments{$digit}) {
            my ($a, $b, $c, $d) = @{$strokes{$segment}};
            $face->createLine($x+$a, $b, $x+$c, $d, -fill => $ink,
                -width => 3, -capstyle => 'round');
        }
        $x -= $digit eq '.' ? 0 : 5;
    }
}

sub submit ($self) {
    my $row = $self->{desk}->submit($self->{entry}->get);
    if ($row->{error}) {
        $row->{error} =~ s{≥}{>=}g;
        $row->{error} =~ tr{−}{-};
    }
    $self->record($row);
    if ($row->{error}) {
        $self->{error} = $row->{error};
        $self->draw_total;
    } else {
        $self->show_answer;
    }
}

sub edit ($self) {
    $self->{desk}->edit;
    $self->show_answer;
}

sub prepare ($self, $text) {
    my $prefix = $self->{desk}->prefix($text);
    $self->replace($prefix) if defined $prefix;
    $self->show_answer;
}

sub press ($self, $key) {
    my $entry = $self->{entry};
    $entry->focus;
    if ($key eq '=') {
        $self->submit;
    } elsif ($key eq 'C' || $key eq 'DEL') {
        $self->edit;
        $key eq 'C' ? $self->replace('') : $entry->Backspace;
    } else {
        my %tokens = ('x^2' => 'sq', '1/x' => 'inv',
            'x^y' => '^', 'x!' => '!', 'EE' => 'E');
        my $text = $tokens{$key} // $key;
        if ($text ne 'pi' && $text =~ /\A[a-z]{2,}\z/) {
            my $selected = $entry->selectionPresent ? $entry->getSelected : '';
            my $prefix = $self->{desk}->prefix($text);
            if (defined $prefix) {
                $self->replace("$text(Ans)");
            } else {
                $entry->Insert($selected ne '' ? "$text($selected)" : "$text(");
            }
            $self->show_answer;
        } else {
            $self->prepare($text);
            $entry->Insert($text);
        }
    }
}

sub typed ($self, $char, $key) {
    if ($key =~ /\A(?:Left|Right|Home|End|BackSpace|Delete)\z/) {
        $self->edit;
    } elsif (defined $char && $char =~ /[[:print:]]/) {
        $self->prepare($char);
    }
}

sub bindings ($self) {
    my $e = $self->{entry};
    # Prepare committed values before Tk::Entry performs its native edit.
    $e->bindtags([$e, ref($e), $self->{root}, 'all']);
    $e->bind('<KeyPress>', [sub { $self->typed($_[1], $_[2]) }, Ev('A'), Ev('K')]);
    $e->bind('<Button-1>', sub { $self->edit });
    $e->bind('<Control-KeyPress>', sub { });
    $e->bind('<Alt-KeyPress>', sub { });
    $e->bind('<Control-a>', sub {
        $self->edit;
        $e->selectionRange(0, 'end');
        $e->icursor('end');
        Tk->break;
    });
    $e->bind('<<Paste>>', sub {
        my $paste = eval { $e->clipboardGet };
        if (defined $paste) {
            $self->prepare($paste);
            $e->Insert($paste);
        }
        Tk->break;
    });
    for my $event (qw(Return KP_Enter equal)) {
        $e->bind("<$event>", sub { $self->submit; Tk->break });
    }
    $e->bind('<Escape>', sub { $self->press('C'); Tk->break });
    $self->{root}->bind('<Control-q>', sub { $self->{root}->destroy });
}

1;
