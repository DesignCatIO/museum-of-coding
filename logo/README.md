# Turtle Protractor

A scientific calculator drawn in Berkeley Logo. The turtle sits on the radius of a unit circle. Its heading shows the angle, while the amber horizontal and mint vertical lines show cosine and sine. The same colors identify the signed components below the circle. The numerical display stays separate so the accuracy of a drawing never limits the calculation.

## Build and run

Target platform is Arch Linux x86-64 with a graphical session. The build needs Bash, coreutils and the **wxWidgets GUI** build of Berkeley Logo with its standard library. The tested Arch package versions are `bash 5.3.20-1`, `coreutils 9.12-3`, `ucblogo 6.2.5-5` and `wxwidgets-gtk3 3.4.0-2`. Use the packaged dependencies. There are no project downloads or compilation steps.

From the repository root, run these commands.

```sh
./logo/build.sh
./logo/bin/calc-gui
```

Within a standalone copy of this folder, run `./build.sh` and `./bin/calc-gui`. The build assembles the Logo procedures in `bin/turtle.lg` and writes an executable launcher alongside it. Keep the generated files together. The normal launcher opens Berkeley Logo directly on your graphical desktop.

Keep the window at least **820 × 430** at the tested default GTK scale. The canvas uses a fixed layout centered in the Berkeley Logo frame. A larger window gives more margin. Unusual font settings, display scaling or taller menus may require enlarging the window.

## Try a turn

Enter `90` in **DEG**, click **TURN**, then **sin**. The turtle points straight up and the result is 1. Press **AC**, select **RAD**, then click **pi**, **/**, **2**, **=**, **sin**. The turtle points up again. Try **DEG**, **AC**, **30**, **sin** for a diagonal radius and a result of 0.5.

- TURN projects the current entry without changing it. Trig keys project their input. Inverse trig keys project their result.
- DEG and RAD set the units for the next trig calculation and the angle caption. Switching modes preserves the entry and physical direction. The engraved cardinal labels always mark degrees measured counterclockwise from the right.
- AC resets the dial and calculation and keeps the selected mode. CE clears just the entry. After `9 / 0 =`, press CE, 3 and Enter to get 3. An error leaves the operands available and displays the diagnostic above the retained entry.
- Operations execute immediately. `2 + 3 * 4 =` yields 20. The upper line shows any pending operator. A second operator before a right operand replaces the first. Equals with a missing right operand recalls the left value and cancels the operator. Further presses of equals leave the result unchanged. Digits start a fresh entry after a result. An operator continues from that result.

## Controls

Click a key or use the keyboard while the Berkeley Logo window has focus. The last key has an amber outline. The active mode has a mint fill.

| Keyboard | Action |
| --- | --- |
| 0–9, period | Enter a number |
| +, -, *, /, ^ | Add, subtract, multiply, divide, raise to a power |
| Enter, = | Evaluate |
| N | Change sign |
| Backspace | DEL on the canvas deletes one digit while typing, or clears a result |
| Delete | CE |
| Escape, C | AC |
| D, R | Select DEG or RAD |
| T, S, P | TURN, sine, pi |
| Q | Close |

All scientific functions have their own keys. **asin**, **acos** and **atan** are the principal inverses. **ln** and **log** use bases e and 10 respectively. **e^x** is exponential and **e** inserts the constant. **x^2**, **sqrt**, **1/x** and **n!** act on the current number. **x^y** takes a second operand.

## Numbers and limits

The entry buffer allows 16 characters including the point and a leading sign entered before the digits. Extra decimal points are ignored. Berkeley Logo retains its native arithmetic precision between calculations. The display uses 12 significant digits with scientific notation as needed. The projection labels use four decimal places.

- Supported nonzero result magnitudes are 1e-99 through 1e99. Operations beyond that interval report underflow or overflow. Factorials accept integers from 0 through 69.
- The real domain excludes division by zero, negative square roots, nonpositive logarithms, inverse sine or cosine outside [-1, 1], zero to nonpositive powers and negative bases with fractional exponents.
- The dial accepts at most 100 turns in either direction. Inputs within 1e-11 degrees of a quarter-turn snap to that axis, including zero. This makes tangent at odd quarter-turns an error even after converting from radians.

## Tests

The scripts require Arch packages `xorg-server-xvfb 26.1.0-4`, `xorg-xauth 1.1.5-1`, `grep 3.12-2`, `sed 4.10-2`, `diffutils 3.12-2` and `xdotool 4.20260303.1-1` in addition to the build prerequisites.

```sh
./logo/build.sh
./logo/test.sh
./logo/test-gui.sh
```

Both scripts use disposable home directories, remove inherited display variables and force GTK onto a private Xvfb server. The first runs 55 checks against the production engine. The second starts the packaged launcher with a Logo observer, focuses the window by process ID, holds the 5 key with the mouse, tests both quarter-turns, corrects a division error and quits by keyboard. It compares the values, mode, angle, actual turtle heading and diagnostics after every action. It performs no image capture. No screenshot preview is included.

## Implementation notes

The callback queues CLICKPOS once on each left-button press. The loop reads keyboard characters with KEYP and READCHAR, drains queued clicks and pauses with WAIT. Both routes use the same explicit action dispatcher. The drawn controls and hit tests share one geometry table in centered Logo coordinates. The turtle turns to 90 minus the mathematical angle because Logo headings run clockwise from north.

The Berkeley Logo manual describes the graphics and arithmetic primitives at https://people.eecs.berkeley.edu/~bh/downloads/ucblogo.pdf

The wxWidgets drawing implementation is available at https://github.com/jrincayc/ucblogo-code/blob/master/wxTurtleGraphics.cpp
