# Demitasse

A small CoffeeScript scientific calculator for Arch Linux x86-64. A Qt grid
pairs two rows of functions with a cream number pad and a double-height equals
key. The mint trig keys change with the INV switch. Above the readout, the
active shortcuts give way to diagnostics while the pending operator stays
visible on the right.

The native read-only QLineEdit supports selection and copying. Its minimum
width uses Qt's font metrics for a signed scientific result. The QListWidget
below the keypad keeps its selection when hidden, and the keypad expands into
the space. The window stays the same size. CoffeeScript bound callbacks keep
each button's own action and receiver. Each bank entry supplies the face,
tooltip, shortcut and operation together.

## Build and run

Use nvm Node 24 or newer. Tested with Node 26.15.1 (ABI 147), npm 11.21.3,
CoffeeScript 2.7.1, NodeGui 0.74.2, Qode 24.12.0-rc19 (Node 24.12.0, ABI 137),
Arch qt6-base 6.12.1-2 and qt6-svg 6.12.1-1. Install those Qt packages and
ttf-dejavu on a graphical Arch Linux desktop. Build tools are Bash, coreutils,
grep, tar, gzip, curl and glibc's ldd. No compiler or global npm packages are
needed.

From the repository root with nvm loaded, run

```sh
nvm use --lts
./coffeescript/build.sh
./coffeescript/bin/calc-gui
```

Run the last command on your graphical desktop. Inside this project directory
the equivalent commands are `./build.sh` and `./bin/calc-gui`. The launcher
works offline. Keep bin and node_modules together in this directory.

The build checks the host ABI, runs npm ci from the lockfile and compiles src
into bin. npm lifecycle scripts stay disabled to avoid downloading a second
copy of Qt or triggering a native source build. The script downloads the
prebuilt Linux x64 binding and its matching Qode runtime, verifies their
SHA-256 digests, caches them under .downloads and checks shared libraries.
Qode integrates the Node and Qt event loops. The host Node runs the compiler
and unit tests. npm prints deprecation warnings for transitive NodeGui tools,
including tar 6.2.1. The build uses system tar for both archives.

Dependency sources and API references

- https://registry.npmjs.org/
- https://github.com/nodegui/qodejs/releases/download/v24.12.0-rc19-qode/v24.12.0-rc19-qode-linux-x64.tar.gz
- https://github.com/nodegui/nodegui/releases/download/v0.74.2/nodegui-binary-v0.74.2-linux-x64.tar.gz
- https://coffeescript.org/#bound-functions
- https://github.com/nodegui/nodegui
- https://docs.nodegui.org/docs/api/generated/classes/qpushbutton/

## Controls

Press **2 + 3 × 4 =** for **20**. Multiplication starts by completing the
addition. Entering another operator immediately replaces the pending one.
Equals without a right operand cancels the operator. Repeating equals leaves
the result unchanged. Follow a result with an operator to continue, or a digit
to start over. Unary keys act on the displayed value.

| Keys | Effect |
| --- | --- |
| 0–9 and period | Enter a number. Extra decimal points are ignored. |
| + − * / ^ | Add, subtract (keyboard hyphen), multiply, divide, power |
| Enter, keypad Enter or = | Evaluate |
| Backspace | Delete the last typed character or clear a finished result |
| Delete / Esc | CE clears only this entry. AC resets the calculation. |
| F9 | Change sign after entering the number |
| P / E | π / Euler's number |
| Q / R / F / ! | Square / square root / reciprocal / factorial |
| L / G / X | Natural log / base-10 log / exponential |
| D | Toggle DEG and RAD for subsequent trig inputs and inverse outputs |
| I | Switch between direct and inverse trig |
| S / C / T | Sine / cosine / tangent in the direct bank |
| Shift+S / Shift+C / Shift+T | Arcsine / arccosine / arctangent in the inverse bank |
| M | Show or hide memory |
| Tab / Shift+Tab / Space | Move focus forward / back / press focused button |

Start in DEG, enter **30**, press **sin**, then **INV** and **asin** to
return to 30. INV stays selected until toggled again. Both switches survive
AC. The inactive bank's shortcuts are unbound. Hover for individual hints.

**Store** appends the full working value. Select a row and choose **Recall**,
double-click it to recall directly, or use **Remove** to delete it. Memory
lasts for the session. Ctrl+A and Ctrl+C on the readout select and copy its
displayed text.

## Numeric limits and recovery

Input allows 15 digits including any leading zero before a decimal point.
Results use binary64 arithmetic and are displayed rounded to 12 significant
digits, switching to scientific notation below 0.000001 in magnitude or at
10¹². Calculations retain the unrounded value. Normal floating-point rounding
applies and very small results may underflow to zero.

Real values only. Factorials accept integers from 0 through 170. Negative
bases require integer exponents and zero raised to a nonpositive power is
undefined. Trig input is limited to 100 million quarter-turns in either
direction. Near an exact nonzero quadrant boundary, within two machine
epsilons relative to its quarter-turn count, trig uses exact quadrant values.
Odd quarter-turns reject tangent.

Errors leave the operands intact and block binary operations and storage.
Type a replacement digit, use CE or correct the entry with Backspace. For
example, after **7 ÷ 0 =**, type **2 =** to get **3.5**. AC starts over.

## Tests

After building, from the project directory run

```sh
node_modules/.bin/coffee test/engine.coffee
./test/gui.sh
```

GUI checks also need xorg-server-xvfb, xorg-xauth, xorg-xdpyinfo, util-linux,
dbus and xdotool. The script starts an authenticated private Xvfb, verifies it
with xdpyinfo and runs the launcher on an isolated session bus with Qt's xcb
backend. It checks widget state, dimensions, focus, button clicks, hidden
memory, keyboard events and shutdown. All output is text.

The root build and launcher and a fresh copy of this directory alone passed
the checks on Arch Linux. Seven engine test groups passed. GUI tests measured
370 × 546 at launch and 338 × 498 at minimum size with the tested fonts.
