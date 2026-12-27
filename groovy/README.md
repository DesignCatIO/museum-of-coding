# Ledger 39

Ledger 39 is a desktop adding machine built with Groovy and SwingBuilder. The
etched Metal panels separate the accumulator, science keys, entry pad and
paper roll. A large monospaced readout sits above the keys. The red Total
key prints the result. On the narrow paper roll, every decimal
point sits in the same column so you can scan the operands and totals.

## Build and run

Tested on Arch Linux x86-64 with these installed packages.

- `groovy 6.0.0-1`, including `groovyc` and `groovy-swing`
- `jdk-openjdk 27.0.1.1.u4-1` with desktop Swing and AWT
- `bash 5.3.20-1`, `coreutils 9.12-3`
- X11 or an XWayland display, with `fontconfig` and `ttf-dejavu` for fonts

No dependency downloads occur. The build and launcher look for Groovy jars
in `/usr/share/groovy/lib`. If using a separate distribution, set
`GROOVY_HOME` and keep its compiler on `PATH`.

From the repository root, build and launch with

```sh
./groovy/build.sh
./groovy/bin/calc-gui
```

For a standalone copy, run `./build.sh` and `./bin/calc-gui` inside the
project. Keep `bin/classes` beside the launcher. The window's packed size is
its minimum, measured at 727 × 607 pixels in the private test display.

## Working the machine

Press **2 + 3 × 4 Total**. The machine posts 5 when you press ×, then 20
when you press Total. Operators run from left to right. A second operator
before a new entry replaces the pending one. If you press Total immediately
after an operator, it uses the displayed number again as the right operand.

Try **10 + 2 Total Total Total**. Three receipts show 12, 14 and 16. Each
successful binary Total remembers the operator and right operand at working
precision. The line above the display shows what the next Total will do.
A digit or point after Total starts a new number. An operator continues from
the result. Any calculation command other than Total clears the repeat pair,
including Backspace, sign change, a constant, a unary function, CE and AC.
An error also cancels repeat. Switching angles, toggling Shift and clearing
paper leave repeat intact. Total without a pending or remembered operator
simply finishes the current entry.

The paper stores the last 100 successful binary operations of the session,
including intermediate totals. Select text and use Ctrl+C to copy it.
**Clear tape** removes only receipts. **CE** replaces the current operand
with zero and keeps the pending operation. **AC** resets the calculation.
Both keep paper, angle mode and Shift.

### Keys

| Keyboard | Action |
| --- | --- |
| 0–9 and . | Enter a number |
| + - * / ^ | Add, subtract, multiply, divide, raise to a power |
| Enter or = | Total or repeat |
| Backspace | Remove the last digit or point of an entry being typed |
| Delete / Esc | CE / AC |
| F9 | Change the sign of a nonzero entry |
| p / e / ! | π / Euler's number / factorial |
| F2 / F3 | Toggle Shift / switch DEG and RAD |
| Tab, Shift+Tab, Space | Move focus forward, backward, activate the focused button |
| Ctrl+Q | Close |

The Functions panel applies **x²**, **√x**, **1/x**, **n!**, **ln**,
**log** (base 10) and **eˣ** to the display. **xʸ** waits for an exponent.
Use **π** or **e** to replace the current number. The angle key starts at
**DEG**. It controls inputs to sin, cos and tan, and outputs of their
inverses. Switching to **RAD** leaves the displayed number unchanged.
Click **Shift** once to show sin⁻¹, cos⁻¹ and tan⁻¹. They stay active until
you toggle Shift again. For example, in DEG press **30 sin**, then
**Shift sin⁻¹** to get 0.5 followed by 30.

### Precision and recovery

- Type up to 15 decimal digits, including the leading zero in a fraction.
  Results use binary64 doubles, up to about 1.798 × 10³⁰⁸ in magnitude.
  Binary rounding can leave small residuals. Very small values can underflow
  to zero.
- Display and paper round the decimal representation to 12 and 8 significant
  digits respectively, with ties to even. Scientific notation begins below
  10⁻⁴ and at 10¹² on screen or 10⁸ on paper. Subsequent calculations use
  the retained double.
- Factorials accept integers from 0 through 170. Real arithmetic excludes
  zero divisors, nonpositive log inputs, invalid roots and powers including
  0⁰, inverse sine or cosine outside [−1, 1], and nonfinite results.
  Trigonometric inputs are limited to magnitude 10¹² in the selected unit.
  Tangent rejects odd quarter-turns within two units of floating-point
  spacing in the quarter-turn count.
- On failure, red text identifies the error. The number and pending operands
  are retained and no receipt is printed. Arithmetic pauses until you make a
  correction. Type a replacement, use Backspace or ±, enter a constant,
  press CE, or start over with AC. For example, after **8 ÷ 0 Total**,
  pressing **2 Total** gives 4.

## Verification

The GUI test additionally uses `xorg-server-xvfb 26.1.0-4`,
`xorg-xauth 1.1.5-1`, `xorg-xdpyinfo 1.4.0-1`, `dbus 1.16.6-1`,
`util-linux 2.42.4-1` and the JDK's `jar`. Run from the repository root
after building.

```sh
groovy -cp groovy/bin/classes groovy/tests/ArithmeticTest.groovy
groovy -cp groovy/bin/classes groovy/tests/RegisterTest.groovy
./groovy/tests/gui.sh
```

The first two scripts assert against production classes. The last builds a
temporary Groovy test agent and starts the packaged launcher with that agent
on an authenticated, readiness-checked Xvfb display with a private home,
runtime directory and session bus. AWT Robot drives clicks and keystrokes.
The test checks focus, labels, bounds, mode changes, repeats, recovery and
close through Swing properties on the event thread. It prints text only.

The build, arithmetic, register and GUI checks passed in the checkout and
in a separate copy containing only this project. The GUI checks verified
three receipts for 12, 14 and 16, plus recovery after division by zero.

SwingBuilder constructs the form on the event dispatch thread. Swing key
bindings activate the same buttons as pointer clicks. The register dispatches
a fixed map of closures. The text on the tape never becomes input.

### API references

https://docs.groovy-lang.org/latest/html/gapi/groovy/swing/SwingBuilder.html

https://docs.oracle.com/javase/tutorial/uiswing/misc/keybinding.html
