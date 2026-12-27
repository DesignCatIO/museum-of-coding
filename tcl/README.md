# Tangent TK-86

A small scientific calculator for Tcl/Tk 8.6 on Arch Linux x86-64. The classic wish controls give it the feel of a desktop accessory. A raised keypad surrounds a pale numeric block, with arithmetic operators in a dark column and direct keys for all six trigonometric functions. The grooved radio group keeps the angle mode in view. A sunken readout uses the Tk fixed-width font so the digits stay aligned under the pending operation.

## Build and run

Run these commands from the repository root on a graphical desktop with X11 or XWayland.

```sh
./tcl/build.sh
./tcl/bin/calc-gui
```

The script runs the engine tests before installing the two runtime files in `tcl/bin/`. Keep `engine.tcl` beside `calc-gui` if you move them. The project needs no sibling directories. From inside the standalone project use `./build.sh` and `./bin/calc-gui`.

The build downloads nothing. Use a POSIX shell and these Arch packages.

| Use | Tested packages and versions |
| --- | --- |
| Build and runtime | tcl 8.6.16-1 with tclsh8.6 and tcltest 2.5.9, tk 8.6.16-1 with wish8.6, coreutils 9.12-3 |
| Additional GUI test tools | xorg-server-xvfb 26.1.0-4 with xvfb-run --auto-display, xorg-xauth 1.1.5-1, util-linux 2.42.4-1, xdotool 4.20260303.1-1 |

## Using the keypad

| Key | Action |
| --- | --- |
| 0–9 and period | Enter digits and one decimal point. The numeric keypad works with Num Lock on. |
| +, -, *, /, ^ | Add, subtract, multiply, divide or raise to a power. |
| Enter, keypad Enter or = | Evaluate once. Further equals presses do nothing until another operation. |
| F9 and ! | Change sign or take the factorial. Enter the magnitude before changing sign. |
| Backspace | Remove the last typed character. On a calculated result this clears the entry. |
| Delete and Escape | Clear the entry (CE) or reset the calculation (AC). |
| Tab, Shift+Tab and Space | Move between controls and activate the focused control. |

Try `2 + 3 × 4 =`. Pressing × finishes the addition, so the upper line shows `5 ×`. The answer is 20. A second operator before the next entry replaces the pending one. Equals waits for a right operand. After a result, an operator continues and a digit starts over.

Scientific keys act immediately on the displayed value. For example, key `3 0` then click **sin** in DEG to get 0.5. Click **asin** to get 30 again. In RAD, click **π** then **cos** to get −1. DEG and RAD determine the inputs of sin, cos and tan, and the outputs of asin, acos and atan. Changing mode leaves the current number unchanged. **log** is base 10, **ln** is natural log and **eˣ** is the natural exponential.

**MS** stores one number, **MR** recalls it and **MC** clears it. An M appears in the readout while memory is occupied. Open **Memory…** and double-click the value to recall it. Close or Escape dismisses the panel. Memory and angle mode survive AC and panel closure. Quitting the calculator discards both.

## Precision and errors

Enter up to 15 digits including the leading zero. Computation and memory use Tcl doubles. Calculated values display up to 12 significant digits, switching to scientific notation for very large or small results. Further calculations use the full stored value. Floating-point arithmetic can leave small residuals near zero and very small results may underflow to zero.

Factorial accepts integers from 0 through 170. Powers require a positive exponent for zero and an integer exponent for a negative base. Direct trigonometric inputs in RAD are limited to an absolute value of 10¹². Tangent rejects angles near an odd quarter-turn when the absolute cosine is below 10⁻¹⁴ plus 5 × 10⁻¹⁶ times the absolute angle in radians, after reducing degree inputs modulo 360.

Red text indicates a failed operation. The number shown is the retained input. For example, after `8 ÷ 0 =`, press CE, 2 and = to get 4. The pending division remains available during correction.

## Checks

```sh
tclsh8.6 tcl/tests/engine.test
./tcl/build.sh
./tcl/tests/gui.sh
```

The GUI test starts the packaged application under its own Xvfb server with a temporary home and runtime directory. It verifies the process ID, measures widget sizes and focus, counts callbacks and exercises keyboard and pointer paths, including memory recall, angle changes and error recovery. The minimum size follows Tk font metrics. It measured 410 × 450 pixels with the tested Xvfb defaults.

## Tcl and Tk references

https://tkdocs.com/tutorial/grid.html

https://www.tcl-lang.org/man/tcl8.6/TclCmd/expr.htm
