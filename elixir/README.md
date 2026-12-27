# Ledger · Elixir and OTP wx

Ledger is a desktop scientific calculator for Arch Linux x86-64. A dark plum
strip holds six numbered receipts next to an editable expression and a large
result. The native scientific keys sit above the number pad so every inverse
function stays visible. The minimum window measured 742 × 558 pixels on the
tested X11 display.

## Build and launch

Install Elixir with Mix, Erlang/OTP with its wx binding, and GTK3 wxWidgets.
A graphical desktop is required to launch Ledger. The build uses a POSIX shell
and standard core utilities. The Mix project targets Elixir 1.18 or newer in
the 1.x series. It has no Hex, Git or other downloaded dependencies.

The tested Arch packages were `elixir` 1.20.4-1 (Mix 1.20.4), `erlang-core`
and `erlang-wx` 29.2.1-2 (OTP 29, wx 2.7.1), and `wxwidgets-gtk3` 3.4.0-2.

From the repository root, run

```sh
./elixir/build.sh
./elixir/bin/calc-gui
```

The launcher loads the local production build under `_build/prod`. Keep that
directory beside `bin` and rebuild after moving the source to another machine.
For development, `cd elixir` and run `mix run -e 'Ledger.run()'`.

## Using the desk

Try `sqrt(3^2+4^2)*sin(30)` in the initial DEG mode. Press Enter to get
`2.5` on receipt #01. Type `*4` and press Enter again for `10`. The ↩ button
on #01 restores the unrounded result to Ans. Hover over a receipt value for
the original expression and the stored number.

| Key or control | Action |
| --- | --- |
| Digits, `.`, `E` | Enter a decimal or scientific number such as `1.2E-3`. |
| `+ - * / ^` | Add, subtract, multiply, divide, raise to a power. The editor also accepts `− × ÷`. |
| `(`, `)` | Group operations or delimit function arguments. Write multiplication explicitly, as in `2*pi`. |
| `pi` or π, `e`, `Ans` | Insert a constant or the retained answer. Ans starts at zero. |
| `sq`, `sqrt`, `inv`, `fact` | Square, square root, reciprocal, factorial. Postfix `!` also works. |
| `ln`, `log10`, `exp` | Natural logarithm, base-10 logarithm, exponential. |
| `sin`, `cos`, `tan`, `asin`, `acos`, `atan` | Trigonometric and inverse functions. |
| Enter or = button | Evaluate and select the submitted expression. |
| Arrows, Backspace, Delete, Ctrl+A/C/X/V | Use native caret, selection and clipboard editing. The ⌫ button removes a selection or the preceding character. |
| Escape or CE | Clear the editor while keeping Ans and receipts. |
| Ctrl+Q or close window | Shut down the window and application. |

Function buttons insert a name and opening parenthesis. Supply the argument
and closing parenthesis, for example `inv(sqrt(16))`. Names are case-insensitive.
Powers group right to left and bind more tightly than a leading sign.

After success, typing a digit starts fresh and a leading operator continues
from Ans. Press Escape first to start a new negative number. After a failed
calculation the expression remains editable and the previous answer is safe.
Click DEG or RAD to switch both the input units of trigonometric functions and
the output units of inverse functions. Existing receipts keep their original
units. Recalling a number leaves the current angle setting in place.

## Implementation and limits

One supervisor starts a calculation GenServer and a window GenServer. The
window owns the wx environment. Enter selects the submitted text synchronously
so a second calculation can start immediately. The session processes commands
in order, including recalls. Closing the window releases wx and stops the
supervision tree. Receipts live only in memory.

A Pratt parser handles the supported grammar directly. Input is limited to
512 characters and 40 nested expression levels. Arithmetic uses real binary64
numbers, with roughly 15–16 significant decimal digits and a maximum magnitude
near 1.8 × 10^308. Underflow can round to zero. The display rounds to 12
significant digits and uses scientific notation below 10^-5 or from 10^12.
Factorials accept integers from 0 to 170. Zero to a nonpositive power and
fractional powers of negative bases are rejected.

Degree arguments are reduced modulo 360. Radian arguments to forward
trigonometric functions are limited to an absolute value of 10^12. Quarter
turns within a relative tolerance of 4 × 10^-16 count as exact, so tangent
at odd quarter turns returns an error. Very large angles lose precision.

## Tests

Run these commands inside `elixir/`. The ExUnit tests need no display.

```sh
mix format --check-formatted
mix test --warnings-as-errors
./build.sh
./test/gui.sh
```

The optional Bash test uses `xorg-server-xvfb` 26.1.0-4,
`xorg-xdpyinfo` 1.4.0-1 and `xdotool` 4.20260303.1-1. It starts and verifies
a private X11 display, forces wxGTK to use X11, and uses a temporary profile.
It checks rapid entries, pointer operations, recall, error correction, angle
switching and process exit. Click positions assume the tested default GTK font
and scale.

## References

https://hexdocs.pm/elixir/GenServer.html

https://www.erlang.org/doc/apps/wx/wx_object.html

https://www.erlang.org/doc/apps/wx/wxTextCtrl.html
