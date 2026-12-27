# Pip 35

A pocket scientific calculator in Haxe and OpenFL for Arch Linux x86-64.
Pip uses the Neko desktop target and Lime's native window. It runs offline.

## Build and launch

The tested build uses Bash 5.3, coreutils 9.12, Haxe 4.3.7 with Haxelib 4.1.1,
Neko 2.4.1, fontconfig 2.18.4 and DejaVu 2.37. Install the Arch packages
`bash coreutils haxe neko fontconfig ttf-dejavu` and have a graphical session
with X11 or XWayland available. From the repository root run

```sh
./haxe/build.sh
./haxe/bin/calc-gui
```

In a standalone copy of this directory run `./build.sh` and `./bin/calc-gui`.
Keep the files in `bin/` together. The launcher changes to its own directory so
that the Neko executable can load the local Lime library.

The first build needs Internet access to https://lib.haxe.org/ and its
download mirrors. It installs OpenFL 9.6.0, Lime 8.4.0, native-desktop 1.2.2,
native-ipc 1.0.0, StageWebView 1.1.2 and wsproto 1.2.0 under `.haxelib/`.
Versions are pinned in `dependencies.txt`. Lime declares StageWebView as a
dependency. The calculator disables web views. Allow about 350 MiB for
the local library repository plus room for the downloads and build products.
Subsequent builds reuse the same libraries. Lime's configuration and the
latest dependency installation log stay under `build/`.

## Using the keys

Try **2 + 3 × 4 =**. Pressing × already gives 5, so the result is **20**.
Operations execute left to right. A second operator before the next entry
replaces the pending operator. The top line shows the left operand and
operation. Equals waits for a right operand. Repeating equals leaves the
answer alone. Use an operator to continue or type a digit to start over.

Functions act on the displayed number. For example, type **81** and press
**√x** to get **9**. Select **D/R** to change between degrees and radians.
The display starts in DEG. Trig functions read that unit and inverse functions
return that unit. Switching units keeps the existing number. Press **INV** to
switch sin, cos and tan to asin, acos and atan. The gold keys and INV indicator
stay active until another INV or AC. In DEG, **0.5 INV asin** gives **30**.

| Action | Keyboard |
| --- | --- |
| Number and decimal | 0–9, period or comma, including number pad |
| Add, subtract, multiply, divide, power | +, − (hyphen), *, /, ^ or use X for multiply |
| Equals | Enter or = |
| Change sign | N or F9 |
| Remove last digit | Backspace |
| Clear entry, clear calculation | Delete for CE, Escape for AC |
| Angle unit, inverse mode | D, I |
| Sine, cosine, tangent | S, C, T |
| Square, square root, reciprocal, factorial | Q, R, U, F or ! for factorial |
| π and e | P, E |
| Natural log, base-10 log, exponential | L, G, B |
| Move gold focus ring, activate key | Arrows, Tab or Shift+Tab, then Space |
| Close | Ctrl+Q or window close button |

Shortcuts assume a US keyboard layout. Holding a key produces one action.
Release the pointer over the original key to activate it. Drag off to cancel.
Losing window focus cancels held controls. Backspace edits typed digits and
clears a completed result. CE zeros just the entry. AC resets the operation
and INV while retaining the angle unit.

## Limits and recovery

The calculator uses real, double-precision Haxe Floats. Enter up to 14
digits including the leading zero for a fraction. Computed results round to
nine significant digits, with scientific notation below 0.0001 or from
1 billion in magnitude. Only the readout rounds. A nonzero stored result
must have magnitude from 1e−300 through 1e300. Binary floating-point
roundoff can affect comparisons and the last displayed digit.

Factorial accepts integers from 0 through 166. Direct trig accepts magnitudes
up to 1e9 in the current unit. Quarter turns are recognized within a relative
tolerance of 4e−16. Tangent rejects odd quarter turns. Powers use real
floating-point exponentiation and reject zero raised to a nonpositive power.
There is no complex mode or exponent entry.

A red message identifies a failed calculation. The registers retain their
values, including the pending left operand. For example, after **8 ÷ 0 =**,
type **2 =** to recover **4**. Backspace can correct a typed operand.
Use CE to replace it with zero or AC to start over.

## Implementation and verification

OpenFL's display list lets each key carry its own raised face, colored side
and legend. The four-point glint on the case repeats on active keys and the
inverse indicator. The dark lower deck separates number entry from the
scientific rows. A wide monospaced readout shrinks for long values.
The 480 × 680 logical panel scales uniformly inside a resizable window
with a 360 × 510 minimum. The same transform maps pointer events back
into panel coordinates via `globalToLocal`.

OpenFL references used for the display list and stage resizing

https://www.openfl.org/

https://api.openfl.org/openfl/display/DisplayObject.html

https://api.openfl.org/openfl/display/Stage.html

Run the following in this directory. The interpreter suite needs only Haxe.
Build first for the window tests.

```sh
haxe test.hxml
./tests/gui.sh
```

The window test adds Arch packages `xorg-server-xvfb xorg-xauth xorg-xdpyinfo
xorg-xwininfo xdotool dbus util-linux gawk`. Tested with Xvfb 26.1.0,
xdotool 4.20260303.1 and D-Bus 1.16.6. The test starts an authenticated
private Xvfb, checks it with xdpyinfo, and uses a dedicated home, runtime
directory and session bus. The packaged application reports display-list
properties to a temporary text log when the test sets `PIP_VERIFY_WINDOW=1`.
The script checks the window, labels, focus, geometry, clicks, keyboard,
error recovery, resizing and close without capturing images.

The 57 model checks passed in the interpreter and Neko. The window suite
passed at 480 × 680, 840 × 680, 360 × 820 and 360 × 510.
