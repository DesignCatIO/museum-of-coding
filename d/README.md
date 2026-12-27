# Function Palette

A D scientific calculator for a GTK 3 desktop. The left pane keeps function names and call syntax together, including all three inverse trig functions. Drag the divider to change the proportions. The keypad stays compact enough to keep the expression and answer visible together. A red D and equals key mark the calculator side. The tree uses GTK's own selection and focus indicators.

The window opens at 800 × 656 and requests a minimum of 730 × 570 logical pixels. GTK may need additional space with large system fonts or another theme.

## Build and run

Tested on Arch Linux x86-64 with these tools and libraries.

| Requirement | Tested version |
| --- | --- |
| Bash, coreutils, pkgconf | 5.3.20, 9.12, 3.0.11 |
| LDC (`ldc2`) and DUB | 1.43.0 and 1.43.0 |
| System compiler/linker driver | GCC 16.2.1 |
| GTK 3 with development metadata | 3.24.52 (requires 3.24 or later) |
| GtkD | `gtk-d:gtkd` 3.11.0 |
| Desktop icons | Adwaita 51.0 |

From the repository root, run

```sh
./d/build.sh
./d/bin/calc-gui
```

DUB downloads the pinned GtkD source on the first build from https://code.dlang.org/ or its mirror https://codemirror.dlang.org/ and builds only its core GTK binding. The build script keeps packages and tool caches under `d/.dub/`. Later builds can reuse them. The executable needs system GTK 3 and a graphical session. It resolves no project files at runtime.

To run the D unit tests from the repository root, use

```sh
cd d
HOME="$PWD/.dub/home" dub test --compiler=ldc2 --cache=local
```

The tests exercise the scanner, evaluator and session without opening a display. The launcher was also exercised by keyboard and mouse with xdotool 4.20260303.1 on a private Xvfb 26.1.0 display, including filter activation, mode switching, correction, repeated Enter and resizing.

## Try the palette

1. Start in **DEG**, enter `0.5` and select it with Ctrl+A.
2. Press Ctrl+F and type `asin`. Press Down and Enter to wrap the selection with `asin(0.5)`. You can also double-click a row or use **Insert function**.
3. Press Enter in the expression field to get **30**. Press Escape once. The full function list returns and the answer stays at 30.
4. Type `*2` and press Enter. The expression is now `Ans*2` and the answer is **60**.

With no selection, a function wraps the whole expression when the caret follows a value at the end. At an empty position after an operator or inside an expression it inserts a call with the caret between parentheses. After a calculation the palette applies functions to `Ans`.

| Key in context | Effect |
| --- | --- |
| Digits, decimal point, `+ - * / ^ ! ( )` | Edit the expression. Use an explicit multiplication sign. |
| Enter or `=` in the expression | Calculate once. Pressing Enter again leaves a committed result unchanged. |
| Backspace, Delete, arrows, Home, End | Native entry correction and navigation |
| Ctrl+A, Ctrl+X, Ctrl+C, Ctrl+V | Select, cut, copy and paste in the focused entry |
| Ctrl+F, Down, Enter | Filter by name or syntax, move to the tree, insert the highlighted function |
| Ctrl+L | Focus the expression |
| Tab, Shift+Tab, Space | Traverse controls and press a focused button |
| Escape | Clear a nonempty filter first, otherwise clear the expression |
| Ctrl+N, Ctrl+Y, Ctrl+Q | Clear expression, copy the displayed precision of the last answer, quit |

The linked DEG and RAD controls choose the unit for trig arguments and inverse outputs. A mode change affects future calculations. It leaves a committed answer untouched. An operator continues from that answer and a digit starts fresh. After an error, edit the original expression and retry. Clearing or failing leaves `Ans` intact. Its initial value is zero.

## Grammar and numerical behavior

- Use signed decimals with a dot, scientific notation such as `1e-3`, parentheses, `pi` or `π`, `e` and `Ans`. Names ignore ASCII case. The keypad's `− × ÷` also work when pasted.
- Calls take one argument. The names are `sq`, `sqrt`, `inv`, `fact`, `ln`, `log10` (also `log`), `exp`, `sin`, `cos`, `tan`, `asin`, `acos` and `atan`. Factorial also accepts postfix `!` and requires an integer from 0 through 170.
- Factorial binds first. Powers associate right and bind more tightly than unary signs. For example, `-2^2` gives −4. Zero raised to a nonpositive power is rejected.
- The parser accepts at most 512 Unicode characters and 64 active signed-power calls, including the outer call, nested parentheses, function arguments, unary signs and exponent chains. Additional text is left editable and rejected on evaluation.
- Calculation and `Ans` use IEEE binary64. The readout rounds to 12 significant digits, using scientific notation for large and small magnitudes. Exact zero is shown without a negative sign. Floating-point rounding, cancellation and intermediate underflow can affect results. Nonzero literals that underflow to zero, nonfinite results and invalid real domains produce errors.
- Direct trig arguments are bounded to one million half-turns. Tangent rejects absolute cosine at or below the larger of 1e−12 and eight binary64 epsilons times the absolute input in radians.

## Implementation notes

`source/tokens.d` and `source/evaluator.d` implement a bounded recursive descent grammar. `source/session.d` owns the last answer, post-result edits and the function catalog. The GtkD wrappers in `palette.d` and `workbench.d` use signal delegates and native GTK controls. The main module retains the window for the full event loop.

References used for the binding, GTK tree behavior and D tests

- https://www.gtk.org/docs/language-bindings/
- https://gtkd.org/
- https://docs.gtk.org/gtk3/class.TreeView.html
- https://dlang.org/spec/unittest.html
