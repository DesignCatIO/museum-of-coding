# Hare / 24

A scientific desk calculator for Arch Linux x86-64. A five-column grid keeps the digits in the center and arithmetic down the right edge. The amber key completes the calculation. The dark readout shows the current number with one line above it for the pending operation, completed calculation or correction. The header carries the memory value and angle unit.

The window opens at 520 × 724 and supports resizing down to 380 × 536. Hare uses the same integer cell boundaries for both drawing and pointer tests. Raylib draws the pixel hare and solid key faces with rectangles, then measures each label before placing it. Monospaced digits keep decimal entry steady. An inset outline marks focus and a brief solid fill acknowledges presses.

## Build and run

From the repository root on a graphical desktop, run

```sh
./hare/build.sh
./hare/bin/calc-gui
```

In a standalone copy of this directory, use `./build.sh` and `./bin/calc-gui`. The build uses one job, keeps its cache under `.cache/` and prints the executable path on success. The binary uses the installed raylib shared library and fonts. No dependencies are downloaded.

| Requirement | Tested Arch packages |
| --- | --- |
| Compiler and linker | hare 0.26.3-1, harec 0.26.3-1, qbe 1.3-1, binutils 2.47-4, gcc 16.2.1+r23+gd564253eb6c8-1, pkgconf 3.0.11-1 |
| Display | raylib 6.2-1 (pkg-config 6.2.0), ttf-dejavu 2.37+18+g9b5d1b2f-8, OpenGL 3.3 driver (tested with Mesa 26.3.3) |
| GUI checks only | Bash, coreutils, util-linux 2.42.4-1, xorg-server-xvfb 26.1.0-4, xorg-xauth 1.1.5-1, xdotool 4.20260303.1-1, Mesa software rendering |

`raylib.ha` declares the C functions and structs used here against the installed 6.2 header. The build checks this version and the DejaVu Sans Bold and Sans Mono files under `/usr/share/fonts/TTF/`. The calculator, input loop, geometry and drawing code are Hare. Arithmetic functions return tagged results, so errors can be handled before either operand changes.

## Using the calculator

Click any key or move the outline with arrows, Tab or Shift+Tab and press Space. Keyboard input uses raylib press events on a US layout. Holding a digit enters it once.

| Keys | Action |
| --- | --- |
| 0–9, period or comma | Enter digits and a decimal point |
| +, -, *, /, ^ | Add, subtract, multiply, divide, raise to a power |
| Enter or = | Complete a pending calculation |
| N, Backspace | Change the sign of the displayed value, remove the last typed character |
| Delete, Escape | Clear this entry (CE), clear the calculation (AC) |
| S, C, T | Sine, cosine, tangent. Hold Shift for the inverse functions |
| D | Toggle the DEG/RAD key at lower left |
| P, E, ! | π, Euler's number, factorial |
| M, R, X | Store (STO), recall (RCL), exchange (X↔M) |
| Q | Close the window |

The numeric keypad also handles decimals, arithmetic and Enter. The scientific rows include dedicated buttons for square, square root, reciprocal, natural log (ln), decimal log (log) and exponential (eˣ). Unary functions act immediately on the displayed value. DEG is the initial unit. Direct trig uses the selected input unit and inverse trig returns angles in that unit. Changing modes leaves the number unchanged.

Try `2 + 3 × 4 =`. The multiplication key first produces 5 and the answer is 20. A second operator before a new entry replaces the first. Equals with an outstanding operator but no right operand waits for input. Repeated equals leaves the last result alone. A digit starts fresh after a result and an operator continues with it.

For a correction, try `8 ÷ 0 =`, then `CE 2 =`. The pending division survives and gives 4. A digit after an arithmetic error also replaces the bad entry. Backspace can edit typed digits after an error. AC preserves mode and memory. Store zero to clear memory. For example, `7 STO AC 4 ± X↔M` shows 7 with −4 in memory. Another exchange restores both.

## Limits and checks

- Entry holds 15 characters including the decimal point, plus a separate sign. Extra digits raise an entry warning. Repeated decimal points are ignored.
- Results and memory use binary64. The main display rounds results to 12 significant digits and switches to scientific notation when needed. The strip may abbreviate operands further. Further calculations use the retained value.
- Only real, finite results are supported. The calculator rejects subnormal results, overflow, division by zero, invalid domains, zero to a nonpositive power and fractional powers of negative numbers. Exponent magnitude is limited to 1024. Factorials accept integers from 0 through 170.
- Trig input is limited to one billion quarter-turns. Odd quarter-turns have no tangent. The radian check also rejects points within a few floating-point rounding steps of a pole. Large angles lose precision during reduction.

Run the tests from the project directory.

```sh
./build.sh
./test.sh
./test-gui.sh
```

`test.sh` runs `hare test` on the production engine and keypad with separate caches for native and raylib-linked tests. The GUI check starts a private Xvfb server with its own authorization cookie, disables Wayland and sends xdotool input to the packaged window. It checks the title readout after a held digit, two memory exchanges, arithmetic, a mode change, error correction, resizing, edge clicks and keyboard navigation. It closes the application without recording any images.

## References

Hare tagged unions and error handling — https://harelang.org/tutorials/introduction/

Raylib language binding catalog — https://github.com/raysan5/raylib/blob/master/BINDINGS.md
