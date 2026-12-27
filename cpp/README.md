# Bench · C++ and Qt 6

Bench is a resizable desktop scientific calculator. The dark two-line instrument display keeps the expression editable above the retained result. Narrow scientific keys expose both directions of the trig functions. The wider number pad groups arithmetic in teal and correction keys in amber. Qt supplies the toolbar grip, docking controls, text editing, keyboard focus and status bar. The journal can sit on either side of the keyboard or float on another monitor.

## Build and run

Target platform is Arch Linux x86-64 with a graphical desktop. Install Bash, a C++20 compiler and standard library with floating-point `from_chars` and `to_chars`, CMake 3.20+, Ninja and Qt 6.5+ Widgets and Test. Arch packages and versions used here were `bash` 5.3.20-1, `gcc` 16.2.1+r23+gd564253eb6c8-1, `cmake` 4.5.2-1, `ninja` 1.13.2-3 and `qt6-base` 6.12.1-2. Qt and its platform plugin are loaded from the system. The build downloads nothing.

From the repository root run

```sh
./cpp/build.sh
./cpp/bin/calc-gui
```

The script resolves its own directory and installs the native executable locally. Inside a standalone copy of this directory use `./build.sh` and `./bin/calc-gui`. Generated files live in `build/` and `bin/`.

## Controls

| Input | Effect |
| --- | --- |
| Digits, decimal point, `E` or `e` | Type a decimal or a scientific literal such as `1e-3`. The EE key inserts `E`. |
| `+`, `-`, `*`, `/`, `^`, `!`, `(`, `)` | Arithmetic, power, postfix factorial and grouping. Unicode − × ÷ also work. |
| `pi` or π, `e`, `Ans` | Use a constant or the previous successful answer. |
| `sq`, `sqrt`, `inv`, `fact` | Square, square root, reciprocal or factorial. |
| `ln`, `log10` or `log`, `exp` | Natural logarithm, common logarithm or exponential. |
| `sin`, `cos`, `tan`, `asin`, `acos`, `atan` | Trig and inverse trig. Choose DEG or RAD on the toolbar. |
| Enter or `=` | Calculate once and record the result. |
| Backspace, Delete, arrows, Home, End | Edit the expression in place. Standard Qt selection, clipboard and undo commands work in the editor. |
| Escape or AC | Clear the expression while keeping the answer and history. |
| Ctrl+Shift+E | Toggle engineering notation for the display and journal. |
| Ctrl+Shift+C | Copy the formatted result. Ctrl+C copies selected input. |
| Ctrl+J | Show or hide the journal. Drag its title to float it. |
| Ctrl+Q | Quit. |

Use parentheses for each function argument. Function keys insert the opening parenthesis, so press **sin**, **3**, **0**, **)**, **=** to get `0.5` in DEG. Use explicit multiplication, as in `2*pi`. Powers associate right to left and bind more tightly than a leading sign. For example, `-2^2` gives `-4`.

After a successful calculation a digit starts over and an operator continues with `Ans`. Click the expression or move the caret to edit the previous input. An error leaves the failed expression available for correction. The previous answer survives and becomes visible again when editing resumes.

Try `12345*10` and press Enter. Choose **Engineering** to see `123.45e3`. Toggle it off and type `/10`, then Enter, to get `12345`. Changing notation formats the retained number directly. Changing the angle unit affects subsequent evaluations, including the units returned by inverse trig.

Double-click a journal entry or select it and press Enter to recall its expression, angle and original meaning of `Ans`. Press Enter in the editor to run it again. Escape leaves recall mode. **Clear history** empties the journal independently of the retained answer. Entries last only for the current session.

## Limits and tests

The parser accepts up to 512 bytes of normalized input and 64 nested levels including unary signs and powers. Calculations use real binary64 values. The display rounds to 12 significant digits, suppresses trailing zeros and uses scientific notation for long values. Engineering exponents are multiples of three. Binary arithmetic can lose precision, especially during cancellation. Tiny intermediate results can underflow to zero. The parser rejects out-of-range literals, invalid real domains, nonfinite results and `0^0`. Factorials accept integers from 0 through 170. Direct trig functions allow up to one million turns. Tangent rejects odd quarter-turns, allowing a rounding tolerance of `2e-15 * max(1, abs(x))` in radians.

Run the pure C++ tests alone with `ctest --test-dir cpp/build -R '^engine$' --output-on-failure`. The full suite uses Qt Test to exercise real controls, including the clipboard, on a private display. It checks startup and minimum-size text geometry without taking screenshots. The tested X11 packages were `xorg-server-xvfb` 26.1.0-4 and `xorg-xauth` 1.1.5-1.

```sh
env -u WAYLAND_DISPLAY -u WAYLAND_SOCKET -u DISPLAY QT_QPA_PLATFORM=xcb \
  xvfb-run -a ctest --test-dir cpp/build --output-on-failure
```

The installed binary was also exercised with `xdotool` 4.20260303.1-1 on private Xvfb, from both the repository and an isolated source copy.

## Qt references

https://doc.qt.io/qt-6/qtwidgets-index.html

https://doc.qt.io/qt-6/qmainwindow.html

https://doc.qt.io/qt-6/qdockwidget.html

https://doc.qt.io/qt-6/qlineedit.html

https://doc.qt.io/qt-6/qbuttongroup.html
