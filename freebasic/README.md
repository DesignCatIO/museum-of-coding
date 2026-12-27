# Vector 86

A desktop scientific calculator in FreeBASIC for Arch Linux x86-64. The face is a 430 × 324 grid drawn in GfxLib. A mint readout and dim, unlit segments recall a benchtop instrument. Light keys form the number pad, blue-green keys chain operations, and amber connects the shift key to the inverse-function legends. The small type is 14 pixels tall at the default scale.

The design uses the QuickBASIC tradition of drawing directly with `LINE`, reading local bitmap glyphs from `DATA`, and interpreting explicit keyboard and pointer records. The window uses `ScreenRes` with the 32-bit X11 driver. One set of grid coordinates drives both rendering and hit testing. The event loop sleeps between polls and redraws on input. GfxLib background and driver notes are at https://www.freebasic.net/wiki/GfxLib

## Requirements

Use an X11 desktop or XWayland with a working `DISPLAY`. The following Arch packages were used. GfxLib comes with FreeBASIC. The scripts do not download dependencies.

| Purpose | Tested packages |
| --- | --- |
| Build | freebasic 1.10.3-1, gcc 16.2.1+r23+gd564253eb6c8-1, binutils 2.47-4, bash 5.3.20-1, coreutils 9.12-3 |
| Link and run | glibc 2.44+r95+ga19add984c22-1, ncurses 6.6-2, libx11 1.8.14-1, libxext 1.3.7-1, libxpm 3.5.20-1, libxrandr 1.5.5-1, libxrender 0.9.13-1 |
| GUI tests only | xorg-server-xvfb 26.1.0-4, xorg-xauth 1.1.5-1, xdotool 4.20260303.1-1, util-linux 2.42.4-1 |

Arch package sources and downloads are available at https://archlinux.org/packages/ and https://archive.archlinux.org/packages/

## Build and run

From the repository root, run

```sh
./freebasic/build.sh
./freebasic/bin/calc-gui
```

The script prints the executable's absolute path on success. The fixed window is 860 × 648 by default. For 1290 × 972, launch with `VECTOR_SCALE=3 ./freebasic/bin/calc-gui`. The standalone executable needs no data files.

## Operation

Try `2 + 3 × 4 =`. Pressing × commits the sum, so the display shows 5 and a pending multiplication. The result is 20. A new operator before a right operand replaces the pending operator. Equals while waiting does nothing. Repeated equals leaves the answer unchanged. An operator continues from the answer, while a digit or point begins a fresh entry.

In DEG, click `0 . 5`, then `2ND`, then the key now labeled `ASIN`. The display reads 30. Click the same key again for the ordinary sine and the display returns to 0.5. The shift latch affects one key and can be canceled by pressing 2ND again. DEG/RAD changes the units for trig inputs and inverse outputs. It preserves the number on screen. AC preserves the angle mode.

| Keyboard | Action |
| --- | --- |
| 0–9, period | Enter a number |
| +, -, *, /, ^ | Add, subtract, multiply, divide, raise to a power |
| Enter or = | Finish the operation |
| Backspace | DEL removes the last typed character |
| Delete | CE replaces just the current entry with zero |
| Escape | AC clears the calculation |
| F1, F2, F9 | Toggle 2ND, toggle DEG/RAD, change sign |
| Arrow keys or Tab, then Space | Move the mint focus outline and press the selected key |
| F10 or window close | Exit |

The left bank holds the scientific keys. Square, square root, reciprocal, factorial, LN, base-10 LOG, exponential and trig functions act immediately on the current value. π and e replace it. A pointer press commits on release over the same key. Leaving the key cancels the press.

On error, the display flags the problem and shows the saved left operand for a pending calculation or the retained number otherwise. Type a replacement value or use CE. For example, after `7 ÷ 0 =`, type `2 =` to recover 3.5. Sign change and Backspace can correct a bad typed operand.

## Precision and limits

- Input accepts 12 digits and one decimal point. Additional digits and repeated points are ignored. Results use 12 significant digits with trailing zeros removed and scientific notation for long magnitudes. The registers keep binary64 Double precision. The numeric range for nonzero results is approximately 2.23 × 10⁻³⁰⁸ through 1.80 × 10³⁰⁸.
- Real arithmetic only. Factorials require integers from 0 through 170. Negative bases require integer exponents, and zero to a nonpositive power is rejected.
- Trig inputs are limited to 10⁸ radians after conversion. Tangent rejects values near poles when the absolute cosine is at most `1e-14 * (1 + abs(radians))`. Ordinary floating-point roundoff can produce small residuals at exact mathematical zeros.
- There is no exponent entry or expression parser. The calculator executes one key at a time.

## Tests

From the project directory, run

```sh
./build.sh
fbc -exx -w all tests.bas -x bin/tests
./bin/tests
./test-gui.sh
VECTOR_SCALE=3 ./test-gui.sh
```

`tests.bas` includes the production engine. The GUI tests need permission to start a private Xvfb server. Each run allocates its own display, authority file and runtime directory, clears Wayland variables, and targets the calculator window by ID. The tests compare the numeric and mode information in the title, exercise mouse cancellation, shift, keyboard navigation and error recovery, and send a window-manager close event using the FreeBASIC X11 bindings.
