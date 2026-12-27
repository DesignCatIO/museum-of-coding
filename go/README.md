# Transit

Transit is a native field calculator for Arch Linux x86-64, written in Go with Fyne. Start in **DEG** and enter `sqrt(3^2+4^2)*sin(30)`. The live preview shows **2.5**. Press Enter to keep it as `Ans`, then type `*4` and press Enter for **10**.

## Build and run

Use Go 1.25 or later, a POSIX shell, GCC with libc headers, pkg-config and the graphics headers and libraries listed below. A graphical session with working OpenGL is required to launch. The bundled GLFW binding builds both X11 and Wayland support by default.

Arch package names for the build and desktop libraries are `go`, `base-devel`, `libglvnd`, `libx11`, `libxrandr`, `libxxf86vm`, `libxi`, `libxcursor`, `libxinerama`, `xorgproto`, `wayland` and `libxkbcommon`. Supply a GL driver such as `mesa`. No separate Fyne CLI is required.

From the museum root run

```sh
./go/build.sh
./go/bin/calc-gui
```

The script enables CGO, limits compilation to two jobs and builds in its own directory. It prints the executable path on success. The first build downloads Fyne **v2.8.5** and its Go dependencies into the Go module cache using the configured proxy. The module graph and integrity hashes are in `go.mod` and `go.sum`. To prepare for offline builds, run `go mod download` inside `go/` while connected.

## Controls

The top line is a horizontally scrolling Fyne entry. The second line distinguishes a preview from a committed result. An ellipsis marks unfinished or invalid input. Press Enter for a specific error, edit the same text, and retry. An error leaves the previous answer and memory intact.

| Action | Keys or buttons |
| --- | --- |
| Edit | Digits, decimal point, `e` or `E` in an exponent, `( ) + - * / ^ !` |
| Calculate | Enter or `=` |
| Correct | Backspace or the back arrow, Delete, cursor arrows, Home, End, Shift selection |
| Clear entry | Escape or CE |
| Select, copy, cut, paste, undo, redo | Ctrl+A, Ctrl+C, Ctrl+X, Ctrl+V, Ctrl+Z, Ctrl+Y |
| Switch angle unit | DEG or RAD, or Ctrl+D |
| Show or hide scientific keys | Scientific or Ctrl+F |
| Store the current calculation | MS or Ctrl+M |
| Insert memory at full precision | MR or Ctrl+R |
| Clear memory only | MC or Ctrl+K |
| Close while editing | Ctrl+Q |

With the cursor at the end of a committed expression, an operator continues from `Ans` and a digit starts a new calculation. Move the caret or select text to edit earlier input. Tapping a key returns focus to the entry. Memory and `Ans` last for the session. Initially `Ans` is zero and memory is empty. Try `-3`, MS, CE, MR, x², =. Recall inserts `(-3)` as one operand, so the result is **9**. MC leaves `(-3)^2` intact.

## Scientific calculations

- Use `pi` or `π`, `e` and `Ans`. Names are case insensitive. Write multiplication explicitly, as in `2*pi`. The decimal separator is a period. For example, `1e-3*1000` gives **1**.
- The x², xʸ and x! buttons append `^2`, `^` and `!`. Factorial binds first, followed by right-associative powers, signs, multiplication and division, then addition and subtraction. Thus `-2^2` gives **−4** and `2^3^2` gives **512**.
- Type `sq(x)`, `sqrt(x)`, `inv(x)`, `fact(x)`, `ln(x)`, `log10(x)` (also `log(x)`) or `exp(x)`. Function keys insert an opening parenthesis. Supply the argument and close it with `)`. They can also wrap selected text or act on a committed answer. The 1/x key can wrap a complete calculation before submission.
- The first two scientific rows pair `sin`, `cos`, `tan` with `asin`, `acos`, `atan`. The selected unit applies to direct inputs and inverse outputs. In DEG, `asin(.5)` gives **30**. In RAD, `cos(pi)` gives **−1**. Switching units refreshes the preview and preserves the stored values.

## Design and limits

The Fyne border layout anchors the display and memory strip while the four-column keypad grows into the available space. Collapsing the five-column scientific grid enlarges the main keys. The selected angle and selectable memory value stay visible. Light and dark theme variants distinguish arithmetic keys in teal and clear-entry in amber. The window opens at 490 × 720 with a minimum of **464 × 692** logical units at the default font settings.

The Go parser accepts up to 256 characters and 48 recursive expression levels. It only evaluates this calculator grammar. Arithmetic uses real `float64` values and Go's math library. Results and memory are displayed with up to 12 significant digits, switching to scientific notation for long values. Calculations retain binary64 precision. Small rounding residuals and arithmetic underflow to zero are possible. Nonfinite results, out-of-domain operations and `0^0` report errors. Factorials require integers from 0 through 170 and can be approximate. Direct trigonometric inputs are limited to magnitude 10⁹. Tangent rejects odd quarter-turns within `1e-15 * max(1, abs(x))` in the active unit.

## Checks

From the museum root run

```sh
cd go
go test ./internal/calc
CGO_ENABLED=1 go test -p 2 ./...
CGO_ENABLED=1 go vet -p 2 ./...
go mod verify
```

The pure Go tests cover parsing, angle units, arithmetic errors and retained state. The Fyne tests use an in-memory app to check key sizes and positions, taps, keyboard shortcuts, focus, recovery and memory at minimum size. They need no running display.

Tested on Arch Linux x86-64 with Go 1.27.5, GCC 16.2.1, pkgconf 3.0.11 and Mesa 26.3.3. The executable was exercised with Xvfb 26.1.0 and xdotool 4.20260303.1 on an isolated X11 display. Window contents were not captured.

Toolkit and language references

https://docs.fyne.io/started/quick/

https://docs.fyne.io/container/border/

https://go.dev/doc/effective_go
