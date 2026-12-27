# BEAM 32

BEAM 32 is a scientific desk calculator written in Erlang with OTP wx. Type
`2 + 3 * 4 Enter` to see **20**. The waiting register changes from `2 +` to
`5 ×` as soon as you press the multiplication key.

## Build and run

Use a graphical Arch Linux x86-64 session with Erlang/OTP and wx installed.
The project uses only OTP applications, native wxWidgets and shell tools.
There are no dependency downloads or generated resources to fetch.

| Purpose | Arch packages and tested versions |
| --- | --- |
| Build and launch | erlang-core and erlang-wx 29.2.1-2, including erl, erlc and wx 2.7.1 |
| Native controls | wxwidgets-gtk3 and wxwidgets-common 3.4.0-2, gtk3 3.24.52-2 |
| Scripts | bash 5.3.20-1 and coreutils 9.12-3 |
| Unit and mailbox tests | erlang-eunit 29.2.1-2 (EUnit 2.11) |
| Private GUI test | xorg-server-xvfb 26.1.0-4 and xdotool 4.20260303.1-1 |

From the museum root, run

```sh
./erlang/build.sh
./erlang/bin/calc-gui
```

From inside a standalone copy, use `./build.sh` and `./bin/calc-gui`.
The build prints the launcher path on success. Keep the adjacent `bin/ebin`
directory with the launcher. The VM uses two schedulers and exits when the
frame closes.

## Controls

| Keys | Action |
| --- | --- |
| 0–9 and `.` | Enter a number. A second decimal point is ignored. |
| `+` `-` `*` `/` `^` | Add, subtract, multiply, divide or raise to a power |
| Enter, keypad Enter or `=` | Finish the pending calculation |
| Backspace, Delete, Escape | Remove the last typed character, clear entry (CE), clear calculation (AC) |
| N | Change the sign, including while entering a fraction |
| P, E, `!` | π, Euler’s number, factorial |
| D, R | Select degrees or radians |
| S, M | Store (MS) or recall (MR) |
| Tab, Shift+Tab, Space | Navigate the native keys and press the focused key |
| Ctrl+Q | Close the window |

Click any key. The first row selects the angle mode and manages one
memory register. **M+** adds to memory, **MC** clears only memory and the
MEM lamp shows when a value is stored. The function rows expose both
directions of all three trigonometric functions, square, square root,
reciprocal, natural log (`ln`), base-10 log (`log`), exponential, constants,
factorial, power, sign and backspace. No shift layer is required.

- Execution is left to right. A second operator replaces the first while
  waiting for a right operand. Equals without a complete pair has no
  arithmetic effect. Repeated equals leaves the result unchanged.
- After equals, type an operator to keep calculating or a digit to start
  fresh. A unary key acts on the displayed number and supplies its result
  as the current operand. Backspace edits only manually typed entries.
- DEG is the initial mode. It interprets inputs to sin, cos and tan in
  degrees and returns inverse angles in degrees. RAD uses radians in both
  directions. Switching mode leaves the current value alone.
- CE resets just the entry to zero. AC clears the pending operation and
  last result too. Both preserve memory and the selected angle mode.
- Try `7 * 8 Enter S / 0 Enter`. The error leaves `56 ÷` waiting. Press
  Delete and then M to recall 56. Enter now returns 1.

## Design and limits

The 550 × 716 client area is fixed to keep key groups aligned. A dark
instrument panel separates the accumulator, memory and angle lamps from
the two smaller register lines. Amber marks the waiting operation. An
error temporarily replaces the last-operation line while preserving the
registers. The window title repeats the current value or diagnostic and
mode. Native wx buttons keep toolkit focus and keyboard navigation.

One Erlang process owns the frame. Its receive loop matches button and
close records and the commands sent by a character hook. The hook consumes
Return so the focused button does not fire a second time. Unhandled keys
pass through to wx. The calculation module uses pure record transitions
and never evaluates input as code.

Entry accepts 15 digits including leading zero before a decimal point.
Results and memory use IEEE 754 binary64. The display rounds to 12
significant digits and uses scientific notation for decimal exponents
outside −6 through 11. Rounding never feeds back into calculations.
Ordinary floating-point approximation and cancellation apply.

Only real values are supported. Factorial accepts integers from 0 to 170.
Zero to a nonpositive power, fractional powers of negative numbers, invalid
logarithms, roots and inverse angles, division by zero and overflow raise
diagnostics. Multiply, divide, power and exponential also report underflow
when a mathematically nonzero result becomes zero. Direct trigonometric
input is bounded to ±10⁹ in the selected unit. Nonzero quarter turns within
10⁻¹⁴ of a multiple are treated as exact, including undefined tangent at
odd quarter turns.

## Tests

```sh
./erlang/test.sh
./erlang/test-gui.sh
```

Both scripts rebuild first. EUnit exercises arithmetic, recovery, key
mapping and the production mailbox loop, including close with a pending
operation. The GUI script starts its own Xvfb display with a private home
and runtime directory, forces GTK onto X11 and checks the launcher's PID
before sending clicks and keystrokes. It verifies results through the
window title and closes through wx. On the tested system GLib sometimes
reports an ECHILD warning at startup. The window, input checks and clean
exit still succeed.

## OTP references

https://www.erlang.org/doc/apps/wx/chapter.html

https://www.erlang.org/doc/apps/wx/wxEvtHandler.html

https://www.erlang.org/doc/apps/wx/wxKeyEvent.html
