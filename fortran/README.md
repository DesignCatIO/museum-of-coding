# F / 64

A scientific calculator for Arch Linux x86-64, written in Modern Fortran with
GTK 4. The layout borrows from a benchtop instrument. A mint readout carries
the signed mantissa, an amber field isolates the decimal exponent, and two
banks separate functions from number entry. Each inverse trig function sits
directly below its forward function. The striped UNIT 06 ledger uses Fortran
formatted output to align six signed results. Hover a record to see the full
expression and its angle unit.

## Build and run

Use an Arch desktop with Bash, coreutils, gcc-fortran, pkgconf and gtk4.
The build uses GNU Fortran in Fortran 2018 mode and checks the GTK 4
pkg-config module. GTK supplies its native dependencies including GLib.
The executable locates its two resource files beside itself via Linux
`/proc/self/exe`. The preferred fonts are Fira Mono and Adwaita Sans.
The stylesheet also accepts system monospace and sans-serif fallbacks.

Tested with gfortran 16.2.1, GTK 4.24.2, GLib 2.90.2, pkgconf 3.0.11,
Bash 5.3.20 and Fira Mono 3.206. The optional GUI test additionally uses
xorg-server-xvfb 26.1.0, xdotool 4.20260303.1, dbus 1.16.6 and GNU grep.
All dependencies came from the installed system. No build or test step
downloads packages.

From the repository root, run

```sh
./fortran/build.sh
./fortran/bin/calc-gui
```

The build prints the executable path on success. Keep `panel.ui` and
`panel.css` in `bin/` with the executable. For a standalone copy of the
project, run `./build.sh` and `./bin/calc-gui` inside that directory.

## Working at the panel

Try `1.25D+03/5` and press Enter. AUTO reads `+250`. Select SCI to see
`+2.500000000` with `D+002` in the exponent field. Type `*sin(30)` and
press Enter in DEG. The expression continues from Ans and gives 125.
Now type `5D-3*200` and press Enter to start a fresh calculation giving 1.

| Control | Action |
| --- | --- |
| Digits, decimal point, E or D | Enter numbers such as `.5`, `3E-4` or `1D+06` |
| `+ - * / ^`, `( )`, `!` | Arithmetic, power, grouping and postfix factorial |
| `pi`, `e`, `Ans` | Constants and the retained answer, initially zero |
| `sin cos tan`, `asin acos atan` | Forward and inverse trigonometry |
| `sq sqrt inv fact` | Square, square root, reciprocal and factorial |
| `ln log10 exp` | Natural log, base-10 log (also `log`) and natural exponential |
| Enter or `=` | Evaluate and keep successful output in the ledger |
| Arrows, Home, End, Backspace, Delete | Navigate and correct the expression |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Native GTK selection and clipboard editing |
| Escape or C button | Clear input and diagnostics while keeping Ans and the ledger |
| Tab, Shift+Tab, Space | Move keyboard focus and activate a focused button |
| Ctrl+Q while editing | Close the window |

Names ignore ASCII case. Use explicit multiplication, as in `2*pi`.
Pasted `π`, `×`, `÷` and `−` also work. Function buttons insert a name
and opening parenthesis. Supply the argument and closing parenthesis.
Powers associate to the right and bind more tightly than leading signs,
so `-2^2` gives −4. Factorial binds before power.

At the end of a committed expression a binary operator or factorial
continues with Ans. A digit or function starts fresh. Move the caret
inside the expression or select text to edit it. An error leaves the
expression in place, keeps the previous answer and creates no record.
During editing the ANS indicator identifies the retained answer.

DEG is the initial angle unit. RAD switches both forward inputs and
inverse outputs to radians. After a change of unit press Enter to
evaluate the same expression again. Any Ans in it references the most
recent successful value. Changing AUTO or SCI only reformats the answer.

## Precision and limits

- Calculations use IEEE binary64 (`real64`, about 15–16 decimal digits,
  maximum magnitude about 1.798 × 10³⁰⁸). Ans retains working precision.
  Very small subnormal values have fewer significant digits.
- The display rounds to nearest at ten significant digits. SCI uses
  `(RN,SP,ES17.9E3)`, with D replacing the exponent marker. AUTO trims
  trailing fractional zeros and uses fixed notation for rounded exponents
  −3 through +9. A width overflow falls back to scientific notation.
- The parser accepts at most 256 UTF-8 bytes and 48 recursive expression
  levels. Only real operations are supported. Factorial accepts integers
  from 0 through 170. Zero to a nonpositive power is rejected.
- The engine checks for nonfinite values and diagnoses division by zero,
  invalid domains and overflow. Forward trig inputs are bounded to
  10¹⁰ quarter-turns. Tangent rejects odd quarter-turns within two
  floating-point spacings at the input scale. Ordinary floating-point
  rounding applies near zero and near singularities.
- The ledger is session-only, newest first. Its three-digit sequence
  numbers wrap after 999.

## Checks

```sh
./fortran/test.sh
./fortran/build.sh
./fortran/test-gui.sh
```

The first command builds the production engine and state modules with
runtime checking in a temporary directory. The GUI test opens the built
program on a new Xvfb display with Wayland disabled, its own runtime
directory and a private session bus. It checks the title after keyboard
and pointer input, exercises error recovery and closes with pending
input. Its pointer positions assume the tested GTK theme and 1× scaling.
The same build and tests passed from a standalone copy of this directory.

## Implementation references

The parser and session modules are independent of GTK. The GTK interface
uses ISO_C_BINDING, C-compatible callbacks and explicitly terminated
strings. GTK owns the widget tree. The builder stays alive through the
GLib main loop.

- https://gcc.gnu.org/onlinedocs/gfortran/Interoperability-with-C.html
- https://fortran-lang.org/learn/best_practices/floating_point/
- https://docs.gtk.org/gtk4/iface.Editable.html
- https://docs.gtk.org/gtk4/signal.EventControllerKey.key-pressed.html
