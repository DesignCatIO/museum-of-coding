# Meridian SC 166

Meridian is a scientific desktop calculator written in Object Pascal with
Free Pascal’s Delphi dialect, Lazarus LCL and the Qt 6 widget set.

## Build and run on Arch Linux x86-64

Use an Arch graphical desktop with Qt 6 platform support. The table lists
the installed packages used for testing. Arch packages provide all dependencies.
The build and tests download nothing and need no global IDE configuration.

| Purpose | Arch packages and tested versions |
| --- | --- |
| Build tools | bash 5.3.20-1, coreutils 9.12-3, binutils 2.47-4, fpc 3.2.4-1, lazarus 4.8-2 |
| GUI | qt6pas 6.2.10-4, qt6-base 6.12.1-2, ttf-dejavu 2.37+18+g9b5d1b2f-8 |
| Window tests | xorg-server-xvfb 26.1.0-4, xorg-xauth 1.1.5-1, xdotool 4.20260303.1-1, util-linux 2.42.4-1 |

From the repository root, build and then launch the native executable.

```sh
./object-pascal/build.sh
./object-pascal/bin/calc-gui
```

The script gives lazbuild a project-local profile, selects Qt 6 and uses
the precompiled LCL units in `/usr/lib/lazarus`. Set `LAZARUSDIR` if that tree
lives elsewhere. Intermediate files go in `build/`. Only the path to the
completed binary goes to standard output. The form resource is linked in.
The project also works independently with `./build.sh` and `./bin/calc-gui`
inside this directory.

## Working at the instrument

The recessed display has two lines. The top line shows the pending operation,
last calculation or error. Select text in the larger read-only field to copy
the displayed number. The status bar shows memory and the current angle mode.
Zero is the empty memory value.

The left bank pairs each circular function with its inverse in the row below.
The right bank groups number entry and operations, with a dark equals key and
warm clear keys. The SC 166 name refers to the highest supported factorial.
A matrix of beveled `TSpeedButton` descendants retains focus in the edit or
radio group. The same typed commands drive button clicks and form key preview.
The edit and panel are anchored, and the keypad resizes down to a form size
of 560 × 458 at 96 DPI.

| Key | Action |
| --- | --- |
| 0–9, period or comma | Enter digits and decimal point |
| +, -, *, /, ^ | Add, subtract, multiply, divide, raise to a power |
| Enter or = | Finish the pending calculation |
| Backspace, F9 | Remove the last typed character, toggle sign |
| Delete, Escape | Clear entry (CE), clear calculation (AC) |
| M, R, K | Add to memory (M+), recall (MR), clear memory (MC) |
| P, E, ! | π, Euler’s number, factorial |
| F2, F3 | Select degrees or radians and focus that radio |
| Tab, Shift+Tab | Move focus between the display and angle controls |
| Arrow keys in angle group | Switch mode |
| Ctrl+A, Ctrl+C in display | Select all, copy selection |
| Ctrl+Q | Close |

Try **7 M+ M+ CE MR ÷ 2 =** with empty memory. MR brings back 14 and the
answer is 7. AC leaves memory and the selected angle intact. For a keyboard
version use `K 7 M M Delete R / 2 Enter`.

- Execution is immediate. **2 + 3 × 4 =** gives 20. Before entering the right
  operand, a different operator replaces the pending one. Equals without a
  right operand waits. Repeated equals leaves a completed answer unchanged.
  A digit starts a new entry after equals. An operator continues from the result.
- Click any unary key to transform the current displayed value. DEG starts
  selected. In DEG, **30 sin** gives 0.5 and **asin** returns about 30.
  RAD uses radians for both forward inputs and inverse outputs. Changing mode
  preserves the number already on screen.
- An error restores the registers from before the failed command. For example,
  after **8 ÷ 0 =**, press **CE 2 =** for 4. Backspace edits typed digits only.
  Use CE to replace a computed operand. Arbitrary expressions cannot be pasted
  or evaluated.

## Numeric limits

Input allows 15 digits including an initial zero. Results use binary64
registers and are formatted to 14 significant digits with scientific notation
as needed. Chaining and memory use the stored value. Floating-point rounding
can leave a small residual after subtraction. Accuracy falls near tangent
poles. Forward angles are limited to an absolute value of 10 million in the
active units. An angle within 4 × 10⁻¹⁶ times its magnitude of an odd
quarter-turn is treated as a tangent pole.

The supported magnitudes are zero and 10⁻³⁰⁰ through 10³⁰⁰. Factorial accepts
integers 0 through 166. Powers require a whole exponent for negative bases and
a positive exponent for a zero base. The calculator handles real numbers only.

## Verification

Run the following from the repository root after building.

```sh
./object-pascal/test.sh
./object-pascal/tests/window.sh
```

The first command builds a separate FPC driver with range and overflow checks
against the production engine. The second uses an authenticated private Xvfb
display with Qt’s XCB integration and a temporary profile. It drives the
packaged window by ID, checks results against its title, resizes it and closes
it. Both test paths also work from a standalone copy using `./test.sh` and
`./tests/window.sh`.

For background on Delphi speed buttons and LCL key routing, see
https://docwiki.embarcadero.com/Libraries/Athens/en/Vcl.Buttons.TSpeedButton
and https://lazarus-ccr.sourceforge.io/docs/lcl/forms/tcustomform.keypreview.html
