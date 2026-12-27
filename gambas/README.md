# Meridian

Meridian is an immediate-execution scientific calculator for the Arch Linux x86-64 desktop. Its Gambas form pairs a framed, two-line readout with a paper-colored receipt tape. The left bank keeps inverse functions directly below their trigonometric partners. Warm keys correct entries, teal keys apply operations, and a brighter equals key is the Qt default button. The angle selection stays visible beside the expression.

The form uses native Qt 6 controls with Gambas event groups. Each key carries a `Tag` which the shared click handler reads through `Last`. The form hierarchy sets tab order. The tape is a Gambas `ListBox` with a parallel array of full-precision answers. A separate module handles entry and arithmetic without a dependency on Qt.

## Build and run

From the museum root on a graphical desktop, run

```sh
./gambas/build.sh
./gambas/bin/calc-gui
```

In a standalone copy, use `./build.sh` and `./bin/calc-gui`. The build stages only the form, class, module and project metadata in a temporary directory. It runs `gbc3` with one job and packages the result with `gba3`. The executable needs the installed Gambas runtime and components. There are no dependency downloads during build, launch or tests.

### Arch packages used

| Purpose | Packages and tested versions |
| --- | --- |
| Build | `bash` 5.3.20-1, `coreutils` 9.12-3, `gambas3-dev-tools` 3.22.2-3 |
| Run | `gambas3-runtime`, `gambas3-gb-image`, `gambas3-gb-qt6`, `gambas3-gb-form` all 3.22.2-3, `qt6-base` 6.12.1-2, `ttf-dejavu` 2.37+18+g9b5d1b2f-8 |
| GUI test | `xorg-server-xvfb` 26.1.0-4, `xdotool` 4.20260303.1-1, `dbus` 1.16.6-1, `sed` 4.10-2 |

## Controls

| Keyboard | Action |
| --- | --- |
| 0–9, period or comma | Enter a number. Ignore extra decimal points. |
| `+`, `-`, `*`, `/`, `^` | Add, subtract, multiply, divide or raise to a power. |
| Enter or `=` | Evaluate. Repeating equals leaves the answer unchanged. |
| F9 | Change the sign of a nonzero number. |
| Backspace | Remove a digit or point during entry. |
| Delete (CE) | Clear the entry and keep the pending operation. |
| Escape (AC) | Clear entry and operation. The tape and angle mode survive. |
| Tab, Shift+Tab, Space | Move focus forward or backward and press a focused button. |

For **8 + 9 CE 2 =**, the display reads **10**. Double-click that tape row and press **x²** for **100**. A recalled answer replaces the entry, so it can also supply a pending right operand. The tape holds the latest 100 successful operations, newest first, until cleared or closed.

Operations run left to right. **2 + 3 × 4 =** gives **20** because pressing × first calculates 2 + 3. Another operator before entering a right operand replaces the pending one. Equals waits for a right operand. After a result, an operator continues from it and a digit begins a new number.

Use the dedicated keys for powers, roots, reciprocal, factorial, constants, logs and trigonometry. Unary keys act on the displayed number. **DEG** starts selected. It takes degrees as input to sin, cos and tan and returns degrees from the inverse functions. **RAD** uses radians in both directions. Changing modes leaves the displayed number intact.

## Limits and correction

- Entries accept 15 digits including a leading zero. Gambas `Float` retains binary double precision. Results use `CStr` with up to about 15 significant digits and scientific notation. Rounding affects only the displayed text.
- Nonzero result magnitudes must be between 1e−100 and 1e100 inclusive. Factorial accepts integers from 0 through 69. Negative bases require integral exponents. Zero needs a positive exponent.
- Trigonometric input is limited to one million radians or its degree equivalent. Values within 4e−16 relative tolerance of an exact quarter turn use quadrant values. Tangent at odd quarter turns is undefined.
- An error leaves the operands in place. For **8 ÷ 0 =**, press **CE 2 =** to recover **4**. No error enters the tape. The calculator has no expression parser, complex numbers or persisted history.
- The fixed form scales in Gambas desktop units. At the tested scale it needs a 910 × 497 client area plus window decorations.

## Verification

```sh
./gambas/tests/test.sh
./gambas/build.sh
./gambas/tests/gui.sh
```

The headless runner compiles the production engine with a Gambas test module in a temporary project. The GUI check starts a private Xvfb display, verifies its geometry and runs the executable on a private session bus with the X11 backend. It targets the form by window ID, checks its geometry and reads the mode, result and errors from the window title.

Both the repository and an isolated source copy passed 56 engine checks and the GUI sequence, including focus navigation, CE, recall, square, angle selection, division error correction and Close. Qt font measurements at the tested scale gave 477 pixels for a signed scientific result in a 539-pixel field and 368 pixels for a long binary expression in a 483-pixel field.

Gambas documentation used for form events and control behavior

https://gambaswiki.org/wiki/comp/gb.qt4/form

https://gambaswiki.org/wiki/comp/gb.gui/listbox

https://gambaswiki.org/wiki/howto/changetaborder

The shared GUI documentation includes older component names. The project uses `gb.qt6` and `gb.form`, checked against the installed 3.22.2 component metadata and runtime.
