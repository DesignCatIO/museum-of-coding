# Tangent

Tangent is a C17 scientific calculator for a GTK 4 desktop. The entry stays editable above a larger selectable answer. A dim expression and a live preview keep both sides of a calculation visible while you work. The header bar holds the last five calculations. The scientific drawer adds four rows while leaving the angle switch and entry in place. Inverse functions have their own keys.

The window sizes itself to the keypad. GTK supplies the theme, icons, focus indicators and suggested action for **=**. With the tested Adwaita settings the window measured 374 × 528 pixels, or 374 × 706 with the drawer open. Larger fonts can increase these dimensions. A desktop with enough vertical space for the expanded keypad is required.

## Build and launch

From the repository root on Arch Linux x86-64, run

```sh
./c/build.sh
./c/bin/calc-gui
```

In a standalone copy of this directory, use `./build.sh` and `./bin/calc-gui`. The build uses the script's own directory and prints the executable's absolute path on success. It downloads nothing. The application needs a graphical session and the shared GTK runtime.

| Purpose | Arch packages and versions tested |
| --- | --- |
| Build | gcc 16.2.1, pkgconf 3.0.11, glibc 2.44, a POSIX shell and coreutils |
| Desktop | gtk4 4.24.2, glib2 2.90.2, adwaita-icon-theme 51.0 |
| Private GUI test | xorg-server-xvfb 26.1.0, xorg-xauth 1.1.5, dbus 1.16.6 |
| Additional interactive verification | xdotool 4.20260303.1 |

GTK 4.24 or later is required for the editable input interceptor. The GTK package supplies its headers and pkg-config metadata. The normal Arch repositories provide all dependencies. No external application services or separate assets are needed.

## Calculate

Type `2*(3+4)`, press Alt+S while editing, then press Enter. The preview **≈ 14** becomes **= 14**. Open history in the header bar, choose the expression, replace `4` with `5` and press Enter for **16**. Type `/3` to continue from 16. A new digit after the next Enter starts over.

| Control | Effect |
| --- | --- |
| Digits, decimal point, parentheses | Edit at the caret. Scientific notation accepts `1e-3` and `2E+5`. |
| `+`, `-`, `*`, `/`, `^`, `!` | Add, subtract, multiply, divide, exponentiate, factorial. The printed symbols `−`, `×`, `÷` also work. |
| Enter in the entry, or `=` | Commit the answer to history and `Ans`. Repeated Enter leaves it unchanged. |
| Backspace, Delete, arrows, Ctrl+A, Ctrl+C, Ctrl+V | Standard GTK editing. The entry's right-hand icon also deletes the selection or previous character. Select the result to copy it. |
| Escape or **C** | Clear the expression and keep history and `Ans`. |
| Alt+S or **Scientific** | Show or hide functions without resetting the caret, text or angle. |
| Tab, Shift+Tab, Space | Move focus and activate a focused button. |
| Ctrl+W | Close the window. |

The drawer inserts function names with an opening parenthesis. Supply the argument and closing parenthesis. **x²** inserts `^2`, **xʸ** inserts `^`, and **x!** appends `!`. Names are case-insensitive.

- Use `pi` or `π`, `e`, and `Ans` for constants and the last committed answer. Use explicit multiplication, for example `2*pi`.
- Use `sqrt(x)`, `square(x)`, `inv(x)`, `fact(x)`, `ln(x)`, `log10(x)` or `log(x)`, and `exp(x)`. The names `log10` and `log` both use base 10.
- **DEG** starts in degrees. **RAD** uses radians. The mode affects inputs to `sin`, `cos`, `tan` and outputs from `asin`, `acos`, `atan`. In DEG, `asin(sin(30))` gives 30. In RAD, `cos(pi)` gives −1.
- Switching modes updates an in-progress preview and leaves a committed result intact. History restores the expression and angle for editing. An `Ans` in a recalled expression uses the current last answer. Closing the window discards history.
- After a successful calculation, an operator at the end continues from `Ans`. Typing a new number there starts a fresh calculation. Edit an earlier position or select text to change the existing expression.
- An ellipsis means the expression cannot yet be evaluated. Enter shows the error and leaves the input editable. Errors and previews never replace `Ans`.

## Arithmetic and limits

A bounded recursive-descent parser handles expressions up to 512 UTF-8 bytes and 48 nested calls, groups, signs or powers along one path. Factorial binds most tightly. Powers associate to the right and bind more tightly than prefix signs, so `-2^2` gives −4 and `2^3^2` gives 512. Factorials accept integers from 0 through 170. Zero to a nonpositive power is rejected.

The calculator uses real binary64 doubles and libm. It retains the unrounded answer but displays up to 12 significant decimal digits, using scientific notation when appropriate. The decimal separator is always a point. Negative zero displays as 0. Overflow, subnormal inputs and results, and detected underflow are errors. Very small differences can still round to zero. Results near a singularity may lose precision. Direct trig functions accept up to one billion quarter-turns in magnitude and treat angles within twice machine epsilon times the absolute input of an axis as on that axis. Tangent rejects odd quarter-turns.

## Tests

```sh
./c/test.sh
./c/test.sh --gui
GTK_THEME=Adwaita:dark ./c/test.sh --gui
```

The first command builds and runs the parser and answer-state tests. The GUI option also runs the production window and signal handlers under a private Xvfb display with a temporary profile. It checks caret preservation, angle state, history recall, editing, continuation, division-by-zero recovery and clean shutdown. The tests create no screenshots.

## GTK references

https://docs.gtk.org/gtk4/getting_started.html

https://docs.gtk.org/gtk4/signal.Entry.activate.html

https://docs.gtk.org/gtk4/class.Revealer.html

https://docs.gtk.org/gtk4/method.Editable.set_input_interceptor.html

https://developer.gnome.org/hig/patterns/containers/header-bars.html
