# Odin SC-26

A desktop scientific calculator for Arch Linux x86-64. A notched rotary switch sets the angle unit. The amber display shows the pending operation above the entry, then the completed calculation. The separate memory strip has a lamp that stays lit even when the stored value is zero.

The panel follows raylib's immediate-mode drawing style. Odin arrays describe the keys, scale and display segments. The same logical coordinates drive drawing and hit testing, including when the panel is letterboxed. The raised key faces move when pressed. Cool-colored legends mark the inverse trigonometric keys, which have their own row. No shift mode is required.

## Build and run

From the repository root, run

```sh
./odin/build.sh
./odin/bin/calc-gui
```

The executable opens a 680 × 744 window with a 544 × 596 minimum. The project also works on its own. From inside `odin/`, run `./build.sh` then `./bin/calc-gui`.

Tested with these Arch packages and an X11 desktop environment under Xvfb.

| Purpose | Packages and versions |
| --- | --- |
| Build | odin dev_2026_12-1 (709b1cf51), clang 23.1.7-4, binutils 2.47-4, bash 5.3.20-1, coreutils 9.12-3 |
| Graphics and font | raylib 6.2-1, libx11 1.8.14-1, mesa 26.3.3-1 or an equivalent OpenGL driver, ttf-dejavu 2.37+18+g9b5d1b2f-8 |
| GUI test only | xorg-server-xvfb 26.1.0-4, xorg-xauth 1.1.5-1, xorg-xdpyinfo 1.4.0-1, xdotool 4.20260303.1-1 |

Use the Arch package repositories for prerequisites. The build downloads nothing. The tested Odin package ships Git LFS pointers in place of its Linux raylib binaries. The script copies Odin's unchanged `vendor:raylib` binding into the ignored `.build/` directory and links against Arch's matching `/usr/lib/libraylib.so.620`. The app reads `/usr/share/fonts/TTF/DejaVuSans-Bold.ttf` at launch.

## Controls

Select a function after entering its operand. For example, press **6 0 cos** in DEG to get **0.5**. Drag the selector to RAD and press **π cos** for **−1**. Click either label to select the corresponding position, or click the center to toggle. Release outside a control to cancel. The selector sets the units of future trig inputs and inverse trig outputs. Changing units leaves the displayed value alone.

| Keyboard | Action |
| --- | --- |
| 0–9, period or comma | Enter a number |
| +, -, *, /, ^ | Add, subtract, multiply, divide, raise to a power |
| Enter or = | Evaluate |
| N or F9 | Toggle sign |
| Backspace | Remove the last typed character |
| Delete | CE clears just the current entry |
| Escape or C | AC clears both operands and the operator |
| P, E, ! | π, Euler's number, factorial |
| R | Toggle DEG / RAD |
| Tab, Shift+Tab, arrows | Move focus. Left and right on the selector choose DEG and RAD |
| Space | Activate the focused control |
| Q | Close the window |

**MS** stores the number. **M+** and **M−** add to and subtract from memory. **MR** recalls it and **MC** clears it. AC preserves both memory and angle mode. Memory lasts until the application closes.

## Calculation and limits

- Arithmetic runs left to right. **2 + 3 × 4 =** gives **20**. A second operator before the next entry replaces the first. A unary key acts on the displayed value.
- After equals, a digit starts over and an operator continues from the answer. Equals without a complete pending operation leaves the number unchanged.
- Entry accepts 14 digits plus a sign and a decimal point. The display retains typed zeros, then rounds results to 12 significant digits with scientific notation for long or small results. Further operations and memory use the original binary64 value. Normal floating-point rounding applies.
- Results may be zero or have magnitude from 1e−300 through 1e300. Factorial accepts integers from 0 through 166. Powers with negative bases require integer exponents. Zero raised to a nonpositive exponent is rejected.
- Trigonometric inputs are limited to 100 million quarter-turns. Exact odd quarter-turns are invalid for tangent. A rounded approximation of π/2 may produce a large finite tangent. Use the π key to retain precision.
- On error the previous entry and pending operands remain available. Use Backspace to edit, or type a replacement number. For **9 ÷ 0 =**, press **3 =** to recover **3**.

## Verification

After building, run these from the repository root.

```sh
odin test odin/state -out:odin/bin/checks -thread-count:2 -define:ODIN_TEST_THREADS=2
ldd ./odin/bin/calc-gui
./odin/test-gui.sh
```

The Odin tests cover calculation, accuracy, error recovery, memory, gestures and scaled hit rectangles. The GUI test starts a private 192 DPI Xvfb display, targets the launched window by process and window ID, and checks the window title after clicks, drags, keyboard input and resizes. It closes the app with Q. It takes no screenshots.

## References

- https://odin-lang.org/docs/overview/
- https://pkg.odin-lang.org/vendor/raylib/
- https://www.raylib.com/cheatsheet/cheatsheet.html
