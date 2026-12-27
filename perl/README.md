# Perl Desk Tape

Type an expression on the left. The segmented display holds the most recent
answer, and each press of Enter adds a numbered receipt on the right. The
keypad groups scientific functions above the arithmetic block so the six
trigonometric keys are always visible. Gold marks the active angle unit and
the equals key.

The interface uses Perl/Tk packed frames, raised buttons, an editable Entry
and a disabled, scrollable Text widget. Text tags put **Recall** and **Copy**
on each successful row and align monospaced totals at the right margin.
Errors appear in red and have only **Recall**. A Tk Canvas draws the large
digits even on X servers with only a small fixed font. The keypad uses ASCII
labels for the same reason.

## Run on Arch Linux x86-64

From the repository root, build and launch with an X11 display or XWayland.

```sh
./perl/build.sh
./perl/bin/calc-gui
```

The build checks dependencies, compiles the script for syntax checking,
runs the headless tests and copies the launcher and its modules to `perl/bin/`.
It prints the absolute launcher path on success. The whole `bin/` directory
can be moved together. No downloads, configuration files or network access
are needed. The dependency manifest is `cpanfile`.

| Purpose | Packages and tested versions |
| --- | --- |
| Calculator | perl 5.44.0-1 (5.36 minimum), perl-tk 804.036-9 |
| Build and unit tests | /bin/sh, coreutils 9.12-3, Perl's POSIX 2.26, Test::More 1.302219 and prove 3.52 |
| Private GUI tests | xorg-server-xvfb 26.1.0-4 with xvfb-run, xorg-xauth 1.1.5-1, xorg-xdpyinfo 1.4.0-1, util-linux 2.42.4-1 |
| Additional launcher checks | xdotool 4.20260303.1-1 |

## Work a calculation

1. Type `2.5e2/4` and press Enter. The total reads `62.5`. Click **Copy** on that row to place its displayed answer on the clipboard.
2. Click **Recall**, press Backspace and type `5`. Enter records the revised result `50` on a new row.
3. Type `*sin(30)` and press Enter in DEG mode. The new line reads `Ans*sin(30)` and the answer is `25`.
4. Try `9/0`. The error leaves the formula editable and keeps `25` in Ans. Replace the zero with `3` and press Enter to recover.

## Controls

| Control | Action |
| --- | --- |
| Digits, `.`, `EE` | Enter a decimal or exponent. Type `e` or `E` for EE. |
| `+`, `-`, `*`, `/`, `^`, `!` | Add, subtract, multiply, divide, raise to a power or apply factorial. The parser also accepts − × ÷. |
| Enter, keypad Enter or `=` | Evaluate the whole expression. After success, an operator continues from Ans and a digit starts over. |
| Arrows, Home, End, mouse click | Edit the current formula, including after a successful calculation. |
| Backspace, keypad DEL, Delete | Remove the previous character, or use keyboard Delete to remove the next. A selection takes priority. |
| Escape or C button | Clear the input and retain Ans. |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select the input, copy, cut or paste. Drag to select receipt text for ordinary copying. |
| DEG / RAD | Choose degrees or radians for direct trig inputs and inverse trig outputs. DEG is the default. Changing mode leaves prior results intact. |
| Recall | Load the original formula and angle unit for editing. Prior Ans references expand to parenthesized numbers so they retain their original meaning. |
| Clear tape, Ctrl+Q | Clear the receipt while retaining Ans, or quit the program. |

Use `pi` (or π), `e` and `Ans` as values. Ans starts at zero. Function names
are case-insensitive. Use `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `ln`,
`log` or `log10` (base ten), `exp`, `sqrt`, `sq` (x^2), `inv` (1/x) and
`fact` (also postfix !). A function button wraps the selection or a freshly
committed answer. In an unfinished formula it inserts the function and
opening parenthesis. Use the `)` key to close the call. For example,
`sin(30)*sqrt(2^6)` gives `4` in DEG mode. Multiplication must be explicit.
Powers associate right and precede unary signs, so `-2^2` is `-4`.

## Limits

- The parser accepts 512 characters and up to 48 recursive expression levels. Expanded Ans values count toward the length on recall.
- Arithmetic uses Perl numbers with 64-bit floating point on the tested build. The display and clipboard use 14 significant digits with scientific notation when appropriate. Ans retains the working value. Near the floating-point limits, rounding can lose low digits and arithmetic underflow can yield zero.
- Results must be finite and real. Zero to a nonpositive power is rejected. Factorials accept integers from 0 through 170. Direct trig inputs are limited to magnitude 1e9 in the selected unit. Near quarter-turns, a relative tolerance of 4e-16 identifies exact zeros and undefined tangent poles.
- The receipt stays in memory until cleared or closed. X11 font availability affects typography and the rendering of pasted symbols.

## Tests

```sh
cd perl
prove -l t/parser.t t/session.t
./test-gui.sh
```

The GUI script allocates an isolated Xvfb display and private runtime directory.
It checks actual button sizes, keyboard input, receipt selection actions,
focus, angle changes, correction, long results and rejection of pasted Perl
code. The parser consumes fixed tokens and evaluates only its own arithmetic
grammar. Perl block exceptions carry diagnostics.

Perl/Tk references

https://metacpan.org/pod/Tk

https://metacpan.org/pod/Tk::Entry

https://metacpan.org/pod/Tk::Text
