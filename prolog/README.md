# Term explorer

A scientific calculator written in SWI-Prolog with XPCE. The `?-` prompt echoes a Prolog session. Enter `2+3*4` and press Enter. The answer is **14** and the term browser gains one row.

```text
DEG   add(2,mul(3,4)) = 14
```

The nested multiplication shows what runs first. Select the row to restore the original spelling and spacing. Change the input to `(2+3)*4` to see `mul(add(2,3),4)` and **20**. Type `/3` immediately after that result to continue with `Ans/3`. History belongs to this session. Recalling a row uses the current angle setting and current Ans on the next evaluation.

## Requirements and build

Tested on Arch Linux x86-64 with the following packages.

- `swi-prolog 11.0.1-2`, including XPCE 10.0.0, the DCG library and plunit
- `sdl3 3.4.22-1`, a graphical desktop and sans and monospace fonts (tested with `noto-fonts 1:2026.12.01-1`)
- POSIX shell and coreutils for packaging
- For isolated GUI tests, `xorg-server-xvfb 26.1.0-4` and `xorg-xauth`. Pointer and keyboard testing also used `xdotool 4.20260303.1-1`.

The build uses installed packages and downloads nothing. From the repository root run

```sh
./prolog/build.sh
./prolog/bin/calc-gui
```

The build checks for XPCE, runs the engine tests and copies the runtime modules alongside the launcher. Rebuild after editing the sources. You can copy the whole `bin/` directory to another system with the same runtime installed. For X11, set `SDL_VIDEODRIVER=x11` if SDL would otherwise select a different backend.

## Controls

The scientific keys occupy the left block, with inverse trig directly below trig. The right block uses larger digits and a wide equals button. The navy panel keeps Ans visible while you correct an error. The fixed 692 × 660 dialog uses a scrolling XPCE text item and a separate browser for compact terms.

| Control | Effect |
| --- | --- |
| Enter or `=` | Commit once. Only a success changes Ans or adds history. |
| Esc or C button | Clear the expression and keep Ans. |
| Backspace or Del button | Remove the preceding character. Use the mouse or arrow keys to edit in place. |
| Ctrl+Q | Close with the input focused. The window manager's close button also exits. |
| `+ - * / ^` or `+ − × ÷` and the power key | Continue from a committed Ans or insert at the caret while editing. A digit starts fresh after a success. |
| `( )`, decimal point, E | Group operations and enter numbers such as `-.25` or `1E-3`. Use explicit multiplication, e.g. `2*pi`. |
| `pi`, `π`, `e`, `Ans` | Constants and the last answer, initially zero. Names are case insensitive. |
| `sqr(x)`, `sqrt(x)`, `inv(x)`, `x!` | Square, square root, reciprocal and factorial. The function keys insert an opening parenthesis. Close it with `)`. The factorial key appends `!`. |
| `ln(x)`, `log10(x)`, `exp(x)` | Natural log, decimal log and exponential. `log` also means base 10. |
| `sin cos tan`, `asin acos atan` | Use parentheses, e.g. `asin(0.5)`. Click DEG or RAD to toggle. DEG is initial. The mode governs direct trig inputs and inverse trig outputs. |

## Numerical and input limits

- The character-code DCG accepts up to 256 characters and limits recursive nesting to 32. Powers bind tighter than unary signs and group to the right. Factorial binds tighter than powers.
- Each commit parses once. Explicit arithmetic clauses interpret the supported tree. Inputs such as `halt.` and `?- halt.` produce an editable error. No user term is called as a goal.
- Calculations use binary64 floats. Ans keeps working precision. The label rounds to 12 significant digits, uses scientific notation as needed and displays signed zero as 0. Ordinary floating-point roundoff and arithmetic underflow to zero are possible. Integer accuracy degrades above 2⁵³.
- Factorials accept whole numbers from 0 through 170. Negative bases require integral exponents. Zero to a nonpositive power is rejected. Logs require positive inputs. Direct trig arguments are limited to magnitude 10,000 in either unit. Tangent rejects poles and nearby angles with absolute cosine below 2 × 10⁻¹².
- Long terms can extend past the browser's right edge. Select one to edit the entire original input.

## Tests

From the repository root, run the calculation suite without a display and the XPCE suite on a private Xvfb server.

```sh
swipl -s prolog/tests.pl -g run_tests -t halt
(
    set -eu
    unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET
    XDG_RUNTIME_DIR=$(mktemp -d)
    export XDG_RUNTIME_DIR SDL_VIDEODRIVER=x11 XDG_SESSION_TYPE=x11
    trap 'rmdir "$XDG_RUNTIME_DIR"' EXIT
    xvfb-run -a -s '-screen 0 1280x960x24 -nolisten tcp' \
      swipl -s prolog/gui_tests.pl -g run_tests -t halt
)
```

The GUI test checks focus, editing, single commits, exact term labels, correction after division by zero, switching to radians, recall and widget bounds. The launcher was also exercised under private Xvfb from the repository and an isolated project copy using pointer clicks, keyboard input and Ctrl+Q.

## Implementation references

https://www.swi-prolog.org/packages/xpce/index.md

https://www.swi-prolog.org/pldoc/man?section=DCG
