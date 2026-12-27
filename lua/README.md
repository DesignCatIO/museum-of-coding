# Moondrop

Moondrop is a Lua scientific calculator drawn in LÖVE 11.5. A smiling crescent sits above a recessed green LCD. The shorter keys on the hinged strip leave room for deep number keys and a double-height equals key. Warm coral marks correction, mint marks arithmetic, and the little star beside M slides when memory changes. The case, lettering on the LCD, glints and hinges use LÖVE primitives. Key labels use LÖVE's built-in font.

The calculator uses Lua tables and metatables for independent calculator and panel instances. LÖVE's callbacks dispatch actions directly. A single transform centers the 480 × 720 layout and maps pointer events back to the same coordinates. The minimum window is 408 × 612. Wider or taller windows leave space around the case.

## Requirements and launch

Tested on Arch Linux x86-64. The build requires these installed packages and downloads nothing.

| Package | Tested version | Use |
| --- | --- | --- |
| love | 11.5-3 | Graphical runtime with LuaJIT |
| luajit | 2.1.1795877850+b82d612-1 | Source check and standalone tests |
| bash | 5.3.20-1 | Build and launcher |
| coreutils | 9.12-3 | File installation and shell utilities |

A graphical session with an OpenGL driver is required to use Moondrop. For a regular desktop launch, run these commands from the repository root.

```sh
./lua/build.sh
./lua/bin/calc-gui
```

The build checks the LÖVE version and Lua syntax, then installs the local runtime directory beside the launcher. Keep `bin/moondrop/` with `bin/calc-gui`. Run the build again after source changes. From an independent copy of this directory use `./build.sh` and `./bin/calc-gui`.

## Controls

Click and release on the same key to activate it. Drag away to cancel. The white outline follows keyboard focus. Tab and Shift+Tab move it, and Space presses the outlined key. Only Backspace repeats. Leaving the window's keyboard focus cancels a held click and held Shift.

| Keys | Action |
| --- | --- |
| Digits, decimal point or comma | Enter a number. The keypad also works. |
| +, −, *, /, ^ | Add, subtract, multiply, divide, raise to a power |
| Enter or = | Finish the pending calculation |
| F9, Backspace | Toggle sign, remove the last typed character |
| Delete, Escape | CE clears one operand. AC cancels the calculation and latched Shift. |
| D | Toggle the DEG or RAD key. The LCD also shows the mode. |
| S, C, T | Sine, cosine, tangent |
| Hold Shift, or tap I | Show asin, acos and atan. I or the SHIFT button latches until a trig function is used or toggled off. |
| P, E, ! | Insert π, insert Euler's number, apply factorial |

The shifted symbol shortcuts use US key positions. The panel also offers x², √x, 1/x, x!, x^y, ln (natural logarithm), log (base 10) and exp (e raised to x). MS stores the displayed value at working precision, MR recalls it and MC clears it. AC preserves memory and the angle mode. Both reset on exit.

## Try it

* Start in DEG. Press **0 . 5 SHIFT asin** to display **30**. DEG uses degrees for forward input and inverse output. RAD uses radians. Changing mode leaves the current number alone.
* Press **2 + 3 × 4 =** to display **20**. Pressing × finishes 2 + 3, then the status line shows 5 ×. An operator before a new entry replaces the pending one. Unary functions act on the displayed number. Equals has no effect while waiting for a right operand. Repeated equals keeps the result. A subsequent operator continues from the answer and a digit starts fresh.
* Press **8 ÷ 0 =**. The error leaves the entry and pending division intact. Press **CE 2 =** to get **4**. A fresh digit can also replace an invalid entry. Backspace edits typed digits and can dismiss an error on a computed value.

## Precision and limits

An entry holds 15 digits including the leading zero. Further digits and duplicate decimal points are ignored. Arithmetic uses binary64 floating point. Results round to 12 significant digits for the screen only, switching to scientific notation for long or very small values. The segmented E denotes a power of ten. A minus on a zero being edited can start a negative fraction. Computed zero displays as 0.

Only real operations are supported. Zero to a nonpositive power and negative bases with noninteger exponents give errors. Factorial accepts integers from 0 through 170. Forward trig inputs are limited to one million revolutions. Values within a relative tolerance of 10⁻¹⁵ of nonzero quarter-turns use the exact quadrant, so tangent at odd quarter-turns gives an error. Nonfinite results and detectable underflow to zero are rejected. Decimal fractions and large integers can incur normal floating-point rounding. There is no expression editor or persistent history.

## Checks

Standalone tests use the production Lua modules. The GUI check additionally requires Arch packages xorg-server-xvfb 26.1.0-4, xorg-xauth 1.1.5-1, xorg-xdpyinfo 1.4.0-1, dbus 1.16.6-1, util-linux 2.42.4-1 and Mesa 1:26.3.3-1 for software OpenGL.

```sh
cd lua
./build.sh
luajit tests/calculator.lua
luajit tests/panel.lua
./tests/private-x11.sh ./bin/calc-gui --verify
```

The helper checks the private Xvfb PID and connection before starting LÖVE. It isolates home, XDG paths, X authorization and the session bus, disables Wayland and forces SDL to X11. The packaged test exercises real LÖVE callbacks, checks glyphs and hit geometry at four window sizes, and quits with a status code. Results are text only.

The 51 calculation sequences, additional precision checks, panel tests and GUI checks passed in the repository and a standalone copy. Wide and tall letterboxing, inverse sine, focus loss, dragging off a button, quick input during feedback and error recovery passed. A separate normal launch also exited cleanly on an X11 window close request.

## References

Lua table prototypes and metatables

https://www.lua.org/pil/16.1.html

LÖVE 11.5 and the callback programming model

https://love2d.org/
