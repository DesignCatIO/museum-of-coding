# Typed worksheet

The active line uses a large monospaced `scala>` prompt. Each successful expression
gets a numbered result like `res0`, so two revisions stay easy to compare. The
scientific keys keep inverse functions in sight. A native Swing text field handles
selection and horizontal scrolling, and a scrolling list keeps the results aligned
on the right. The worksheet lives in memory until the window closes.

## Build and run

On Arch Linux x86-64 use Bash, coreutils, a full graphical OpenJDK with
`java` and `javac`, an sbt launcher, and a desktop with X11 or XWayland and
Unicode fonts. The tested packages were bash 5.3.20, coreutils 9.12,
jdk-openjdk 27.0.1.1.u4, sbt 2.1.2 and ttf-dejavu 2.37.

From the repository root run

```sh
./scala/build.sh
./scala/bin/calc-gui
```

In a standalone copy of this directory use `./build.sh` and `./bin/calc-gui`.
The build pins sbt 1.12.15, Scala 2.13.18 and scala-swing 3.0.0. On a cold build,
sbt downloads its components, compiler, libraries and transitive dependencies from
https://repo.maven.apache.org/maven2/
into the local `.build/` cache. Set `WORKSHEET_CACHE` to reuse a different
dedicated cache. The build runs the sbt `test` target, stages the application and
runtime jars in `bin/lib/`, and prints the launcher path on success. Keep the
whole `bin/` directory together. Launch needs only Bash, coreutils, a graphical
Java runtime and the desktop. It runs offline without sbt.

## Enter and revise calculations

Type `9^0.5` and press Enter to get **3**. Select the row, press Enter to focus
the expression, replace the 9 with 16 and press Enter again. The list now has
**3** and **4**. A revision restores the selected row's angle mode and the value
of `Ans` available when that row was created. Clear returns to a fresh line with
the most recent successful result as `Ans`.

| Control | Action |
| --- | --- |
| Digits, decimal point, parentheses, `+ - * / ^ !` | Edit the expression. Use explicit multiplication, e.g. `2*pi`. |
| Enter or = button | Evaluate once. A digit then starts fresh and an operator continues with full-precision `Ans`. |
| Backspace, Delete, arrows, Home, End | Correct the active line with standard Swing editing. |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select all, copy, cut or paste. |
| Ctrl+Z or Undo | Undo one edit to this entry. A committed result starts a new undo boundary. |
| Esc or Clear | Clear just the active entry. |
| F6, Up/Down, Enter | Visit the last result, select a revision and focus its expression. |
| Tab, Shift+Tab, Space | Move between controls and activate a focused button. |

Names are case insensitive. Use `pi` or π, `e`, `Ans`, signed decimals and scientific
notation such as `1e-3`. Powers associate to the right and bind above unary
minus. Factorial binds above powers. Function buttons wrap selected text or
a completed line, or start a call that you close with `)`. For a committed
result they use `Ans`. Type calls such as `sqrt(sq(3)+sq(4))` directly.

- `sq` or `square`, `sqrt`, `inv`, `negate`, `fact` or postfix `!`
- `ln`, `log10` or `log` for base 10, and `exp`
- `sin`, `cos`, `tan`, `asin`, `acos`, `atan`

DEG is the initial mode. It uses degrees for trig inputs and inverse outputs.
Select RAD for radians in both directions. Switching modes leaves earlier rows
unchanged. A failed evaluation leaves the editable text and last good result
in place. Correct the expression and submit again.

## Numeric limits

A bounded parser constructs a sealed expression tree, and the evaluator returns
either a typed failure or a binary64 value. Expressions allow 256 characters
and 40 nested parser calls. Results display up to 14 significant digits with
half-up decimal rounding and scientific notation for very large or small values.
Calculations retain the unrounded value. Binary rounding, cancellation and
arithmetic underflow to zero can occur. Factorials accept integers from 0 to 170.
Angles for direct trig are limited to magnitude 10^12 in the selected unit.
Tangent rejects odd quarter-turns, including values within one unit in the last
place in radians. Zero to a nonpositive power, division by zero, non-real results
and overflow are rejected.

## Tests

```sh
./scala/build.sh
./scala/test-gui.sh
```

The build's `test` target runs the production engine and immutable worksheet
checks without opening a window. The GUI script also needs xorg-server-xvfb
26.1.0, xorg-xauth 1.1.5, xorg-xdpyinfo 1.4.0, dbus 1.16.6 and util-linux
2.42.4 (tested versions). It starts an authenticated private Xvfb, verifies
readiness and runs the packaged launcher with a private D-Bus session and
a test-only Java agent written in Scala. Robot drives clicks and keystrokes.
The tests inspect Swing focus, labels, geometry and worksheet values in memory.

Both test suites passed from the repository root and a separate source-only
copy using the downloaded dependency cache. GUI checks passed at 548 × 706 and
the 500 × 620 minimum, including revision, one-step undo, single submission,
division error recovery, angle switching, list navigation and close.

## References

https://github.com/scala/scala-swing

https://repo.maven.apache.org/maven2/org/scala-lang/modules/scala-swing_2.13/3.0.0/scala-swing_2.13-3.0.0-sources.jar

https://docs.scala-lang.org/overviews/jdk-compatibility/overview.html
