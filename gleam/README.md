# Arcdesk

Arcdesk is a scientific calculator for Arch Linux x86-64. Its Gleam application runs on Erlang/OTP. Plushie renders the native Iced window in a child process.

The top row keeps the active angle unit and last saved value (Ans) separate from the live reading. A monospaced readout sits above an editable expression. The centered keypad gives inverse functions their own keys, groups arithmetic operators by color and keeps three recent results within reach. The history area reserves its space at launch so a commit never moves the keys. The initial window is 512 × 720 logical pixels, with a minimum of 480 × 700.

## Build and launch

From the repository root, run

```sh
./gleam/build.sh
./gleam/bin/calc-gui
```

From an independent copy of this directory, run `./build.sh` and `./bin/calc-gui`. Keep the entire generated `bin/` directory together. The launcher needs Bash, coreutils and `erl` at runtime. Use a graphical desktop with an Iced-compatible graphics driver, X11 or Wayland, and installed fonts with mathematical symbols. The tested display backend was X11 with Mesa 26.3.3.

Build prerequisites are Bash, coreutils, curl, CA certificates, Gleam 1.19.2, Erlang/OTP 29.2.1 including `erl` and `erlc`, rebar3 3.27.1, and Elixir 1.20.4 with Mix. These are the tested tool versions. Mix compiles Plushie's transitive `file_system` dependency and needs local TCP sockets for its build lock. The calculator has no Elixir application code. The build limits BEAM to two schedulers.

The first build downloads Hex 2.8.0 and the packages in `manifest.toml` from https://repo.hex.pm into project-local caches. It obtains the published Linux x86-64 renderer from https://github.com/plushie-ui/plushie-rust/releases/tag/v0.5.1 and verifies a pinned SHA-256 digest. No network is needed at runtime.

The SDK is pinned to https://hex.pm/packages/plushie_gleam/0.5.0 and the renderer version specified by that SDK. A probe with SDK 0.6.0 and renderer 0.7.1 generated a continuous stream of widget status messages under Xvfb that delayed keyboard input by seconds. The pinned pair passed the interaction checks below. For the underlying architecture see https://github.com/plushie-ui/plushie-gleam and https://github.com/plushie-ui/plushie-rust.

## Controls

| Input | Action |
| --- | --- |
| Digits, `.`, `e` or `E` | Decimal and scientific notation such as `1.2e-3` |
| `+`, `-`, `*`, `/`, `^`, `!`, parentheses | Arithmetic, powers, factorial and grouping. The keypad's `−`, `×` and `÷` work too. |
| Enter or the = button | Commit the current expression and populate Ans |
| Backspace, Delete, arrows, selection and paste | Native single-line editing |
| Esc or Clear | Clear the field and retain Ans and history |
| DEG or RAD | Change angle mode and refresh a pending expression |
| A recent result | Recall its full value into Ans without changing mode |
| Ctrl+Q or window close | Quit the calculator and renderer |

The field has focus on launch. Pointer keys append at the end and return focus to the field. Del on the keypad removes the last character. Function keys insert a name and opening parenthesis. Enter the argument and close with `)`. Use explicit multiplication, for example `2*pi`. Names are case-insensitive.

- Constants and memory are `pi` or `π`, `e` and `Ans` (initially zero).
- `sq(x)`, `sqrt(x)`, `inv(x)` and `fact(x)` provide square, square root, reciprocal and factorial. Postfix `!` also works.
- `ln(x)`, `log10(x)` or `log(x)`, and `exp(x)` provide natural log, base-ten log and exponential.
- `sin`, `cos`, `tan` take angles in the selected mode. `asin`, `acos`, `atan` return angles in that mode. DEG is the startup default. History keeps the original mode on each entry.

Try `2+2` and press Enter to save 4. Enter `Ans^3` to save 64. Pressing `^3` immediately after the first commit also continues from 4. A digit starts a new expression. Clear first to start with a unary sign after a commit. An invalid calculation shows a diagnostic, preserves Ans and keeps the failed expression editable unless it exceeds the input limit.

## Semantics and limits

A bounded precedence parser accepts only the supported algebra. Factorial binds first, followed by right-associative powers, unary signs, products and sums. Thus `-2^2` is −4. Input is limited to 256 characters and 32 recursive levels including nesting, signs and powers. Overlong edits clear the field and report the limit.

The engine retains binary64 precision in Ans and history. It displays 12 significant digits with trailing zeros removed, using scientific notation for rounded decimal exponents below −5 or at least 12. Ordinary floating-point rounding, underflow to zero and small trigonometric residuals apply. Zero displays without a sign. Factorial accepts integers from 0 through 170. Direct trigonometric inputs are limited to ±10¹⁰ in the selected unit. Tangent rejects values within 10⁻¹² quarter-turns of an odd quarter-turn. Division by zero, invalid real domains, zero to a nonpositive power and overflow return errors.

The Elm-style update loop schedules a typed preview message after 110 ms. A revision counter rejects obsolete previews after edits, mode changes, recall and commits. The window title mirrors the active mode and readout. History lives only for the current session and abbreviates expressions longer than 18 characters.

## Tests

After the build, from this directory run

```sh
export XDG_CACHE_HOME="$PWD/.cache" MIX_HOME="$PWD/.cache/mix" HEX_HOME="$PWD/.cache/hex"
export ERL_FLAGS="+S 2:2"
gleam format --check src test
gleam test
./test-gui.sh
```

The GUI test also needs `xorg-server-xvfb` (including xvfb-run), `xorg-xauth`, `xorg-xdpyinfo`, `xorg-xprop`, `xdotool`, `dbus`, grep and Mesa software rendering. It uses a temporary home, private bus and verified private Xvfb with Wayland disabled. It checks text properties and geometry without capturing images.

Nine Gleam tests passed here and in a fresh standalone copy. They exercise production calculations, stale preview rejection, recovery, keyboard focus commands, labels and widget properties. The packaged GUI passed private X11 checks in both locations, including 4 then 64, angle switching, an invalid denominator corrected by backspacing, pointer entry, result recall at minimum size, Ctrl+Q cleanup and forced renderer exit. The standalone test also verified the missing-binary diagnostic.
