# Arbor

Arbor is a native OCaml scientific calculator for a graphical Arch Linux x86-64 desktop. The left pane turns the parser's algebraic data types into a GTK tree. Its rows carry character offsets, so selecting a branch works even when the expression contains π or ×. Drag the divider to give nested expressions more room. Use the disclosure arrows to fold branches.

The large result sits above the numeric pad. Pale green keys group the scientific functions, peach marks corrections and the darker green keys show the selected angle mode and equals. The input uses a native GTK entry for selection, horizontal scrolling and clipboard operations. The tree scrolls independently. GTK sets the minimum size from the controls and font metrics. The tested configuration launched at 794 × 640 and allowed resizing to 665 × 564.

## Build and launch

Use a POSIX shell, GNU coreutils, a working C toolchain for native linking and these Arch packages with their dependencies. The tested packages were `ocaml` 5.5.2-1, `ocaml-findlib` 1.9.8-8, `dune` 3.25.0-2, `lablgtk3` 3.1.5-3, `gtk3` 1:3.24.52-2 and `ocaml-cairo` 0.6.5-7. The build uses the installed Arch bindings. It downloads nothing. The native executable needs the GTK runtime and a graphical session.

Run these commands from the museum root.

```sh
./ocaml/build.sh
./ocaml/bin/calc-gui
```

The script also works as `./build.sh` from an isolated copy of this directory. It builds with two jobs and installs the native executable as `bin/calc-gui`. No companion assets or sibling directories are needed.

## Editing a calculation

Enter `2*(3+4)`. The live result is **14**. Select **+ Add** in the outline to highlight `(3+4)`. Type `5` and press Enter to get **10**. Alternatively, with the original addition selected, press **x²** and then **=** to get **98**. The factor 2 stays outside the square.

| Input | Action |
| --- | --- |
| Digits, `.`, `e` or `E` | Enter a decimal or exponent such as `-.25e+2`. |
| `+`, `-`, `*`, `/`, `^`, `!`, `(`, `)` | Arithmetic, powers, postfix factorial and grouping. The entry also accepts −, × and ÷. |
| Enter or `=` | Commit the live value to `Ans`, or locate the error in the entry. |
| Backspace, Delete, arrows, Home, End | Edit the entry. Shift extends a selection. Ctrl+A, Ctrl+C, Ctrl+X and Ctrl+V use GTK editing conventions. |
| Escape or **AC** | Clear the expression while keeping the last answer and angle mode. |
| Ctrl+Q | Close the window. |

Names are case-insensitive. Use `pi` or `π`, `e` and `Ans`. Use explicit multiplication, as in `2*pi`. Powers associate to the right and bind more tightly than a leading sign. Thus `-2^2` gives −4 and `2^3^2` gives 512.

The function keys wrap selected text. With an empty selection, a function key starts a call such as `sqrt(`. Enter the argument and close it with `)`. Functions include `square`, `sqrt`, `inv`, `fact`, `ln`, `log10` (also `log`), `exp`, `sin`, `cos`, `tan`, `asin`, `acos` and `atan`. Inverse trig keys are always visible. Hover over a function to see its typed name.

**DEG** is the initial mode. **RAD** switches to radians. The mode controls direct trig inputs and inverse trig outputs. Switching modes reevaluates the live expression using the current `Ans`. Press Enter to save the new result.

After committing, with the caret at the end, an operator continues from `Ans`, a function key applies to `Ans` and a digit starts fresh. Move the caret or select a range to edit the existing calculation instead. An incomplete expression clears the tree. A failed calculation leaves the last successful `Ans` intact.

## Numeric limits

- Real binary64 arithmetic retains the full computed value in memory. Display uses `%.12g`, up to 12 significant digits with scientific notation for large or small magnitudes. Zero has no minus sign. Very small values can underflow to zero.
- Expressions allow 512 Unicode characters and up to 64 levels of nesting or tree depth below the root. Factorial accepts integers from 0 through 170. Division by zero, nonfinite results, zero raised to a nonpositive power and negative bases with fractional exponents are errors.
- Trig inputs in radians are limited to absolute values up to 10⁹. The engine treats values within two binary64 epsilons times the angle magnitude of a quarter-turn multiple as that multiple. Degree inputs use exact quarter-turn checks after reduction modulo 360. Tangent at odd quarter-turns is undefined.
- There is no persistent history. Closing the application discards `Ans`.

## Tests

From this directory run the OCaml tests without a display.

```sh
dune runtest -j 2
```

The tests exercise the production lexer, parser, evaluator and editing state independently of GTK. They cover precedence, malformed input, domain recovery, angle conversion, answer precision and subtree replacement.

The packaged launcher was also tested with `xorg-server-xvfb` 26.1.0-4, `xorg-xauth` 1.1.5-1, `xdotool` 4.20260303.1-1 and `xorg-xprop` 1.2.8-1. The private X11 session used a separate runtime directory and disabled Wayland. Checks included the worked example, wrapping a branch, mode switching, clearing, correcting division by zero, resizing and closing via Ctrl+Q.

Lablgtk3 package information is available at https://opam.ocaml.org/packages/lablgtk3/

GTK tree view documentation is available at https://docs.gtk.org/gtk3/class.TreeView.html
