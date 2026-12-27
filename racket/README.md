# Lambda Lab

A scientific calculator written in Racket for Arch Linux x86-64. The two-line expression editor sits above an Interactions pane, following DrRacket's practice of keeping the source and its results in view. The pane pairs exact fractions with decimals so you can see how a literal like `0.125` becomes `1/8`.

The native `text%` editor handles selection and caret movement. A violet underline marks focus and turns red for an error. The keypad separates violet function keys from the number pad and gold operators. All inverse functions have dedicated keys. The window starts at 992 × 580 and supports sizes down to 918 × 529.

## Requirements and startup

Use Bash, coreutils, a graphical desktop, GTK 3 and the full Arch `racket` package with `raco`. Racket CS 9.4 (Arch 9.4-1) and GTK 3.24.52 were used for testing. The full distribution provides the packages declared in `info.rkt`, including `gui-lib`, `draw-lib` and `rackunit-lib`. The design uses `otf-fira-sans` and `otf-fira-mono` when available. Build and launch require no dependency downloads.

From the repository root, run

```sh
./racket/build.sh
./racket/bin/calc-gui
```

The build runs `raco make` and writes a launcher. Keep the Racket runtime and the project directory together on the same system. The launcher can be called from any working directory. Within a standalone copy use `./build.sh` and `./bin/calc-gui`.

## Try a calculation

1. Enter `1/3+1/6` and press Enter. The result is `1/2`, with `0.5` beneath it.
2. Choose **Decimal** and click **Copy** to copy `0.5`. Choose **Exact** to copy `1/2`. For a long exact value, use the left and right page arrows. Copy always includes the complete selected representation.
3. Type `*6` and press Enter. The editor continues as `Ans*6`, producing `3` even if Decimal was selected.
4. Enter `1/0`. The diagnostic appears under the editable expression. The transcript and `Ans` stay unchanged. Backspace over the zero, type `2` and press Enter to recover.

The last 20 successful expressions stay in memory until the window closes. Use the arrows beside Previous to browse earlier rows. Older expressions and results are abbreviated to fit. The angle setting shown alongside the latest expression records the mode used to calculate it.

## Controls

| Key or control | Action |
| --- | --- |
| Enter, keypad Enter, `=`, Run | Evaluate the editor |
| Shift+Enter | Insert a line break. Longer expressions scroll vertically |
| Escape, C button | Clear the editor and keep the previous answer |
| Backspace, ⌫, Delete | Remove text around the caret or delete a selection |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select all, copy, cut or paste editor text |
| Ctrl+Z, Ctrl+Y | Undo or redo |
| Ctrl+Q | Close the window |
| `+ - * / ^`, `− × ÷`, `!` | Operators, with postfix factorial. Use `x²` after a value for `^2` |
| `EE` | Insert the decimal exponent marker, as in `1E-3` |
| `±` | Insert minus, negate a selection or negate the committed answer |
| DEG, RAD | Choose degrees or radians for trig inputs and inverse outputs. Starts in degrees |
| Exact, Decimal | Prefer a fraction or a rounded decimal. Starts in Exact. Inexact values always show an approximation |

A digit after evaluation starts fresh. An operator continues from `Ans`. To revise the original expression first click in it or move the caret. Changing modes does not rerun an expression.

Function buttons insert a name and opening parenthesis. Supply the argument and closing parenthesis. Names are case insensitive. Use `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `ln`, `log10` (also `log`), `exp`, `sqrt`, `square`, `inv` (reciprocal) or `fact`. Constants are `pi` or `π`, and `e`. For example, try `sqrt(square(3)+square(4))`. Write multiplication explicitly. Powers associate right to left and precede unary minus, so `-2^2` is `-4`.

## Numeric behavior and limits

The parser accepts only the calculator grammar. It validates decimal tokens before converting them and never evaluates Racket code. Decimal literals, fractions and ordinary rational operations stay exact. Scientific functions can introduce double precision. Decimal output rounds to roughly 12 significant digits and uses exponential notation below 0.000001 in magnitude or at and above 10¹². Display formatting never changes the stored answer.

- Maximum expression length is 512 characters, with up to 48 levels of nested groups, signs or powers.
- Decimal exponents may have magnitude up to 324 and power exponents up to 10,000. Exact numerators and denominators have a 4,096-bit limit. Intermediates must have a finite double representation. Exact nonzero values that would round to zero are rejected.
- Factorial accepts integers from 0 through 170. Negative bases require integer powers. Complex results and zero raised to zero are unsupported.
- Trig inputs are limited to 10 billion quarter turns. Tangent rejects odd quarter turns, allowing for roundoff within a relative tolerance of 5 × 10⁻¹⁶ for inexact angles. Floating-point operations can still underflow or show tiny residuals near zero.

## Tests

Run the production arithmetic and session checks from the repository root with

```sh
raco test racket/engine-test.rkt racket/session-test.rkt
```

The GUI smoke test additionally needs Arch packages `xorg-server-xvfb`, `xorg-xauth`, `xorg-xdpyinfo` and `xdotool`. Tested with Xvfb 26.1.0 and xdotool 4.20260303.1. After building, run

```sh
./racket/test-gui.sh
```

This creates a temporary home and runtime directory, disables Wayland, verifies a private Xvfb display and targets the launcher's window by PID and title. It exercises clicks, keyboard editing, angle and representation switches, clipboard results, invalid input, recovery, resizing and closing. It produces no screenshots.

## Design and API references

https://docs.racket-lang.org/drracket/interface-essentials.html

https://docs.racket-lang.org/guide/numbers.html

https://docs.racket-lang.org/gui/editor-canvas_.html

https://docs.racket-lang.org/gui/text_.html
