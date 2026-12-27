# Sample desk

A scientific calculator for Arch Linux x86-64, written in R with the bundled
`tcltk` interface. The blue `>` prompt and numbered, scrollable transcript echo
an R session. Each result has its own index and a comment recording the angle
mode. Green marks the numeric results and sample controls. Raised gray function
keys sit beside lighter digits, with direct access to all inverse functions.
Making the window taller gives extra space to the transcript.

## Build and run

From the repository root, in a UTF-8 locale with an X11 desktop or XWayland
for interactive use, run

```sh
./r/build.sh
./r/bin/calc-gui
```

The build checks for R and Tcl/Tk support, runs the arithmetic and session
tests and installs the R files beside a shell launcher in `r/bin/`. It prints
the launcher path on success. The launcher runs `Rscript --vanilla` and waits
for the window to close. Neither step downloads anything. Run the build again
after editing the source. A standalone copy of this directory works too.

### Dependencies tested on Arch

| Purpose | Packages and tested versions |
| --- | --- |
| Desktop | r 4.6.2-1 including tcltk 4.6.2, tcl and tk 8.6.16-1, ttf-dejavu 2.37+18+g9b5d1b2f-8 |
| Shell and file tools | bash 5.3.20-1, coreutils 9.12-3 |
| GUI tests only | xorg-server-xvfb 26.1.0-4, xorg-xauth 1.1.5-1, xorg-xdpyinfo 1.4.0-1, xdotool 4.20260303.1-1, dbus 1.16.6-1, util-linux 2.42.4-1, grep 3.12-2 |

## A short session

1. Enter `2`, press Enter, then click **Add observation**. Repeat for `4` and
   `9`. The strip shows three observations and a mean of 5.
2. Click **Remove last**. The mean becomes 3. Click **Insert mean**, enter
   `*sin(30)+sqrt(16)` in DEG and press Enter. Result `[4]` is 5.5.
3. Type `/0` and press Enter. The editor keeps `Ans/0` with a division error.
   Replace the zero with 2 and press Enter for 2.75. The sample still holds
   just 2 and 4.

Each click on **Add observation** saves one copy of the last committed result.
Editing, clearing or an error disables adding until the next success. Removing
an observation leaves Ans intact. **Insert mean** inserts a parenthesized
numeric snapshot so later sample changes cannot alter an expression. An
empty sample displays a dash and disables insertion and removal.

## Keys and syntax

| Action | Input |
| --- | --- |
| Evaluate | Enter, keypad Enter or the on-screen `=` |
| Edit | Arrows, Home, End, selection, native Tk cut/copy/paste, Backspace or Delete |
| Clear the prompt | Escape or Clear |
| Close | Ctrl+Q or the window close control |
| Numbers | Signed decimals, `.`, `E` or `e` for exponents, e.g. `-.25E+2` |
| Arithmetic | `+`, `-`, `*`, `/`, `^`, parentheses and postfix `!` |
| Constants and recall | `pi` or π, `e`, `Ans` |
| Functions | `square`, `sqrt`, `inv`, `fact`, `ln`, `log10`, `exp`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan` |

Names are case sensitive. Use explicit multiplication and close each function
call with `)`. The x², √x and 1/x keys begin calls to `square(`, `sqrt(` and
`inv(`. The x! key appends `!`. Factorial binds most tightly, then powers
(right to left), unary signs, multiplication and division, addition and
subtraction. For example, `-2^2` gives −4.

After success a digit starts fresh. An operator or `!` continues from Ans.
Press Escape before starting a new negative number. Ans survives an error
or clear. DEG starts selected. DEG and RAD govern direct trig inputs and
inverse trig outputs. Switching modes affects future evaluations only.

## Tests

```sh
(cd r && Rscript --vanilla tests/engine.R && Rscript --vanilla tests/session.R)
./r/build.sh
./r/tests/gui.sh
```

The GUI check requires a built launcher. It allocates an authenticated Xvfb
display, verifies readiness and starts a private D-Bus session with Wayland
disabled. R checks Tk geometry, focus, input, samples, rounding, angle
changes and error recovery. Then xdotool drives the packaged window by ID
and closes it. The tested minimum window was 649 × 560 pixels at the test
display's font scaling. Tk computes it from the controls at startup.

## Boundaries

Only scalar real expressions are accepted. A dedicated tokenizer and
precedence parser limit input to 512 characters and recursive depth to 32.
There is no execution of R source from the prompt. The calculator keeps
R doubles (roughly 15–16 significant digits, magnitude up to about
1.798 × 10^308). Output rounds to 12 significant digits and uses scientific
notation for large or small values. Mean insertion uses 17 significant
digits for round trips. Underflow can round to zero. Overflow, nonfinite
results, invalid domains and zero to a nonpositive power produce errors.
Factorial accepts integers from 0 through 170. Trig inputs are bounded to
a billion half-turns. Tangent rejects odd quarter-turns within four machine
epsilons scaled by the magnitude in half-turns or one, whichever is larger.
Transcript and sample live in memory until the window closes.

## R references

https://stat.ethz.ch/R-manual/R-devel/library/tcltk/html/tcltk-package.html

https://stat.ethz.ch/R-manual/R-devel/library/tcltk/html/TkCommands.html

https://stat.ethz.ch/R-manual/R-devel/library/base/html/Syntax.html

https://stat.ethz.ch/R-manual/R-devel/library/base/html/Trig.html
