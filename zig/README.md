# Prism

Prism is a resizable scientific calculator written in Zig. It uses DVUI's immediate-mode widgets and SDL3 on Arch Linux x86-64. The editor stays above a large answer and a row of color-coded tokens. Type directly or use the keypad.

## Build and launch

From the repository root, on a graphical desktop, run

```sh
./zig/build.sh
./zig/bin/calc-gui
```

The build uses a POSIX shell, Zig 0.17.1, pkgconf 3.0.11 (providing `pkg-config`) and the system SDL3 3.4.22 headers and library. These are the tested versions of the Arch packages `zig`, `pkgconf` and `sdl3`. No separate font packages are needed. The executable links SDL3 dynamically.

The first build needs HTTPS access to GitHub and Codeberg. Zig fetches DVUI 0.6.0-dev at commit `499b2d233c91831172cb688c20489eebcf7813fd`, with its content hash pinned in `build.zig.zon`. DVUI's manifest also fetches SDL2 sources and the translate-c tool, which pulls in Aro. Only the SDL3 backend is used. The launcher, package downloads and caches stay under this directory. Subsequent builds reuse them. The script uses two build jobs and prints the path of the installed executable.

If Zig reports a Codeberg `ProtocolError` during dependency discovery, rerun the build after connectivity recovers. A machine with an existing successful build can also supply the pinned archives from `.zig-global-cache/p/`. Copy them to the same directory under the new project before rebuilding. Zig verifies package hashes during unpacking.

## Working with an expression

Start in **DEG**. Type `sqrt(81)+sin(30)*5!` and press Enter. The answer is **69**. Type `/3` and press Enter again to get **23**. The operator starts a new expression with `Ans`, which holds the most recent successful answer at full working precision. Pressing Enter twice leaves a committed result unchanged.

| Key or control | Action |
| --- | --- |
| Digits, decimal point, parentheses, ASCII names | Edit the expression. A digit after a result starts fresh. |
| `+`, `-`, `*`, `/`, `^`, `!` | Add, subtract, multiply, divide, raise to a power or take a factorial |
| Enter, keypad Enter, `=` | Evaluate |
| Left, Right, Home, End, click in the editor | Reposition the caret and resume editing |
| Backspace or DEL button | Remove the selection or preceding character |
| Delete key | Remove the selection or next character |
| Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V | Select all, copy, cut or paste in the expression field |
| Esc or AC | Clear the editor and keep Ans |
| Ctrl+Q | Quit |
| EE | Insert the exponent marker, as in `1E-3` |
| DEG, RAD | Choose the angle unit for the next evaluation |
| 4 dp, 8 dp, 12 dp | Set maximum displayed decimal places |
| Tokens | Show or hide the lexer output without changing the answer or caret |

The expression remains editable on failure. For example, after `1/0`, press Backspace, type `2` and press Enter to get **0.5**. The error message replaces the result until editing resumes. During edits, **LAST ANS** identifies the earlier answer. Press Enter to calculate the edited expression.

## Functions and limits

- Use `pi` or `π`, `e` and `Ans`. Names are case insensitive. Write multiplication explicitly, as in `2*pi`.
- Function keys insert a name and opening parenthesis. Supply the argument and close with `)`. The square, square root and reciprocal keys insert `sq(`, `sqrt(` and `inv(`. Use `fact(x)` or postfix `!` for factorial.
- Use `ln`, `log10` (also `log`) and `exp` for natural log, base-10 log and the exponential. Direct and inverse trig functions have separate keys. DEG takes degrees for `sin`, `cos`, `tan` and returns degrees for `asin`, `acos`, `atan`. RAD does both in radians. Switching modes leaves the stored answer unchanged.
- Postfix factorial binds most tightly. Powers associate to the right and bind before unary signs. Thus `-2^2` gives **−4** and `(-2)^2` gives **4**. Products and quotients precede addition and subtraction.
- The parser accepts up to 256 UTF-8 bytes and 48 recursive expression levels, including nested functions, parentheses, signs and right operands. It reads tokens directly from the input. The optional strip uses the same scanner, with mint numbers, blue names, gold operators and coral malformed tokens. Long token streams show the leading portion that fits. The expression itself scrolls horizontally.
- Arithmetic uses binary64 with about 15–16 significant decimal digits and a maximum magnitude near 1.798 × 10³⁰⁸. Underflow can round to zero. Small trigonometric residuals and poor range reduction for very large angles are possible. The display rounds with Zig's decimal formatter, trims trailing fractional zeros and uses scientific notation below 0.0001 in nonzero magnitude or at 10¹⁰ and above. The selected precision applies to the mantissa in scientific notation.
- Only real finite results are accepted. Division by zero, nonreal powers, zero raised to a nonpositive power, invalid logarithms, factorials outside the integers 0 through 170 and overflow are errors. Tangent rejects inputs with absolute cosine below `1e-14` to catch odd quarter-turns within floating-point tolerance.

## Tests

Run these commands inside `zig/`. The first suite uses Zig's testing allocator and needs no display.

```sh
export ZIG_GLOBAL_CACHE_DIR="$PWD/.zig-global-cache"
zig build test -j2 --summary all
```

The second suite runs a hidden SDL3 window on its own Xvfb display. It checks key and pointer events, visible controls and text bounds at the minimum window size, error correction, precision, and repeated inspector toggles with the cursor inside an expression. DVUI uses Zig's testing allocator for leak detection. This check also needs Bash, `xorg-server-xvfb` (tested with 26.1.0), `xorg-xauth` (1.1.5) and `xvfb-run`.

```sh
(
  set -eu
  unset WAYLAND_DISPLAY DISPLAY
  XDG_RUNTIME_DIR=$(mktemp -d)
  export XDG_RUNTIME_DIR
  export XDG_DATA_HOME="$XDG_RUNTIME_DIR" XDG_CACHE_HOME="$XDG_RUNTIME_DIR"
  export XDG_CONFIG_HOME="$XDG_RUNTIME_DIR" XDG_SESSION_TYPE=x11
  export SDL_VIDEO_DRIVER=x11 SDL_RENDER_DRIVER=software
  xvfb-run -a -s "-screen 0 1440x1080x24 -nolisten tcp" zig build test-ui -j2 --summary all
)
```

## Design notes

Prism uses DVUI's embedded Vera Mono, an amber operator column and a mint group for inverse functions. Key rectangles and font sizes share a scale derived from the 628 × 770 initial window, down to 452 × 555. Each button has a stable ID across frames. DVUI owns selection, scrolling and focus. Application state lives in a fixed buffer and a small Zig struct. Frame-local widgets use paired initialization and deferred cleanup. The scanner borrows input slices, so inspection creates no persistent token list.

The DVUI project and Zig reference describe these toolkit and language conventions.

https://github.com/david-vanderson/dvui/tree/499b2d233c91831172cb688c20489eebcf7813fd

https://ziglang.org/documentation/0.17.1/
