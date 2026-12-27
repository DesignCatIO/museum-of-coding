# Ruby Receipt

A scientific desk calculator for Arch Linux x86-64. Each successful calculation
prints one line on a scrolling paper roll. Alternate cream shades keep neighboring
results apart, and a numbered stamp records the angle mode. A broad native GTK
entry handles selection, scrolling and clipboard editing. The scientific keys
stay visible above the larger numeric pad, including all three inverse functions.

Ruby blocks connect GTK signals to a small session object. Each receipt is a
Ruby `Data` value with frozen input text, numeric output, angle and incoming
`Ans`. That snapshot lets you revisit a calculation even after the working answer
has changed. Only the app session keeps the roll, so closing the window discards it.

## Build and launch

Use Bash, Ruby with headers, Bundler, GCC, Make, pkg-config, GTK 4.12 or newer,
GObject Introspection and the GTK dependencies including Cairo and Pango. On
Arch the relevant packages are `bash ruby ruby-bundler gcc make pkgconf gtk4
gobject-introspection`. Launch on a graphical desktop.

Tested on Arch Linux x86-64 with Ruby 3.4.13, Bundler 4.0.3, the Ruby-GNOME
gtk4 gem 4.4.0, GTK 4.24.2, GObject Introspection 1.86.0, GCC 16.2.1 and
Make 4.4.1. Use the tested Ruby and Bundler versions for the closest match.

From the repository root run

```sh
./ruby/build.sh
./ruby/bin/calc-gui
```

From inside a standalone copy use `./build.sh` and `./bin/calc-gui`. The first
build needs access to https://rubygems.org/ for the locked gems and compiles
native extensions with two build jobs. It uses `vendor/bundle` for gems and
`.bundle` for Bundler state. Repeated builds reuse the installed gems. Keep
the launcher with the project files and local dependencies.

## Controls

| Action | Pointer or keyboard |
| --- | --- |
| Enter an expression | Digits, decimal point, `(`, `)`, and `e` notation such as `1e-3` |
| Arithmetic | `+`, `−`, `×`, `÷`, `xʸ` or type `+ - * / ^` |
| Finish a line | `=` or Enter |
| Correct the line | `⌫`, Backspace, Delete, arrow keys, selection and GTK clipboard shortcuts |
| Clear the editor | C button or Escape, keeping the latest successful answer |
| Constants | π or `pi`, `e`, `Ans` (initially zero) |
| Square, root, reciprocal | `x²`, `√x`, `1/x` insert `square(`, `sqrt(`, `inv(` |
| Logs and exponential | `ln(`, `log10(` (also `log(`), `exp(` |
| Factorial | Press `x!` after the argument or type `fact(5)` |
| Trigonometry | `sin`, `cos`, `tan`, `asin`, `acos`, `atan` |
| Close | Window close button or Ctrl+Q |

Function buttons include the opening parenthesis. Enter the argument, then
press `)`. Names are case-insensitive. Write multiplication explicitly.
Powers group right and bind more tightly than unary signs, so `-2^2` gives
−4. The result starts selected. A digit starts fresh, and an operator continues
with full-precision `Ans`. On error, edit the expression in place. The last
successful value and receipt remain intact.

DEG is the initial mode. DEG and RAD affect direct trig arguments and inverse
trig results. For instance, `sin(30) + 2^3` gives 8.5 in DEG. In RAD,
`cos(pi)` gives −1. Changing mode leaves existing lines untouched.

### Reuse a receipt

1. Evaluate `5`, then `Ans*2`, then `100`.
2. Choose **Edit** on the middle line. It restores `Ans*2`, its angle and
   its original `Ans` of 5. Press Enter to get 10 again.
3. Type `3+`, then choose **Insert** on that middle line. Enter gives 13.
   Insert uses the stored number at the cursor, grouping negative values in
   parentheses. It leaves the current angle and answer context alone.

You can select and copy either field on a receipt. Long input is shortened on
the paper. Hover to read it or choose Edit for the full expression.

## Limits

- A recursive-descent parser accepts up to 512 characters and 48 nested
  grouping, function, sign or exponent steps. There is no implicit multiplication.
- Calculations use finite real Ruby Floats (binary64). Results display up to
  13 significant digits, switching to scientific notation as needed. Hover over
  a result for its round-trip decimal. Very small values can underflow to zero
  and floating-point operations can leave tiny residuals. Signed zero prints as 0.
- Factorials accept whole numbers from 0 to 170. A negative base requires an
  integer exponent, and zero requires a positive exponent. Invalid domains,
  zero divisors and nonfinite results produce diagnostics.
- Direct trig arguments are limited to one billion radians after conversion.
  Tangent rejects odd quarter-turns and near-pole values where the absolute
  cosine is at most `1e-15 * max(1, abs(radians))`.

## Verification

From the repository root after building run

```sh
ruby ruby/test/expression_test.rb
ruby ruby/test/roll_test.rb
./ruby/test/gui.sh
```

The two Ruby assertion suites need no display. The GUI suite additionally uses
`xorg-server-xvfb xorg-xauth xorg-xdpyinfo util-linux dbus xdotool coreutils`.
It creates an authenticated private Xvfb display, verifies readiness, runs GTK
on X11 with an isolated runtime directory and session bus, and removes the
temporary profile on exit. It drives the production window, checks widget
geometry and focus, and opens and closes the packaged launcher.

The expression, receipt and GUI checks passed both from the repository and
in a fresh Ruby-only copy built with the locked dependencies. GTK
reported a 520 × 730 content area at launch and 450 × 677 at minimum size
under Xvfb. The roll followed the newest line after 35 additional calculations.

## References

Ruby-GNOME bindings and examples — https://github.com/ruby-gnome/ruby-gnome

GTK entry editing behavior — https://docs.gtk.org/gtk4/class.Entry.html

Ruby value objects — https://docs.ruby-lang.org/en/3.4/Data.html
