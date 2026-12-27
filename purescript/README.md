# Arc · PureScript and GTK 4

Arc is a compact algebraic calculator for Arch Linux x86-64. The top of the keypad pairs each trig key with its inverse directly below, so there is no hidden shift layer. Mint marks arithmetic and the active angle, warm tones identify correction keys, and an amber outline tracks keyboard focus. The large, right-aligned GTK entry scrolls horizontally. The smaller line above it keeps the last answer visible while you edit or recover from a mistake.

## Build and run

Install Bash, coreutils, Git, pkgconf, Node.js with npm, GJS and GTK 4.12 or later. Tested on Arch with Git 2.98.0, pkgconf 3.0.11, nvm-managed Node 26.15.1, npm 11.21.3, GJS 1.90.2 and GTK 4.24.2. The executable expects GJS at `/usr/bin/gjs`.

From this directory, build and then launch on a graphical desktop.

```sh
./build.sh
./bin/calc-gui
```

Both commands also work from the repository root with the `./purescript/` prefix. The build installs local npm dependencies as needed, including PureScript 0.15.17, Spago 1.0.6 and esbuild 0.28.2. npm must allow the compiler's install script. The initial build needs network access for npm packages, the compiler release, PureScript Registry set 88.0.1, package archives and the Git revision of purescript-gjs pinned in `spago.lock`. The compiler may report warnings in upstream GJS bindings. Project warnings fail the build.

The launcher is a single GJS module with embedded GTK Builder XML and CSS. You can run it offline with system GJS and GTK. Node and the build directory are unnecessary at runtime.

## Controls

| Input | Action |
| --- | --- |
| Digits, `.`, `1e-3`, `2E+5` | Enter a decimal or scientific literal |
| `+ - * / ^`, `( )` | Arithmetic, power and grouping. The symbols `− × ÷` work too |
| `pi`, `π`, `e`, `Ans` | Insert constants or use the previous answer, initially zero |
| `square(x)`, `sqrt(x)`, `inv(x)`, `x!`, `fact(x)` | Square, root, reciprocal and factorial |
| `ln(x)`, `log10(x)`, `log(x)`, `exp(x)` | Natural log, base-10 log (two names) and exponential |
| `sin`, `cos`, `tan`, `asin`, `acos`, `atan` | Call with parentheses. Names are case insensitive |
| Enter in the entry, `=`, or the equals key on the pad | Evaluate |
| Arrows, Home, End, Shift, Backspace, Delete, Ctrl+A/C/X/V | Native GTK editing and selection |
| Escape or AC | Clear the expression and keep Ans and history |
| Tab, Shift+Tab, Space | Move focus and activate a focused button |
| Ctrl+Q | Close Arc |

Click **DEG** to switch to **RAD**, and click again to switch back. The mode determines both the inputs to trig functions and outputs of inverse functions. A switch leaves saved answers unchanged. **History** reveals up to five recent successes, newest first, with the mode used for each one. Click a row to recall its full-precision result into Ans without switching mode. History lasts for this window only.

Try `sin(30)+2^3` in DEG, then press Enter for `8.5`. Type `*2` and press Enter for `17`. An operator after a result continues with Ans. A digit starts over. On the pad, function keys normally insert the name and opening parenthesis. After a result they wrap Ans, so clicking **√x** prepares `sqrt(Ans)` for evaluation. Use AC first to start a new function instead.

For a correction, submit `6/0`. The entry keeps the failed expression while the status reports division by zero. Press Backspace, type `2` and press Enter for `3`. Errors never update Ans or history.

## Limits and implementation

- Use explicit multiplication. Powers associate to the right and bind more tightly than unary signs. Factorial binds more tightly than power. The parser accepts up to 256 UTF-16 code units and 32 recursive expression levels, including signs, groups and right operands.
- Calculations use binary64 numbers. The display rounds to 12 significant digits and removes trailing zeroes. Very large or tiny results use scientific notation. Ans retains the unrounded number. Underflow can become zero and very large angles can lose precision.
- Factorial takes integers from 0 through 170. Logs require positive arguments. Square root requires a nonnegative argument. Inverse sine and cosine take values from −1 through 1. Power follows the real-valued JavaScript math primitive, including `0^0 = 1`. Negative bases with nonintegral exponents are rejected. Arc rejects nonfinite results and tangent where the absolute cosine is below `1e-14`.
- `Engine.purs` evaluates a bounded grammar directly. `Model.purs` maps events to new immutable states. Only `Main.purs` connects widgets, captures shortcuts, updates the state reference and renders. The small GJS binding in `Main.js` supplies missing GTK methods and loads resources. GTK owns the application loop, so the last window closing ends the process. There are no periodic application callbacks.

## Verification

After building, run the pure production engine and transition tests from this directory.

```sh
PATH="$PWD/node_modules/.bin:$PATH" XDG_CACHE_HOME="$PWD/.cache" GHCRTS=-N2 \
  ./node_modules/.bin/spago test --offline --strict
```

The graphical checks additionally use Arch packages `xorg-server-xvfb` (26.1.0), `xorg-xauth` (1.1.5), `xorg-xdpyinfo` (1.4.0), `dbus` (1.16.6) and `xdotool` (4.20260303.1).

```sh
./test/gui.sh
```

The script starts a private Xvfb and session bus, verifies the X display and runs the launcher. An external GTK driver then inspects the packaged module with real key and pointer events and GTK button activations. It checks labels, geometry, initial focus, correction, continuation, angle switching, repeated history toggles, single input, recall and shutdown. It reports text only. Both suites passed in the repository and a separate project-only copy. The tested default layout measured 476 × 573 with history closed. Natural size depends on the GTK theme and fonts.

## API references

https://github.com/purescript-gjs/purescript-gjs/tree/5e359557350d6d340eda1a46959f1d4a877d1983

https://docs.gtk.org/gtk4/class.Application.html

https://github.com/purescript/spago
