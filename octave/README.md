# Phase

A single-window scientific calculator built with GNU Octave and Qt. The
`>>` line accepts an editable scalar expression. The separate `ans =` line
keeps the complete result visible while the editor scrolls. A blue curve and
an orange point show the last sine or cosine sample. Direct and inverse
trig keys occupy adjacent rows so no shift key is necessary.

## Build and launch

Tested on Arch Linux x86-64 with these packages and their normal dependencies.

| Purpose | Arch packages and tested versions |
| --- | --- |
| Runtime and build | `octave` 11.3.0-1 with Qt graphics, `qt6-base` 6.12.1-2, `ttf-dejavu` 2.37+18+g9b5d1b2f-8, `bash` 5.3.20-1, `coreutils` 9.12-3 |
| GUI checks | `xorg-server-xvfb` 26.1.0-4, `xorg-xauth` 1.1.5-1, `xdotool` 4.20260303.1-1, `util-linux` 2.42.4-1 |

No dependencies are downloaded during build or launch. A graphical desktop
with room for a fixed 640 × 642 logical pixel figure plus window decorations
is required for interactive use.

From the repository root, run

```sh
./octave/build.sh
./octave/bin/calc-gui
```

Inside a standalone copy of this directory, use `./build.sh` and
`./bin/calc-gui`. The build runs the scalar and console tests before
installing the launcher and its Octave functions together in `bin/`.
Rebuild after changing the source.

## Try it

1. In **DEG**, type `cos(60)` and press Enter. The orange point is at
   (60°, 0.5). The answer is 0.5.
2. Click **RAD**. The axis and marker switch to radians. The committed
   expression clears and the answer stays available. Use the keys
   **cos**, **π**, **÷**, **3**, **)**, **=** to evaluate `cos(pi/3)`.
3. Type `*8` and press Enter. The calculator continues from the full
   value of Ans, giving 4. Type `2*sin(pi/6)` for a new calculation.
   The answer is 1 and the plotted sample is 0.5.

The selected unit applies to trig arguments and inverse trig results.
An unfinished expression remains editable when switching units. The graph
starts at `sin(0)`, tracks the last completed sine or cosine call in a
successful calculation and keeps that sample through other operations.
The figure reuses one set of axes and three line handles.

## Key map

| Action | Input |
| --- | --- |
| Evaluate | Enter or the **=** button |
| Correct | Click the editor to use Qt selection, arrows, Backspace, Delete, cut and paste. The **DEL** button removes the last character. |
| Clear entry | Escape or **C**. Ans survives errors and clearing. |
| Continue | After a result, use an operator to continue from Ans. A digit starts fresh. Clear before typing a new leading minus. |
| Arithmetic | `+`, `-`, `*`, `/`, `^`, `!`, parentheses. The editor also accepts `−`, `×`, `÷`. |
| Numbers | Decimal point and scientific notation such as `1.2e-3`. The **EE** key appends `E`. |
| Constants | `pi` or `π`, `e`, `Ans` (initially zero) |
| Scientific | `square(x)`, `sqrt(x)`, `inv(x)`, `factorial(x)`, `ln(x)`, `log10(x)` or `log(x)`, `exp(x)` |
| Trigonometry | `sin(x)`, `cos(x)`, `tan(x)`, `asin(x)`, `acos(x)`, `atan(x)` |
| Close | Ctrl+Q or close the figure |

Keypad functions append the opening parenthesis. Supply the argument and
press **)**. The **x²** key appends `^2`, **xʸ** appends `^` and **x!**
appends `!`. Powers group right and precede unary signs, so `-2^2` gives
−4. Put negative bases in parentheses. Use explicit multiplication.

## Limits and checks

Expressions use a bounded parser with a 384-byte input limit and at most
40 nested parser levels. Names are case-insensitive. Only real finite
double-precision values are accepted. The result uses up to 15 significant
digits with scientific notation as needed. Ans retains the unformatted
value. Underflow can round to zero. Factorials accept integers 0 through
170. Angles are limited to one million turns. Tangent rejects odd quarter
turns within two floating-point spacings in degrees. Errors leave the
entry available for correction and preserve the previous answer and plot.

From this directory, run

```sh
./build.sh
./tests/window.sh
```

The GUI check creates a private Xvfb server and temporary profile. It
checks marker positions, reused axes, label extents and clean close through
Octave. It also drives the packaged launcher with xdotool, checking mode
changes, keyboard continuation, pointer entry, error correction and clear.

Octave references

https://docs.octave.org/latest/UI-Elements.html

https://docs.octave.org/latest/Uicontrol-Properties.html
