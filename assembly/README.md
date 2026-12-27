# Register 04

An x86-64 assembly scientific calculator for Arch Linux. The four bars at the
top mirror the register file. Three narrow rows show T, Z and Y. The wide,
reversed X row shows the next operand or result. The keypad separates science
functions, digits, arithmetic and stack controls. Inverses have dedicated keys
directly below their forward functions.

One Xlib window owns a 568 × 742 pixel drawing surface. Its minimum and
maximum size hints match. Xlib draws the rectangular keys, borders and cursor
on a pixmap, then copies each complete frame into the window. Xft measures
the loaded fonts to align UTF-8 legends and right-justify the numbers. A
filled square indicates keyboard focus. The angle selector stays visible
during edits and errors.

## Build and run

From the repository root on Arch Linux x86-64, with a 24-bit TrueColor X11
display available for the GUI, run

```sh
./assembly/build.sh
./assembly/bin/calc-gui
```

The build runs from any directory, takes its sources from beside the script
and prints the absolute executable path on success. The binary has no
project data files to locate. All dependencies are system packages. There
are no build-time downloads.

| Purpose | Arch packages and tested versions |
| --- | --- |
| Build | bash 5.3.20, coreutils 9.12, nasm 3.02, gcc 16.2.1, binutils 2.47 |
| Runtime | glibc 2.44 (including libm), libx11 1.8.14, libxft 2.3.9, fontconfig 2.18.4, ttf-dejavu 2.37 |
| Additional GUI test tools | xorg-server-xvfb 26.1.0, xorg-xauth 1.1.5, xorg-xdpyinfo 1.4.0, util-linux 2.42.4, xdotool 4.20260303.1 |

## Using the stack

Try **2 ENTER 3 ENTER 4 × +**. The first two entries put 2 in Y and 3
in X. Typing 4 previews that number in X with the earlier values above it.
Multiplication consumes 3 and 4 and leaves 12 below 2. Addition gives 14.
For subtraction, division and powers, Y is the left operand and X the right
operand. **8 ENTER 2 SWAP ÷** therefore gives 0.25.

- ENTER commits the edit. Without an edit it duplicates X, or reports
  underflow when the stack is empty. The initial zero is a placeholder.
- A white cursor follows uncommitted digits. The counter tracks committed
  values. A function uses an edit once. A constant after a number pushes
  both the number and the constant.
- The stack retains the newest four values. Typing at capacity temporarily
  hides T. A binary operation with pending input still keeps all four
  levels after consuming its arguments. A successful fifth push drops T.
- SWAP exchanges X and Y. DROP cancels the current edit or pops X.
  CLEAR resets the stack and edit while preserving the angle mode.
- A failed operation preserves the edit and every committed value. For
  example, after **8 ENTER 0 ÷**, use **Backspace 2 ÷** to obtain 4.
  With an already committed zero, use DROP to remove it first.

## Keyboard

All calculator actions also have clickable keys. Shortcuts are case-sensitive.

| Keys | Action |
| --- | --- |
| `0`–`9`, `.` | Enter a decimal number |
| `n` or `~` | Toggle the sign of the edit or X. On an empty stack it starts a negative entry. |
| Backspace or Delete | Correct the pending entry |
| Enter, `w`, `k` | Commit or duplicate, swap, drop |
| Escape or `c` | Clear |
| `+`, `-`, `*`, `/`, `^` | Arithmetic and Y raised to X |
| `q`, `v`, `i`, `!` | Square, square root, reciprocal, factorial |
| `p`, `e` | Push π or Euler's number |
| `l`, `g`, `E` | Natural log, base-10 log, exponential |
| `s`, `o`, `t` | Sine, cosine, tangent |
| `S`, `O`, `T` | Inverse sine, cosine, tangent |
| `d`, `r` | Degrees (startup mode), radians |
| Ctrl+Q | Close the window |

Forward trig reads the selected unit. Inverse trig returns that unit.
Changing modes leaves all numbers unchanged. For example, in DEG, **30 sin**
gives 0.5 and **asin** returns 30. In RAD, **π cos** gives −1.

## Precision and limits

- Entry accepts up to 15 characters including a decimal point, plus a
  separate sign. No exponent input or expression parser is provided.
- The engine uses SSE2 binary64 and libm. A 32-byte output buffer holds
  up to 14 significant digits, with scientific notation selected by
  `%.14g`. Calculations continue with the stored binary64 values.
- Factorials accept integers 0 through 170. Zero to a nonpositive power,
  invalid real domains, division by zero, overflow and floating-point
  underflow signals are errors. Large integers and factorials can round.
- Forward trig accepts radians up to 10⁸ in magnitude. Tangent rejects
  odd quarter-turns, using a tolerance of twice binary64 machine epsilon
  times the input magnitude in RAD. Degree inputs reduce modulo 360.
- The X11 data layout and floating-point exception masks target Linux
  x86-64. The window uses fixed pixels and assumes the listed fonts.

## Tests

After building, run

```sh
./assembly/bin/calc-gui --self-test
./assembly/test-x11.sh
```

The first command runs 55 assembly cases against the production dispatch
routine and checks output formatting without opening a display. The second
starts an authenticated Xvfb on a server-selected free display, disables
Wayland, uses a private runtime directory and exercises keys, clicks, error
recovery, maximum entry length, remapping, resizing and window shutdown.
It reads the live X window title for results. It requires permission to
create local X11 sockets.

## Implementation references

https://www.nasm.us/doc/nasm13.html

https://www.x.org/releases/current/doc/libX11/libX11/libX11.html

The matching installed headers are `X11/Xlib.h`, `X11/Xutil.h` and
`X11/Xft/Xft.h`.
