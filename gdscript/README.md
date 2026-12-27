# Pulse 42

A pocket arcade console built from Godot 4 Control nodes and GDScript. The
mint readout draws each digit as a five-by-seven grid of lamps. The amber
line keeps the left operand and pending operation visible. The separate
memory row and different key colors put arithmetic, corrections and scientific
functions in consistent places. Hover over a function for its full name.

The scene uses an anchored VBoxContainer and two six-column grids. Resizing
reflows the keys and changes the integer lamp pitch while keeping text at
native resolution. The initial window is 520 × 676 and the minimum is
426 × 568. Each BaseButton animates its own keycap inside a fixed well.
A press can interrupt an earlier return stroke. Arithmetic runs directly in
the input and button callbacks.

## Requirements and launch

Target platform is Arch Linux x86-64 with a graphical desktop and an OpenGL
3.3-capable driver. Build and run with standard Godot 4.8 or newer in the
4.x series. Tested with Arch packages `godot 4.8-1` (6b1d9928d),
`bash 5.3.20-1`, `coreutils 9.12-3`, `grep 3.12-2` and `mesa 1:26.3.3-1`.
The build downloads nothing. No add-ons, external assets or editor import
step are required.

Run these commands from the repository root to build and launch.

```sh
./gdscript/build.sh
./gdscript/bin/calc-gui
```

From a standalone copy of this directory use `./build.sh` followed by
`./bin/calc-gui`. The build runs both test suites headlessly against a
temporary copy, then prints the launcher path on success. Matching export
templates were unavailable, so keep `bin/project/` beside the launcher
and keep `godot` on PATH. Rebuild after editing the source.

## Operation

Try `2 + 3 × 4 =`. Pressing × immediately evaluates 2 + 3. The display
shows 5 with multiplication pending, and equals gives 20. A second binary
operator before a right operand replaces the pending operator. Equals while
waiting for that operand does nothing. Repeated equals leaves the result
unchanged. A digit after equals begins a new entry, and an operator continues
with the full-precision result.

| Key | Effect |
| --- | --- |
| Digits, period or comma | Enter a decimal number. The numeric keypad also works. |
| `+`, `-`, `*`, `/`, `^` | Add, subtract, multiply, divide, raise to a power |
| Enter, keypad Enter or `=` | Evaluate once, regardless of focus |
| F9, `!` | Change sign, factorial |
| Backspace | Remove the last digit or point. A completed result clears to zero. |
| Delete, Escape | Clear entry (CE), clear calculation (AC) |
| D | Toggle DEG and RAD |
| Arrows, Tab, Shift+Tab | Move the mint focus ring |
| Space | Activate the focused button once |
| Ctrl+Q | Close the window |

All functions have dedicated buttons. Apply a unary function after its
argument. Use `x²`, `√x`, `1/x`, `x!`, `exp`, `ln` or `log` for square,
square root, reciprocal, factorial, exponential, natural log or base-10 log.
For powers use `2 x^y 3 =` to get 8. The π and e keys supply constants.

The lit DEG or RAD lamp determines the input units of sin, cos and tan and
the output units of asin, acos and atan. ANG toggles units without changing
the current number. Start in DEG and tap `3 0 sin` for 0.5, then `asin` for
30. Switch to RAD and tap `π cos` for −1.

MS stores the displayed value at working precision. MR recalls it, M+ adds
to memory, M− subtracts and MC resets it. The M lamp indicates nonzero
memory. AC keeps both memory and angle mode. Neither persists across launches.

## Limits and correction

- Entry accepts 14 digits including a leading zero. Extra decimal points are
  ignored. Results use 64-bit floating point and display up to 12 significant
  digits, rounded with fixed-point formatting of the normalized magnitude.
  Decimal exponents below −4 or at least 12 use E notation. Rounding affects
  the display only.
- Nonzero magnitudes must be between 1E−300 and 1E300. Factorial accepts
  integers from 0 through 166. Powers require integer exponents for negative
  bases and positive exponents for a zero base. Only real results are supported.
- Trigonometric arguments are limited to magnitude 1E9 in the selected
  units. Quarter-turn counts within 5E−16 relative error of an integer use
  the exact axis value. Tangent rejects odd quarter-turns and angles whose
  absolute cosine is below 1E−12.
- An error keeps the operands and memory intact. Enter a replacement number
  or press CE to correct the right operand. For example, after `4 ÷ 0 =`
  press `CE 2 =` to get 2. AC abandons the calculation.

## Verification

Run the headless suites individually from this directory.

```sh
godot --headless --path . --script tests/model.gd
godot --headless --path . --script tests/gui.gd
```

For the packaged window check, build first, then run `./tests/x11.sh`.
From the repository root the equivalent command is
`./gdscript/tests/x11.sh ./gdscript/bin/calc-gui`. This check also needs
`xorg-server-xvfb 26.1.0-4`, `xorg-xauth 1.1.5-1`, `xorg-xdpyinfo 1.4.0-1`,
`dbus 1.16.6-1` and `xdotool 4.20260303.1-1` (tested versions).

The script verifies a private Xvfb display with a temporary profile and
private session bus. It opens the package, targets its window by PID and
title for Ctrl+Q, then runs the toolkit event tests against the packaged
scene. The checks use widget properties and font metrics. They capture no
images.

Both repository and standalone builds passed 83 model checks and 3,233
input and layout checks. The private X11 runs also passed startup, close,
rapid 1–2–3 taps, square of 12, single focus confirmation, keypad recovery,
angle changes and resizing. Xvfb reported harmless input-method and VSync
warnings with Mesa llvmpipe.

## Godot references

https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html

https://docs.godotengine.org/en/stable/tutorials/ui/gui_navigation.html

https://docs.godotengine.org/en/stable/classes/class_basebutton.html

https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html
