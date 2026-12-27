# Metal desk calculator

A Java Swing scientific calculator with an editable expression, a separate result
and a session tape. Metal supplies the window frame, etched groups, radio buttons,
focus rings and pressed states. The recessed bank puts each inverse directly
below its trig function. Light number keys, blue operators and a dark default
Equals button distinguish the three most common actions.

## Build and run

Use an x86-64 Linux desktop with X11 or XWayland, a full JDK with
`java.desktop`, `java`, `javac` and `jar` on PATH, a POSIX shell and GNU coreutils.
The build targets Java 17 with `--release 17`. It uses only `java.base` and
`java.desktop` and downloads nothing.

From the repository root, run

```sh
./java/build.sh
./java/bin/calc-gui
```

The build prints the absolute launcher path. The launcher finds `desk.jar`
beside itself, so you can move the entire `bin` directory. For a standalone
copy of this project, use `./build.sh` and `./bin/calc-gui` inside it.

## Try it

1. Start in **DEG**. Type `sin(30)` and press Enter. The first tape row shows 0.5.
2. Select just `30`, type `90` and press Enter once. A second row appears with 1.
3. Switch to **RAD** and double-click the older row. The calculator restores
   `sin(30)`, its result and DEG. Recall leaves the tape and `Ans` unchanged.
4. Try `sqrt(3^2+4^2)×sin(30)` for 2.5. Then type `*4` and press Enter for 10.

## Controls

| Key or action | Effect |
| --- | --- |
| Digits, decimal point, parentheses | Edit at the caret or replace selected text |
| `+`, `-`, `*`, `/`, `^`, `!` | Add, subtract, multiply, divide, raise to a power or take a factorial |
| Enter or `=` | Evaluate and add a successful result to the tape |
| Backspace, Delete, arrows, Home, End, Shift | Use the normal Swing editor commands |
| Ctrl+A, Ctrl+X, Ctrl+C, Ctrl+V | Select all, cut, copy, paste |
| Esc or Clear | Clear the expression and readout while keeping the tape and answer |
| Ctrl+D or Ctrl+R | Choose degrees or radians for the next evaluation |
| Tab, Shift+Tab, Space | Traverse controls and activate a focused button |
| Double-click a row or press Enter on a selected row | Recall the expression, result and angle |
| Alt+F, Alt+E, Alt+A, Alt+T | Open File, Edit, Angle or Tape |
| Ctrl+Q | Close the calculator |

After a result, an operator at the end continues from the unrounded `Ans`.
A digit starts fresh. Select text or move the caret inside the expression to
edit it. Failed evaluations preserve the expression and answer. Edit the
indicated position and try again.

A scientific function button wraps selected text or inserts its name and an
opening parenthesis. Supply the operand and closing parenthesis. The factorial
key appends `!` to the operand. Function names are case insensitive.

- Use `sqr`, `sqrt`, `inv`, `fact`, `ln`, `log10` (also `log`) and `exp`.
- Use `sin`, `cos` and `tan` with the selected angle unit.
  `asin`, `acos` and `atan` return angles in that same unit.
- Constants are `pi` or `π`, `e`, and `Ans` (initially zero). Re-evaluating
  recalled text that contains `Ans` uses the current answer.
- Multiplication is explicit. Signed decimals and exponents such as `-1.5e-3`
  work. Factorial binds before powers, powers associate right and unary signs
  bind after powers. Thus `-2^2` gives −4 and `2^3^2` gives 512.

## Limits

The parser accepts 512 UTF-16 code units and 64 nested groups, calls, signs or
powers. The tape holds the latest 100 successful calculations until you close
the window or clear it. Long tape entries can be abbreviated. Recall brings the
full text back into the horizontally scrolling editor.

Arithmetic uses Java binary64 doubles. The readout rounds the decimal
representation to 14 significant digits with ties to even. Exponents below
−6 or at least 14 use scientific notation. Calculations retain the double,
including its usual rounding error. Underflow can give zero. Domain errors,
overflow, division by zero and zero raised to a nonpositive power fail.
Factorials accept whole numbers from 0 through 170. Direct trig functions
accept magnitudes up to 10¹² in the chosen unit. At odd quarter-turns,
cosine is zero and tangent is undefined. In radians the check allows one unit
in the last place of the input for rounding in multiples of π.

## Tests

```sh
./java/test.sh
./java/test.sh --gui
```

Both commands rebuild and run Java assertions against the packaged engine and
session. The second also requires Xvfb. It starts a private display, uses AWT
Robot for clicks and keys, and checks Swing component sizes, focus, selection,
clipboard, single-entry submission, recall and error recovery.

Tested on Arch Linux x86-64 with OpenJDK 27.0.1.1, Xvfb 26.1.0 and
xdotool 4.20260303.1. The packaged launcher also passed a separate xdotool
exercise from the repository root and an isolated copy. The initial and minimum
window measured 735 × 494 pixels in that environment.

## Swing references

https://docs.oracle.com/javase/tutorial/uiswing/lookandfeel/plaf.html

https://docs.oracle.com/javase/tutorial/uiswing/misc/action.html

https://docs.oracle.com/javase/tutorial/uiswing/misc/keybinding.html
