use v5.36;
use Test::More;
use Tk;
use DeskTape::Window;

plan skip_all => 'Use ./test-gui.sh for a private Xvfb display'
    unless $ENV{DESKTAPE_XVFB} && $ENV{DISPLAY} eq $ENV{DESKTAPE_XVFB};

sub Tk::Error { fail("Tk callback failed: @_") }

my $ui = DeskTape::Window->new;
my ($root, $entry, $text) = @$ui{qw(root entry text)};
$root->update;
$entry->focusForce;
$root->update;

my %buttons;
sub inspect ($widget) {
    if ($widget->class eq 'Button') {
        my $key = $widget->cget('-text');
        $buttons{$key} = $widget;
        my $needed = 8 + $root->fontMeasure($widget->cget('-font'), $key);
        ok($widget->ismapped && $widget->width >= $needed, "Room for $key");
    }
    inspect($_) for $widget->children;
}
inspect($root);
is(scalar keys %buttons, 41, 'All keys available');
sub click ($key) {
    $buttons{$key}->invoke;
    $root->update;
}

sub type_keys (@keys) {
    for my $key (@keys) {
        $entry->eventGenerate("<KeyPress-$key>");
        $root->update;
    }
}

sub click_tag ($tag) {
    my ($index) = $text->tagRanges($tag);
    my ($x, $y) = $text->bbox($index);
    for my $event (qw(Motion ButtonPress-1 ButtonRelease-1)) {
        $text->eventGenerate("<$event>", -x => $x + 2, -y => $y + 2);
        $root->update;
    }
}

type_keys(qw(2 period 5 e 2 slash 4 Return));
is($ui->{desk}->total, '62.5', 'Keyboard input');
is($ui->{count}, 1, 'Exactly one receipt');
click_tag('copy1');
is($text->clipboardGet, '62.5', 'Copy answer');
click('C');
click_tag('recall1');
is($entry->get, '2.5e2/4', 'Recall original');
is($root->focusCurrent, $entry, 'Recall returns focus');
type_keys(qw(BackSpace 5 Return));
is($ui->{desk}->total, 50, 'Replace the divisor');
type_keys(qw(plus 1 Return));
is($ui->{desk}->total, 51, 'Continue via Ans');
type_keys(qw(9 slash 0 Return));
like($ui->{error}, qr/zero/, 'Error display');
is($ui->{desk}->total, 51, 'Keep prior total');
click('DEL');
click('3');
click('=');
is($ui->{desk}->total, 3, 'Fix by keypad');
click('RAD');
click('C');
click('cos');
click('pi');
click(')');
click('=');
is($ui->{desk}->total, -1, 'Radians via keypad');
is($root->focusCurrent, $entry, 'Keypad returns focus');
click('DEG');
click('asin');
is($entry->get, 'asin(Ans)', 'Apply to committed answer');
type_keys('Return');
is($ui->{desk}->total, -90, 'Degrees via keypad');
type_keys('Escape');
is($entry->get, '', 'Escape clears input');

our $changed = 0;
my $data = q{do { $main::changed++; "unsafe"; } };
$entry->clipboardSet('--', $data);
$entry->eventGenerate('<Control-KeyPress-v>');
$root->update;
is($entry->get, $data, 'Paste intact');
type_keys('Return');
like($ui->{error}, qr/Invalid character/, 'Reject pasted Perl');
is($changed, 0, 'No side effects');
$entry->eventGenerate('<Control-KeyPress-a>');
type_keys(qw(8 Return));
is($ui->{desk}->total, 8, 'Replace selection');
my $receipt = $text->get('1.0', 'end');
like($receipt, qr/Division by zero/, 'Receipt stores errors');
$text->delete('1.0', 'end');
is($text->get('1.0', 'end'), $receipt, 'Receipt stays read-only');
click('Clear tape');
is($text->get('1.0', 'end'), "\n", 'Remove old rows');
is($ui->{desk}->total, 8, 'Clear tape preserves answer');
click('C');
$entry->Insert('-1.2345678901234e-300');
click('=');
my ($left, undef, $right) = $ui->{total}->bbox('all');
ok($left >= 0 && $right <= $ui->{total}->width, 'Longest exponent fits');
$root->destroy;
done_testing;
