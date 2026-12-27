# Caliper

A Vala scientific calculator for GTK 4 on Arch Linux x86-64. The expression stays editable above a selectable result. The header holds the angle unit, keypad switcher and application menu. The Advanced keypad keeps inverse functions directly below the corresponding trigonometric functions. The large green equals key, coral correction keys and lavender operators keep the same relative positions in both layouts.

## Build and run

From the repository root, run these commands in a graphical session.

```sh
./vala/build.sh
./vala/bin/calc-gui
```

From a standalone copy of this directory, use `./build.sh` and `./bin/calc-gui`. The scripts resolve paths from their own location. All runtime resources other than system libraries, fonts and icons are compiled into the executable. The build downloads nothing.

The following Arch packages were used for the build and tests.

| Purpose | Packages and tested versions |
| --- | --- |
| Shell and utilities | bash 5.3.20, coreutils 9.12 |
| Compiler and library discovery | vala 0.56.19, gcc 16.2.1, pkgconf 3.0.11 |
| GUI and math | gtk4 4.24.2, glib2 2.90.2 (including Gio), glibc 2.44 (including libm) |
| Optional private display checks | xorg-server-xvfb 26.1.0, xorg-xauth 1.1.5, xdotool 4.20260303.1 |

Use GTK 4.12 or newer for the CSS string loader. Install the development tools and libraries through the distribution if needed. The launcher has no dependency on the compiler or the other exhibits.

## Calculate

Type `3^2+4^2` and press Enter to get **25**. Select the expression with Ctrl+A. Switch keypads with Ctrl+M and click **√x**. The selection becomes `sqrt(3^2+4^2)`. Press Enter for **5**. Ctrl+Shift+C copies the displayed number and briefly shows “Result copied” in the window.

| Input | Action |
| --- | --- |
| Digits, `.`, `e` or `E` | Enter a decimal or an exponent, as in `1.25e-3`. EE inserts the exponent marker. |
| `+`, `-`, `*`, `/`, `^`, `!`, `(`, `)` | Arithmetic, powers, factorials and grouping. The symbols `−`, `×` and `÷` also work. |
| Enter or **=** button | Evaluate the expression. |
| Arrows, Home, End, Shift+arrows, Backspace, Delete | Move, select and correct text using GTK editing conventions. |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select all, copy, cut or paste in the editor. |
| Esc or Ctrl+L | Clear the editor and keep the last successful answer. |
| Ctrl+Shift+C | Copy the current numeric result. |
| Ctrl+D | Toggle DEG and RAD. Press Enter again to evaluate in the new unit. |
| Ctrl+M | Switch Basic and Advanced, preserving the expression and its selection. |
| Ctrl+Q | Close the window. |

Names are case-insensitive. Use `pi` or `π`, `e`, and `Ans` for the last successful answer. Use explicit multiplication, as in `2*pi`. Powers associate to the right and bind more tightly than unary signs. Factorial binds before powers. Use `(-3)!` to apply factorial to a negative input, which gives a domain error.

- `sqrt(x)`, `sqr(x)`, `inv(x)` and `fact(x)` compute the square root, square, reciprocal and factorial.
- `ln(x)`, `log(x)` (also `log10(x)`) and `exp(x)` compute the natural log, base-10 log and exponential.
- `sin(x)`, `cos(x)` and `tan(x)` take degrees in DEG and radians in RAD. `asin(x)`, `acos(x)` and `atan(x)` return the selected unit.

Function buttons wrap selected text. With no selection, they start a function call while editing or apply it to Ans after evaluation. **±** negates the selection, expression or last result. At the end of a completed expression a digit starts fresh and an operator continues from Ans. Move the caret or select text to edit the original expression. Errors keep the input available for correction and never overwrite Ans.

Advanced and DEG are the initial modes. Closing saves the panel and angle unit to `$XDG_CONFIG_HOME/caliper-vala/settings.ini`, usually `~/.config/caliper-vala/settings.ini`. Expressions and answers last only for the current session.

## Precision and limits

Calculations use binary64 real arithmetic. Display and copy round to 12 significant digits, using scientific notation for large and small values. Ans retains the unrounded value. Exact signed zero displays as 0. Ordinary floating-point rounding and underflow in intermediate operations are possible.

The parser accepts up to 1,024 characters and 64 levels of nested signs, exponents, parentheses and calls. Out-of-range numeric literals, nonfinite results, division by zero, non-real operations and `0^0` are errors. Factorial takes integers from 0 through 170. Trigonometric input is limited to 100 million turns. At odd quarter-turns (within twice machine epsilon times the larger of one turn and the input magnitude), tangent reports an error and cosine returns zero.

## Verification

Run `./vala/test.sh` from the repository root or `./test.sh` from this directory. The five GLib test groups compile the production Vala engine and check parsing, functions, limits, recovery and answer continuation without a display.

The packaged launcher was also exercised under private Xvfb with the X11 backend and a separate settings directory. The checks covered keyboard and pointer input, correction of a zero denominator, DEG/RAD, selection through both panels, result clipboard values and closing immediately after two copies. A standalone directory build passed the same checks.

## GTK references

https://www.gtk.org/docs/language-bindings/

https://developer.gnome.org/hig/patterns/containers/header-bars.html

https://docs.gtk.org/gtk4/method.Application.set_accels_for_action.html

https://docs.gtk.org/gtk4/method.Editable.get_selection_bounds.html
