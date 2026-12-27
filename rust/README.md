# Radian · Rust scientific calculator

Radian keeps the expression, its live value and the previous answer visible together. The editor accepts algebraic expressions. Green **LIVE** values change as you type. Press Enter or click **=** to save a result in amber. **CHECK** underlines the problem and leaves the expression editable.

## Build and run

Use Arch Linux x86-64 with Bash, coreutils, rustup's stable GNU toolchain (including Cargo), a C linker from GCC and pkgconf. The X11 backend needs a graphical X server or XWayland, OpenGL with a working driver and the usual X11 libraries. The tested Arch environment used libx11, libxcb, libxcursor, libxi, libxrandr, libxkbcommon, libxkbcommon-x11, libglvnd and Mesa.

From the repository root, run

```sh
./rust/build.sh
./rust/bin/calc-gui
cargo +stable test --manifest-path rust/Cargo.toml --locked -j 2
```

A standalone copy works from inside the project with `./build.sh`, `./bin/calc-gui` and `cargo +stable test --locked -j 2`. The first build downloads locked crates from https://crates.io/ into Cargo's user cache. Once cached, use `CARGO_NET_OFFLINE=true ./build.sh` to build offline. The script limits Cargo to two jobs and installs the dev build with debug symbols disabled. The executable includes egui's fonts and needs no adjacent data files.

Tested on Arch Linux x86-64 with rustc 1.100.1, Cargo 1.100.1, GCC 16.2.1, pkgconf 3.0.11, Mesa 26.3.3, eframe and egui 0.32.3, and winit 0.30.13. The window opens at 860 × 586 logical points and supports 732 × 500 or larger. The desktop smoke test used a private Xvfb 26.1.0 display with software OpenGL and xdotool 4.20260303.1. Cargo tests also exercise the editor, focus changes, pointer controls and repeated frames without a display.

## Try it

1. Type `6*7`. The live value is 42. Press Enter to save it.
2. Type `sqrt(`. The editor shows an incomplete expression and Ans stays 42.
3. Complete `sqrt(Ans + 7) + sin(30)` in DEG. The preview becomes 7.5.
4. Press Enter, then type `*2`. The editor continues with `Ans*2` and previews 15.

## Controls

| Input | Effect |
| --- | --- |
| Digits, decimal point, `1e-3`, `1E+4` | Enter numbers. EE inserts the exponent marker. |
| `+`, `-`, `*`, `/`, `^`, `!`, parentheses | Arithmetic, right-associative powers, factorial and grouping. Unicode −, × and ÷ also work. |
| `pi`, `π`, `e`, `Ans` | Constants and the latest successful answer. |
| `sqrt(x)`, `sq(x)`, `inv(x)`, `fact(x)` | Square root, square, reciprocal and factorial. The x² and x! keys append `^2` and `!`. |
| `ln(x)`, `log10(x)` or `log(x)`, `exp(x)` | Natural log, base-10 log and exponential. |
| `sin(x)`, `cos(x)`, `tan(x)`, `asin(x)`, `acos(x)`, `atan(x)` | Trigonometry and inverse functions. Each has a dedicated key. |
| Enter or = button | Save a valid preview once. A following operator continues from Ans. A digit starts over. |
| Arrows, Home, End, Backspace, Delete | Edit in place. DEL on the keypad acts like Backspace. |
| Ctrl+A, Ctrl+C, Ctrl+V, Ctrl+Z | Select all, copy, paste, undo. |
| Escape or C button | Clear the editor and keep history. |
| Ctrl+Q | Close the window. |

DEG is the initial mode. It takes trigonometric arguments in degrees and returns inverse angles in degrees. RAD uses radians in both directions. Clicking a different mode recomputes the preview. A history row restores the expression and mode for editing. A recalled `Ans` always refers to the current saved answer. The newest 50 entries live in memory until close.

## Design and limits

The UI follows egui's immediate mode approach. Each frame reads the current expression and paints a preview. Only a commit can append to history. One event path handles keyboard and keypad edits through a monospace TextEdit. Stable IDs preserve the caret and history scroll position. Hover over keys for function hints. Hiding history widens the readout and keypad.

- The parser accepts one line of up to 512 characters and up to 64 recursive expression levels. It requires explicit multiplication and parentheses around function arguments. Names ignore ASCII case. Powers bind more tightly than unary minus, so `-2^2` is −4. Use `(-2)^2` to square a negative base.
- Real IEEE 754 binary64 arithmetic retains the full working value for Ans. The display rounds to 12 significant digits, using scientific notation for decimal exponents below −4 or at least 12. Exact negative zero displays as 0. Very small quantities may underflow to zero, and floating-point arithmetic can leave small residuals.
- Division by zero, nonfinite results, invalid real domains and zero raised to a nonpositive power produce diagnostics. Factorials require integers from 0 through 170. Tangent rejects odd quarter-turns within a tolerance of 10⁻¹⁴ quarter-turns. Large angles and values close to poles lose precision.

Toolkit references

https://www.egui.rs/

https://docs.rs/egui/0.32.3/egui/

https://docs.rs/eframe/0.32.3/eframe/
