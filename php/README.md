# Summa

Summa is a PHP desktop scientific calculator for Arch Linux x86-64. Its GTK 3
form keeps the expression in an editable field above the total. A strip of
cream paper at the right holds up to 20 receipts, newest first. The violet
keys group related functions, with the inverse trigonometric functions
directly beneath their counterparts. The two angle buttons stay visible
while you edit.

## Build and run

Use Bash, GNU coreutils, PHP CLI 8.4 or newer with the loadable FFI module,
GTK 3.24 and a graphical desktop. The tested Arch packages were `bash` 5.3.20,
`coreutils` 9.12, `php` 8.5.14 and `gtk3` 3.24.52. For the tested typography,
install `adwaita-fonts` and `ttf-fira-mono`. The application falls back to
the system sans and monospace fonts. There are no dependency downloads.

From this directory, run

```sh
php -n -d extension=ffi --ri ffi
./build.sh
./bin/calc-gui
```

The build checks the GTK library symbols, lints the PHP source, runs the
calculation tests and prints the absolute launcher path. Keep the generated
`bin/runtime` beside `bin/calc-gui`. Rebuild after changing the source. Both
the build and launcher enable FFI for their own PHP processes with `-n` and
`-d`. They use no server and make no changes to php.ini.

## Work a calculation

Start in **DEG**. Type `sqrt(3^2+4^2)*sin(30)` and press Enter to get
`2.5`. Type `*4` and press Enter again to get `10`. The second receipt reads
`Ans*4`. Select the first receipt, replace `30` with `90` and press Enter to
add a third receipt with total `5`. Both earlier receipts remain available.

**RAD** measures angles in radians. The mode governs both the input to
`sin`, `cos` and `tan` and the output of `asin`, `acos` and `atan`. Changing
mode reopens the expression for evaluation. Recalling a receipt restores
its expression, mode and the original binding of `Ans` for editing. Clear
the field to return to the latest successful answer. Errors leave the
expression in place for correction and leave the answer intact.

| Control | Behavior |
| --- | --- |
| Digits, decimal point, `1e-3`, `(` and `)` | Enter a number or group. A digit after a result starts a fresh calculation. |
| `+`, `-`, `*`, `/`, `^`, `!` | Append an operation. After a result, continue with the full-precision answer. |
| Enter or `=` | Calculate and save a receipt. |
| Backspace, Delete, arrows, Home, End | Edit the native GTK field. |
| Ctrl+A, Ctrl+X, Ctrl+C, Ctrl+V | Select, cut, copy or paste expression text. |
| Ctrl+Shift+C | Copy the displayed total. |
| Escape or Clear | Clear the field while retaining the answer and receipts. |
| Clear list | Remove receipts for this session. |
| Ctrl+Q | Close Summa. |

Use the keypad or type function names. Function keys such as `√x` insert
the name and opening parenthesis. Finish with `)`. The square and factorial
keys append `^2` and `!`. The functions are `sq`, `sqrt`, `inv`, `fact`, `ln`,
`log10` (also `log`), `exp` and the six trigonometric functions above.
Use `pi` or `π`, `e` and `Ans`. Names are case-insensitive. Use explicit
multiplication. Powers group from the right, so `2^3^2` gives `512`, and
`-2^2` gives `-4`. Parenthesize a negative base to square it.

## Limits and implementation

* A PHP recursive-descent parser accepts up to 512 UTF-8 bytes and 48
  levels of nested signs, exponents or groups. It checks tokens before
  converting numeric strings to floats. It never executes PHP input.
* Calculations use real binary64 values. Totals round to 12 significant
  digits and use scientific notation for large or tiny results. Intermediate
  arithmetic can underflow to zero. Very large angles and values near a
  tangent pole lose precision. Summa rejects odd quarter-turns, allowing
  two machine epsilons times the angle for rounding in RAD.
* Factorials require integers from 0 through 170. Zero to a nonpositive
  power, invalid real domains and nonfinite results produce diagnostics.
  Receipts and the answer exist only while the window is open.
* PHP holds the GTK signal handlers for the event loop's lifetime. The
  bounded receipt list reuses its buttons and handlers. The launcher loads
  only the local PHP files and stylesheet, plus system libraries.

## Checks

```sh
php -n tests/run.php
./build.sh
./tests/gui.sh
```

The PHP checks need no display. The GUI test additionally uses
`xorg-server-xvfb` 26.1.0 and `xdotool` 4.20260303.1. It starts a private
X11 display with an isolated profile, targets the packaged window by PID
and ID, checks clipboard values, exercises invalid pasted text, correction,
angle changes and receipt recall, and closes two sessions. Pointer checks
assume the tested fonts and Adwaita theme at scale 1.

## API references

PHP numeric strings and FFI callbacks

https://www.php.net/manual/en/language.types.numeric-strings.php

https://www.php.net/manual/en/ffi.examples-callback.php

GTK 3 native editing and keypad layout

https://docs.gtk.org/gtk3/class.Entry.html

https://docs.gtk.org/gtk3/class.Grid.html
