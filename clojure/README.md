# Ratio

Ratio is a small scientific calculator with an editable expression, an optional prefix view and a scrollable tape. The two rows of scientific keys keep inverse functions visible alongside their forward functions. The input, prefix and answer use a monospaced font so parentheses and changes of place value are easy to follow. The violet button shows the active angle mode.

## Build and launch

Tested on Arch Linux x86-64 with OpenJDK 27.0.1.1, Clojure CLI 1.12.8.1686, Clojure 1.12.8, Seesaw 1.5.0 and UnZip 6.0. Use a full graphical JDK with Swing, the Clojure CLI, Bash, coreutils, sed and unzip. The GUI needs a graphical session with X11 or XWayland and fonts covering the math symbols.

From the repository root, run

```bash
./clojure/build.sh
./clojure/bin/calc-gui
```

The directory also works independently with `./build.sh` and `./bin/calc-gui`. The initial build downloads dependencies from Maven Central and Clojars into `.m2/` within the project. Keep that directory alongside `bin/` for offline launches. Build and CLI caches stay local. Rebuild after changing the source.

Seesaw 1.5.0 references the removed Java Applet class in its window lookup. For compatibility with Java 27, the build excludes that single branch in a temporary source overlay under `.cache/` before compiling. The dependency JAR stays intact.

## Calculate and revise

1. Type `(2+3)*4` and press Enter. The answer is 20 and the prefix view reads `(* (+ 2 3) 4)`.
2. Click the first tape entry. Replace the 3 with 8 and press Enter. The tape now shows 20 and 40. Click the earlier entry to see its original expression and prefix again.
3. Choose DEG and enter `sin(30)+1/4` for 0.75. In RAD, try `cos(pi)` for −1. The angle setting controls inputs to sine, cosine and tangent and outputs from their inverses. Switching modes leaves past answers intact.

| Control | Behavior |
| --- | --- |
| Enter or = button | Calculate and append a successful result |
| Digits, decimal point, `e` or `E` | Type numbers such as `-.25` or `1e-3`. A new digit after a result starts fresh. |
| `+`, `-`, `*`, `/`, `^`, `!` | Apply arithmetic, power or factorial. An operator after a result continues with `Ans`. The symbols − × ÷ also work. |
| Backspace, Delete, arrows, Shift, Ctrl+A/X/C/V | Use standard Swing text editing and clipboard operations |
| Esc or C button | Clear the draft and restore the latest answer binding |
| Ctrl+W | Close while editing |
| Tab, Space | Navigate controls and activate buttons |
| Tape click or Enter on a selected row | Restore the input, angle mode and original meaning of `Ans` for editing |
| Prefix | Show or hide a read-only rendering of the current valid syntax tree |

Names are case insensitive. Use `pi` or π, `e`, and `Ans` (initially zero). Functions include `square`, `sqrt`, `inv`, `fact`, `ln`, `log10` (also `log`), `exp`, `sin`, `cos`, `tan`, `asin`, `acos` and `atan`. Use parentheses and explicit multiplication. A function button wraps selected text or a just-committed answer. Otherwise it starts a call such as `sqrt(`. Finish the argument and type `)`. Factorial is also a postfix operator. Powers group rightward and bind more tightly than unary signs, so `-2^2` gives −4.

## Precision and limits

- The parser accepts up to 256 characters and 32 recursive expression levels. It constructs data directly from the supported tokens. It never invokes a Clojure reader or evaluator on input.
- Integers, fractions, square and basic rational arithmetic can stay exact. Each side of a reduced ratio is limited to 1,024 bits. All results must fit the finite range of a double, roughly ±1.798 × 10³⁰⁸. Factorial accepts integers from 0 through 170.
- Decimal literals, scientific notation, powers and transcendental functions use binary64. Floating-point roundoff can leave small residuals. Tangent rejects angles whose absolute cosine is at most the larger of 10⁻¹⁴ and two units in the last place of the radian angle. This is conservative for large arguments.
- Exact answers up to 16 characters display in full. Other answers use 12 significant digits with ties to even and scientific notation outside exponents −5 through 11. `Ans` retains the working value. A failed evaluation leaves the input editable and preserves the last answer.
- The tape lasts for one session. Each entry holds its input, prefix, mode, prior answer and result in an immutable map. A pure transition updates one atom on Swing's event thread. Its watch renders state without evaluating again.

## Tests

From the built project directory, run the engine and model tests with

```bash
CLJ_CONFIG="$PWD/.cache/config" clojure -Srepro -M:test
```

The GUI tests check Swing actions, recovery, recall, glyph availability and label sizing at launch and at the 748 × 492 minimum. They use a private Xvfb display. Install Xvfb with xvfb-run, xauth and xdpyinfo to run them.

```bash
(
  set -eu
  unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET XAUTHORITY DBUS_SESSION_BUS_ADDRESS
  XDG_RUNTIME_DIR=$(mktemp -d)
  export XDG_RUNTIME_DIR XDG_SESSION_TYPE=x11
  trap 'rmdir "$XDG_RUNTIME_DIR"' EXIT
  xvfb-run -a -s '-screen 0 1280x960x24 -nolisten tcp' bash -ec '
    [[ "$DISPLAY" =~ ^:[0-9]+$ ]]
    xdpyinfo -display "$DISPLAY" >/dev/null
    exec java -cp "test:$(cat bin/classpath)" clojure.main -m tape.ui-test
  '
)
```

The packaged launcher was also exercised with xdotool 4.20260303.1 on Xvfb 26.1.0.

## References

Clojure atoms and persistent data structures

https://clojure.org/reference/atoms

https://clojure.org/reference/data_structures

Seesaw source and API

https://github.com/clj-commons/seesaw

https://cljdoc.org/d/seesaw/seesaw/1.5.0/api/seesaw.core
