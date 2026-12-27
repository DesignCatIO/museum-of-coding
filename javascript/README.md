# Fold

Fold is a JavaScript scientific calculator for an Arch Linux x86-64 desktop.
A ruled tape keeps expressions, angle units and results together. Its orange
margin marks the selected line. The dark function strip keeps inverses directly
below their forward functions, leaving the large light keys for number entry.
The display previews each edit. An ellipsis means Fold needs more input or a
correction. Press Enter to see the diagnostic.

## Build and run

Use the active nvm Node and npm, a POSIX shell, coreutils and an ordinary
graphical session with user namespaces available for Electron's sandbox.
Electron's npm package needs Node 22.12 or newer. Tested with Node 26.15.1,
npm 11.21.3 and Electron 45.8.2.

On the tested Arch desktop the Electron executable linked to libraries from
`alsa-lib at-spi2-core cairo dbus expat glib2 glibc gtk3 libcups libgcc libx11
libxcb libxcomposite libxdamage libxext libxfixes libxkbcommon libxrandr mesa
nspr nss pango systemd-libs`. Adwaita Sans and Fira Mono are optional.
The window opens at 888 × 624 and supports sizes down to 736 × 504.

From the repository root run

```sh
./javascript/build.sh
./javascript/bin/calc-gui
```

The first build needs network access to https://registry.npmjs.org/ for the
locked npm packages and https://github.com/electron/electron/releases for the
matching Linux x64 runtime. The build runs `npm ci`, installs the checked
Electron distribution, checks the scripts and writes the launcher. Keep
`node_modules`, the source files and `bin` together. The launcher runs the
local executable directly and works offline. No global Electron is needed.

## Using the scratchpad

In **DEG**, type `sqrt(3^2+4^2)*sin(30)` and press Enter to record **2.5**.
Type `*4` and press Enter to record **10**. Type `ln(`, press Up twice to
revisit the first line, then Down twice to restore the unfinished expression.

| Input | Action |
| --- | --- |
| Digits, decimal point, `1e-3`, `(` and `)` | Edit the expression. Use explicit multiplication, as in `2*pi`. |
| `+`, `-`, `*`, `/`, `^`, `!` | Add, subtract, multiply, divide, raise to a power or take a factorial. The symbols − × ÷ also work. |
| Enter or `=` | Record the result. A following operator uses the full answer. A digit starts a new line. |
| Left, Right, Home, End or click the input | Move the caret to revise the expression. Native selection, copy, cut and paste work in the editor. |
| Backspace, Delete | Correct the line. Errors leave the expression and last answer available. |
| Esc or C button | Clear the editor while retaining the tape and answer. |
| Up, Down or click a tape line | Browse history. Move past the newest entry or choose **Return to draft** to restore the draft and mode. Editing a recalled line replaces the draft. |
| Tab, Shift+Tab, Space, Enter | Move between controls and activate a focused button. |
| Ctrl+W | Close Fold. |

Names are case insensitive. Use `pi` or `π`, `e` and `Ans`. The latter refers
to the most recent successful calculation, including when re-evaluating a
recalled expression. A recalled line initially shows its original result and
mode. The tape holds the last 100 successes for this window only.

Function keys insert an opening parenthesis with the name. Supply the argument
and close it with `)`. Use `sqr`, `sqrt`, `inv`, `fact`, `ln`, `log10` (or
`log`), `exp`, `sin`, `cos`, `tan`, `asin`, `acos` and `atan`. The **n!** key
appends the postfix factorial. **DEG** starts in degrees. **RAD** uses radians.
The mode controls both forward trig arguments and inverse trig results.
Changing it updates the current preview.

## Arithmetic limits

A precedence parser accepts up to 512 UTF-16 code units and 48 levels of
recursive evaluation. Factorial binds first, then right-associative power,
unary signs, multiplication and division, and finally addition and subtraction.
For example, `-2^2` gives −4 and `2^3^2` gives 512.

Fold uses JavaScript binary64 numbers and rounds only the display to 12
significant digits. Scientific notation starts below 10⁻⁶ in magnitude and
at 10¹². Very small values can underflow to zero. Decimal fractions may be
inexact and integers above 2⁵³ − 1 can lose precision. Real-valued operations
must produce a finite result. Fold rejects zero to a nonpositive power,
factorials outside the integers 0 through 170 and trig arguments beyond
10⁹ quarter turns. It treats values within twice machine epsilon relative
to an exact quarter turn as that turn, including undefined tangent at odd
quarter turns.

## Verification

```sh
cd javascript
node --test
./check-window.sh
```

The Node tests exercise the production engine and tape state without a display.
After building, the optional window check uses a private Xvfb display, temporary
profile and isolated network namespace. It needs `xorg-server-xvfb` (tested
26.1.0-4), `xorg-xauth` (1.1.5-1), `xdotool` (4.20260303.1-1) and `util-linux`
(2.42.4-1) with unprivileged user and network namespaces enabled. It checks
offline input, focus, clipping, history, paste safety and recovery from errors.
Electron may print D-Bus diagnostics in this isolated session.

The main process opens the local HTML window. The sandboxed renderer uses
ES modules, native text editing and buttons with no Node integration. See
https://www.electronjs.org/docs/latest/tutorial/process-model and
https://www.electronjs.org/docs/latest/tutorial/security for the Electron
process and isolation model.
