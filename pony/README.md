# Relay · Pony scientific calculator

Relay is a desktop calculator for Arch Linux x86-64. Every keystroke becomes
a typed Pony command. A paper roll on the left shows the last eleven commands
in order, with consecutive digits grouped into one input line. The line number
shows the last two digits of the count. Green bands mark equals. On the right,
a bright display keeps the pending operation above the current number. The
blue operator column, pale digit block and orange AC and equals keys separate
the most common actions by touch target and colour.

## Build and run

From the repository root, run the following in a graphical session.

```sh
./pony/build.sh
./pony/bin/calc-gui
```

The executable is a native Pony application. The build uses the Pony standard
library and links to the system SDL2 compatibility layer and SDL2_ttf. It
downloads nothing. The only runtime files needed beyond the binary and shared
libraries are DejaVu Sans and DejaVu Sans Mono, regular and bold, in
`/usr/share/fonts/TTF/`. The fixed client area is 880 × 610 pixels. The SDL
event layout and by-value colour ABI target little-endian x86-64 Linux.

### Arch packages used

| Purpose | Tested versions |
| --- | --- |
| Compiler and build | ponyc 0.78.2, bash 5.3.20, pkgconf 3.0.11, coreutils 9.12 |
| Video, text and fonts | sdl2-compat 2.32.76, sdl3 3.4.22, sdl2_ttf 2.24.0, ttf-dejavu 2.37+18+g9b5d1b2f |
| GUI tests only | xorg-server-xvfb 26.1.0, xorg-xauth 1.1.5, xorg-xdpyinfo 1.4.0, xdotool 4.20260303.1, util-linux 2.42.4 |

## Calculate

Type `2 + 3 * 4 Enter`. The multiply command first adds 2 and 3, so the
pending line becomes `5 ×`. Enter returns **20**. Another operator continues
from 20. A digit begins a new number. Enter again leaves the result unchanged.
When waiting for a right operand, pressing another operator replaces the
pending one and Enter leaves it waiting.

Click a function to apply it to the displayed value. The inverse trig functions
have dedicated buttons under sin, cos and tan. For example, enter `30` and
press **sin** in DEG to get 0.5. Press **asin** to get 30 again. In RAD the
same inverse of 0.5 returns π/6. Mode changes affect subsequent trig operations
and leave the displayed number intact. AC preserves the mode.

| Key | Action |
| --- | --- |
| Digits, decimal point or comma | Enter a decimal number |
| `+`, `-`, `*` or `x`, `/`, `^` | Add, subtract, multiply, divide or raise to a power |
| Enter or `=` | Evaluate |
| Backspace | Remove the last character of a typed entry |
| Delete / Esc | Clear the current entry / clear the calculation and tape |
| F9 | Toggle sign |
| D / R | Degrees / radians |
| P / E | π / Euler's number |
| S, C, T | Sine, cosine, tangent |
| Shift with S, C, T | Inverse sine, cosine, tangent |
| `!` | Factorial |
| Tab / Shift+Tab, Space | Move the focus ring forward / backward, activate focused key |
| Ctrl+Q | Close |

The numeric keypad supports digits, decimal, arithmetic and Enter. Shifted
punctuation assumes a US keyboard. Click **x²**, **√x**, **1/x**, **ln**,
**log** (base ten) or **eˣ** for the remaining functions. A pressed key flashes
for 145 ms. Only Backspace repeats when held.

## Error handling and precision

A failed operation turns the display amber, names the error and leaves the
operands in place. For example, after `9 / 0 Enter`, press Delete, 3, Enter
to get 3. A digit after a fault replaces the entry. Backspace can still
correct a typed operand. It cannot edit a computed result.

- Entry accepts 16 characters including the decimal point. A sign can also
  be applied after entry. Additional digits and repeated points are ignored.
- Arithmetic uses binary64. Computed results display up to 12 significant
  digits, switching to scientific notation for large or small magnitudes.
  Subsequent operations use the stored binary64 value. Ordinary rounding
  and underflow to zero are possible. Nonfinite results are rejected.
- Factorial accepts integers from 0 to 170. Negative bases require integer
  exponents. Zero to a nonpositive power is undefined here.
- Direct trig accepts magnitudes up to one billion quarter-turns. Within
  1e-15 relative distance of a whole quarter-turn the engine uses the exact
  axis value, rejecting tangent at odd quarter-turns.

## Tests

From the repository root, run the build first and then the native checks.

```sh
cd pony
ponyc -V0 -o bin -b engine-tests tests
./bin/engine-tests --ponymaxthreads=2
./tests/gui.sh
```

The GUI script starts a private Xvfb server with an automatically assigned
display and temporary X authority and runtime directory. It targets Relay's
window by process ID, checks the title after keyboard and pointer commands,
and requires a clean exit. Cases include rapid input followed by clear,
angle switching, correction, errors, long results and tape rollover. The
renderer checks glyph availability and measured text width during drawing.

## Implementation notes

The main actor waits for confirmed pinning before opening SDL and checks
the SDL thread ID on each timer message. Each tick processes up to 64 events
in FIFO order and redraws only when needed. The actor owns the mutable
calculator and renders its current state directly. A delayed tick carries
no stored result that could replace a later clear. Text surfaces and textures
are released during drawing. Closing disposes the timer service, closes the
fonts, destroys the renderer and window, shuts down TTF and SDL and releases
the pin.

Reference material for actor pinning, SDL event affinity and SDL examples

https://stdlib.ponylang.io/actor_pinning--index/

https://wiki.libsdl.org/SDL2/SDL_PollEvent

https://github.com/xyproto/sdl2-examples
