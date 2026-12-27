# Facets

Facets is an editable scientific calculator written in Crystal with GTK4.cr.
The dark green display groups a native expression entry, a selectable answer
and a single line of feedback. A smaller grid keeps all six trigonometric
functions visible together. Folding it leaves the keypad and selection intact.
Pale green marks arithmetic operators, deep green confirms and peach clears.

## Build and run

On Arch Linux x86-64 the build needs Bash, Git, a C toolchain, pkg-config,
Crystal 1.21 or newer, Shards, GTK 4.12 or newer and GObject Introspection
with the Gtk-4.0 typelib. The Arch packages are `bash git gcc pkgconf crystal
shards gtk4 gobject-introspection gobject-introspection-runtime`. Use a
graphical desktop for the application.

From the repository root run

```sh
./crystal/build.sh
./crystal/bin/calc-gui
```

The build checks the GTK typelib, installs locked dependencies into
`crystal/lib` when needed, generates bindings with `bin/gi-crystal` and
embeds the stylesheet at compile time. On a fresh checkout allow GitHub
access for the four downloads below. Subsequent builds use installed
dependencies. The generated bindings may warn about unsupported unrelated
introspection types. The script prints the executable path on success.

- GTK4.cr 0.18.0 from https://github.com/hugopl/gtk4.cr
- gi-crystal 0.26.1 from https://github.com/hugopl/gi-crystal
- Pango 0.3.1 from https://github.com/hugopl/pango.cr
- HarfBuzz 0.2.1 from https://github.com/hugopl/harfbuzz.cr

Tested with Crystal 1.22.3, Shards 0.19.1, GTK 4.24.2, GObject Introspection
1.86.0, pkgconf 3.0.11, GCC 16.2.1 and Git 2.98.0. At the tested GTK defaults
the expanded window starts at 430 × 732 pixels and can narrow to 369 pixels.
Other themes and font settings can change these dimensions.

## Using the editor

| Control | Action |
| --- | --- |
| Digits, `.`, `(`, `)`, `+`, `-`, `*`, `/`, `^`, `!` | Edit an expression in the entry. The symbols − × ÷ also work. |
| Enter or `=` | Save the result to Ans, or select the error. |
| Escape or C button | Clear the entry and keep Ans. |
| Backspace or the entry icon | Delete the selection or the preceding character. |
| Arrows, Shift+arrows, Ctrl+A, Ctrl+C, Ctrl+V | Use GTK cursor, selection and clipboard operations. |
| Scientific | Hide or show the function keys. |
| DEG / RAD | Switch units for trig inputs and inverse trig outputs. |

Edits preview a calculation without changing Ans. The initial answer is
zero and the default mode is DEG. Switching mode clears the preview until
the next edit or Enter. After confirmation, with the caret still at the end,
an operator continues from Ans, a digit starts over and a function button
wraps Ans. Move the caret or select text to revise the expression.

Try typing `3+6`, selecting it with Ctrl+A and clicking **√x**. Press Enter
to save 3, then type `*sin(30)` and press Enter for 1.5 in DEG. In an empty
entry **√x** inserts `sqrt()` with the caret between the parentheses.

Errors show a one-based character position. For example, enter `4..2`,
fold Scientific, then click **Select** or press Enter. The second point
is selected. Backspace corrects the expression to `4.2`. An incomplete
operand at the end places the caret there.

## Grammar and limits

Use explicit multiplication, decimal points and optional decimal exponents
such as `1e-3`. Powers associate to the right, above unary signs and below
postfix factorial. Names are case-insensitive. Constants are `pi` or π,
`e` and `Ans`. The one-argument functions are `sq`, `sqrt`, `inv`, `fact`,
`ln`, `log10` (also `log`), `exp`, `sin`, `cos`, `tan`, `asin`, `acos` and `atan`.

A scanner tracks character ranges. The parser returns a Crystal union of
`Float64` and a diagnostic. It limits expressions to 512 characters and 48
nested groups, signs and power steps combined. Arithmetic is real, using
binary64 throughout. Results display up to 12 significant digits with
scientific notation as needed. Ans retains the unrounded value. Underflow
can round to zero and trigonometry may leave a small residual near zero.

Factorial accepts integers from 0 through 170. Zero to a nonpositive
power, division by zero, non-real results and overflow are rejected. The
tangent guard rejects absolute cosines at or below the greater of 1e-14
and twice machine epsilon times the absolute radian argument. Degrees are
reduced modulo 360 first. This deliberately rejects uncertain values close
to a pole or at very large radian arguments.

## Tests

From the repository root, after building, run the production parser and
session specs and the GTK interaction checks. The latter use a private
display and require `xorg-server-xvfb` and `xorg-xauth`.

```sh
cd crystal
export CRYSTAL_WORKERS=2 CRYSTAL_CACHE_DIR="$PWD/.cache/crystal"
crystal spec
crystal build test/gtk.cr --threads 2 -o .cache/gtk-test
(
  unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET
  export XDG_RUNTIME_DIR="$(mktemp -d)" GDK_BACKEND=x11 GSK_RENDERER=cairo
  export XDG_CONFIG_HOME="$XDG_RUNTIME_DIR/config" XDG_CACHE_HOME="$XDG_RUNTIME_DIR/cache"
  export XDG_DATA_HOME="$XDG_RUNTIME_DIR/data" GTK_A11Y=none DBUS_SESSION_BUS_ADDRESS=disabled:
  xvfb-run -a -s '-screen 0 1280x1024x24' .cache/gtk-test
)
```

The GTK test forces garbage collection before activating callbacks, checks
selection and correction with the panel folded, changes units, tests an
empty function pair and checks focus and label layout at minimum size.
The packaged executable was also exercised with xdotool under Xvfb.
