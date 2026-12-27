# Precision

Precision is a TypeScript scientific calculator for the Arch Linux x86-64 desktop. The editor and keypad occupy the left column. A dark display aligns the expression and result on the right, and the lighter inspector keeps the operand, stored answer, angle mode and a second rendering of the value visible together. The window opens at 924 × 602 with a minimum of 810 × 550. The controls use system fonts and the normal DOM tab order.

## Requirements

- Bash, GNU coreutils, a graphical session with system sans and monospace fonts, and support for Electron's Chromium sandbox as an unprivileged user.
- The Arch desktop libraries used by the bundled Linux runtime. These include `gtk3`, `nss`, `alsa-lib`, `libcups`, `libdrm`, `mesa`, `libxkbcommon`, `libx11`, `libxcb`, `libxcomposite`, `libxdamage`, `libxfixes`, `libxrandr`, and their dependencies.
- nvm in `$NVM_DIR` or `$HOME/.nvm`. Tested with nvm 0.40.8, Node.js 26.15.1 and npm 11.21.3. The project pins Electron 45.8.2, TypeScript 6.0.3, esbuild 0.28.2 and the Node declarations 24.19.5.
- The optional GUI test uses `xorg-server-xvfb` 26.1.0-4, `xorg-xauth` 1.1.5-1 and `xdotool` 4.20260303.1-1 with default X11 display scaling.

## Build and launch

From the repository root, install the pinned Node.js release once if needed.

```bash
source "${NVM_DIR:-$HOME/.nvm}/nvm.sh"
(cd typescript && nvm install)
./typescript/build.sh
./typescript/bin/calc-gui
```

From an isolated copy of this directory, use `./build.sh` and `./bin/calc-gui`. The script selects the release from `.nvmrc`, runs `npm ci` with the lockfile, installs the pinned Electron binary, type-checks both processes and bundles the TypeScript. Keep the whole generated `bin/` directory together. No global Electron or web server is needed.

A cold installation downloads Node through nvm, packages from https://registry.npmjs.org/ and the Electron Linux x64 release from https://github.com/electron/electron/releases/tag/v45.8.2. Electron checks the archive against its packaged checksums. The application loads only bundled files and has no network dependency at runtime.

## Working with the console

Start in DEG. Type `sqrt(3^2+4^2)*sin(30)` and press Enter for **2.5**. Change the inspector to Fixed and choose two decimal places to see **2.50**. Press `*`, type `4` and press Enter for **10**.

| Input | Behavior |
| --- | --- |
| Digits, `.`, `e` or `E` in a numeral | Decimal and exponent entry such as `1e-3`. The EE button inserts `E`. |
| `+`, `-`, `*`, `/`, `^`, `!`, `(`, `)` | Arithmetic, power, postfix factorial and grouping. The keypad also supplies `−`, `×` and `÷`. |
| `pi`, `π`, `e`, `Ans` | Constants and the last committed result, initially zero. Use explicit multiplication. |
| `sq`, `sqrt`, `inv`, `fact` | Square, square root, reciprocal and factorial. Function buttons insert the name and opening parenthesis. Close the argument with `)`. |
| `ln`, `log10` or `log`, `exp` | Natural log, base-10 log and natural exponential. |
| `sin`, `cos`, `tan`, `asin`, `acos`, `atan` | Direct and inverse trigonometry, each with its own key. DEG and RAD govern direct input and inverse output. |
| Enter in the editor, `=` | Commit a valid preview to Ans. An operator continues from Ans. Typing a digit starts a new expression. Click the expression or move the caret to edit the original. |
| Backspace, Delete, arrows, Home, End | Standard text editing. Select error focuses the offending span or the position of an incomplete operand. |
| Esc or AC | Clear the expression while retaining Ans and inspector settings. |
| Tab, Shift+Tab, Enter or Space | Traverse and activate focused controls. The editor comes first, then error selection when present, scientific keys, arithmetic keys and inspector controls. |
| Ctrl+W | Close the console. |

Names are case-insensitive. Factorial binds first, then right-associative powers, unary signs, multiplication and division, and addition and subtraction. Thus `-2^2` means `-(2^2)`. A negative factorial argument such as `(-2)!` is invalid.

The inspector follows the operand to the left of the caret while editing and shows the result after evaluation. Changing angle mode updates a live preview. A committed result stays put until the next calculation. Neither notation nor decimal places modifies Ans. On error the expression remains editable, and the stored answer survives. All calculator state is session-local.

## Limits

- Expressions are limited to 512 UTF-16 code units and 48 nested parser calls. Only the grammar above is parsed.
- Arithmetic uses JavaScript binary64 numbers. The main display rounds to 13 significant digits and removes redundant trailing zeros. The inspector offers 0–12 decimal places in fixed or scientific notation and horizontal scrolling for wide values. A tiny fixed value can round to zero.
- Finite precision affects large integer operations, trigonometric reduction and cancellation. Very small values can underflow to zero. Nonfinite results, non-real powers, invalid function arguments and division by zero produce errors. As with JavaScript powers, `0^0` gives 1.
- Factorial accepts integers from 0 through 170. Tangent rejects angles whose absolute cosine is below the larger of 1e-14 and the absolute radian argument times machine epsilon. Degree arguments are reduced modulo 360 first.

## Verification

Run after the build from this project directory.

```bash
source "${NVM_DIR:-$HOME/.nvm}/nvm.sh"
nvm use
npm test
./test/gui.sh
```

The tests exercise the production parser, state transitions and formatting. Strict type checking includes exhaustive action and outcome switches checked with `never`. The GUI script launches the packaged application on a private Xvfb display with isolated profile directories, targets its own window with xdotool, checks results through the window title, resizes to the minimum and closes it. The script makes no screenshots. A session bus is unnecessary for these checks.

## Implementation references

The renderer uses discriminated unions, a pure state transition function and native input events. The sandboxed renderer has context isolation enabled, no Node integration and no preload bridge. The main process denies navigation, extra windows and permission requests.

- https://www.typescriptlang.org/docs/handbook/2/narrowing.html
- https://www.electronjs.org/docs/latest/api/browser-window
- https://www.electronjs.org/docs/latest/tutorial/security
