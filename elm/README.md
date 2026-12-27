# Step · Elm / 42

Step is a scientific calculator that exposes the history of its state. The teal
step marks the exact snapshot the next message acts on. Its neighbors show
recent expressions or results and their angle units. Select a neighbor to
travel to that step. The dark display keeps the editable expression, the
working answer and the preview together. The three inverse trig keys sit
directly below their forward functions, so there is no hidden shift state.

## Build and run

Use Arch Linux x86-64, Bash, coreutils, diffutils, Node.js 22.12 or newer
through nvm, and npm with package lifecycle scripts enabled. The NW.js
desktop runtime needs a graphical session, GTK 3, NSS, libcups, ALSA, Mesa,
D-Bus and the X11 client libraries. DejaVu Sans Mono is the preferred font.

From the repository root, build and then open the desktop window.

```sh
./elm/build.sh
./elm/bin/calc-gui
```

Inside an independent copy use `./build.sh` and `./bin/calc-gui`. Keep
`node_modules` next to `bin`. A clean build uses npm ci to download the
locked dependencies, including the Elm compiler and the NW.js binary.
Elm downloads its packages to `.elm-home`. The first build needs Internet
access and a few hundred MB of free disk. If a download fails, run the build
again. Subsequent builds reuse unchanged installations. The launcher opens
the local HTML with Node integration disabled, without a server or network
connection. Only the Elm initialization call is inline in HTML.

Tested on Arch x86-64 with Node.js 26.15.1, npm 11.21.3, Bash 5.3.20,
Elm 0.19.1 (npm 0.19.1-6), elm/browser 1.0.2, elm/html 1.0.0,
elm-test 0.19.1-revision17 and NW.js 0.123.0.

## Working with Step

Start in DEG. Type `1+2` and press Enter. The preview becomes a committed
answer of 3. Press Ctrl+Z to return to the editable expression. Backspace,
4 and Enter give 5. The first edit discarded the old redo branch.
Type `/2` and press Enter to get 2.5 using `Ans`. Clear and try
`asin(0.5)` in DEG for 30, or `cos(pi)` in RAD for −1.

| Control | Action |
| --- | --- |
| Digits, decimal point, e or E | Enter numbers such as `-.25` and `1e-3`. Use explicit multiplication for `2*e`. |
| `+ - * / ^`, parentheses, `!` | Arithmetic, grouping and postfix factorial. Unicode − × ÷ also work. |
| Enter or = | Commit the expression. Enter or Space activates a focused button. |
| Escape or AC | Clear the expression. The mode and stored answer survive. |
| Arrows, Home, End, Backspace, Delete, Ctrl+A/C/V/X | Native editing and selection in the expression field. Tab goes to the selectable result. |
| Ctrl+Z, Ctrl+Shift+Z or Ctrl+Y | Move backward or forward. Undo and Redo also flank the timeline. |
| DEG, RAD | Choose input units for trig and output units for inverse trig. The preview responds immediately. Changing mode leaves a committed answer unchanged. |
| π, e, Ans | Constants `pi`, `e` and the last successful answer, initially zero. |

Use `sq`, `sqrt`, `inv`, `fact`, `ln`, `log10` (or `log`), `exp`,
`sin`, `cos`, `tan`, `asin`, `acos` and `atan` with parentheses. Names are
case insensitive. For example, `sqrt(sq(3)+sq(4))` is 5. The function keys
insert the name and opening parenthesis. Close the argument with `)`.
The x! key appends `!`. Keypad edits append at the end, and ⌫ removes the
last character. Use the text field for edits elsewhere.

At the end of a committed expression a digit starts over, an operator continues
from Ans and a function key wraps Ans. Move the caret inside the expression or
undo to edit the original. After an error the expression stays editable and
Ans keeps its previous value. There are up to 64 undo steps, with five
snapshots visible at a time. Closing the window ends the session.

## Engine and limits

The pure update in `src/Lab.elm` keeps two immutable lists around a present
snapshot. `src/Main.elm` uses Browser.element, document keyboard subscriptions
and semantic HTML controls. Native input owns ordinary typing while local
event handlers intercept calculator shortcuts. `src/Engine.elm` reads decimal
tokens and evaluates a precedence grammar. Powers group right and bind more
tightly than signs, so `-2^2` gives −4. Factorial binds before powers.
Limit input to 256 UTF-16 code units and 32 recursive expression levels.

The engine uses binary64 real arithmetic. Ans retains working precision.
The readout rounds the shortest decimal representation to 12 significant
digits, rounding a discarded 5 upward in magnitude. It switches to scientific
notation below 0.0001 or at 10¹² and renders signed zero as 0. Integer
precision is limited above 2⁵³. Tiny results can underflow to zero and
trigonometry can leave small residuals. Factorial accepts 0 through 170.
Nonfinite results, invalid real domains, division by zero and zero to a
nonpositive power are errors. Tangent rejects magnitudes above 10⁹ radians
and values whose absolute cosine falls below the larger of 10⁻¹² and
10⁻¹⁵ times the absolute angle in radians.

## Tests

After building, run the Elm suite and the packaged GUI check from the root.

```sh
./elm/test.sh
unshare --user --map-current-user --net ./elm/tests/private-x11.sh ./elm/bin/calc-gui
```

The second command adds a disconnected network namespace on machines allowing
unprivileged user namespaces. The script can also run directly. It starts
a private authenticated Xvfb and D-Bus session with a temporary home and
runtime directory. It checks display readiness before launching the app.
The test uses xdotool and a small test-only GTK/X11 client to read clipboard
text and send a window-manager close request. Results are text only.

GUI test prerequisites on Arch include util-linux, xorg-server-xvfb (tested
26.1.0), xorg-xauth (1.1.5), xorg-xdpyinfo (1.4.0), xdotool (4.20260303.1),
dbus (1.16.6), gcc (16.2.1), pkgconf (3.0.11), gtk3 (3.24.52) and libx11
(1.8.14). The Elm runner limits its worker pool and compiler to two jobs.

Verification covered 77 passing Elm tests and offline GUI checks at 580×740
and 480×610, both here and in an independent copy. Checks included focus,
keyboard and pointer entry, branching after undo, division error correction,
both angle units, single activation of a focused scientific key and clean exit.

## References and dependency sources

https://guide.elm-lang.org/architecture/

https://package.elm-lang.org/packages/elm/browser/1.0.2/Browser

https://package.elm-lang.org/packages/elm/html/1.0.0/Html-Events

https://docs.nwjs.io/References/Manifest%20Format/

https://registry.npmjs.org/

https://dl.nwjs.io/

https://package.elm-lang.org/

https://github.com/elm/
