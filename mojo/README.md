# Mantissa

Mantissa is a desktop scientific calculator written in Mojo. Its fixed 772 × 666 face borrows the layout of a bench meter. The input line scrolls to follow the caret. A segmented mantissa and separate amber power of ten keep the leading digits in view, while the ENG line groups exponents in multiples of three. The blue scientific bank includes inverse functions in their own row. An orange border marks key focus and dark fill marks a press.

The frame loop uses raylib's immediate drawing API and default bitmap font. All dimensions are pixels. The production code checks label widths against the loaded font at launch. The bindings use Linux x86-64 System V conventions, including a four-byte RGBA value passed in an integer register. Named, NUL-terminated Mojo strings back native text calls. Numeric formatting uses the fixed-size, length-checked glibc `strfromd` interface.

## Build and launch

Tested on Arch Linux x86-64 with Bash 5.3, glibc 2.44, uv 0.14.0, CPython 3.14.10, pkgconf 3.0.11, Arch raylib 6.2-1 (pkg-config 6.2.0) and Mesa 26.3.3. Provide the system raylib shared library, pkg-config and an OpenGL-capable graphical session. The scripts use Bash and GNU coreutils. The optional direnv configuration was tested with direnv 2.38.2.

From the repository root, run the following commands.

```sh
./mojo/build.sh
./mojo/bin/calc-gui
```

From inside the standalone project use `./build.sh` and `./bin/calc-gui`. The first build uses uv to select Python 3.14 and sync the locked packages into `.venv`. uv may download Python if absent. The PyPI downloads include Modular Mojo 1.3.0 (compiler 421b1046), its runtime, LLDB libraries and mblack. No Python interpreter participates in expression evaluation. Keep the project-local environment next to the build tree. The executable links against its absolute library path, so rebuild after moving the project. For interactive compiler use, review `.envrc` and run `direnv allow` inside this directory.

## Controls

| Key or click | Effect |
| --- | --- |
| Digits, `.`, `E`, parentheses, `+ - * / ^` | Edit an algebraic expression. Use explicit multiplication. A numeric exponent can include a sign. |
| `pi`, `e`, `Ans` | Insert a constant or the previous successful answer, initially zero. |
| `sin cos tan`, `asin acos atan` | Click to insert the name and opening parenthesis. Type the argument and close it. |
| `DEG`, `RAD` | Select degrees (default) or radians for trig input and inverse output. Mode applies on the next evaluation. It leaves stored values unchanged. |
| `x^2`, `sqrt`, `1/x`, `n!` | Use `sq(x)`, `sqrt(x)`, `inv(x)` and postfix `!` respectively. `fact(x)` also works. |
| `ln`, `log10`, `exp` | Natural log, common log (also `log`) and natural exponential. |
| Enter, keypad Enter, `=` | Evaluate. After success, a binary operator or factorial continues from Ans. A digit starts fresh. |
| Left, Right, Home, End | Move through the input. The panel has left and right arrow keys. |
| Backspace or panel DEL, keyboard Delete | Remove the character before or at the caret respectively. |
| Escape or AC | Clear input and errors, retaining Ans and angle mode. |
| Tab, Shift+Tab, Space | Cycle panel focus and activate a focused key. Mouse release on the pressed key activates it. |

Names are case-insensitive. Keyboard characters π, ×, ÷ and − map to their ASCII equivalents. There is no clipboard, selection or history. Close the window with the window manager.

For example, in DEG click **sin**, enter `30)`, then press Enter to get `0.5`. Type `*2` and press Enter to get `1`. Try `1/0`, then Backspace, `2` and Enter. The error leaves the input editable and keeps the previous answer.

## Limits

- The parser accepts up to 256 ASCII bytes and 32 nested calls, parenthesized groups, unary signs or power recursions combined. After the length limit, delete or clear before evaluating.
- Factorial binds first, powers associate to the right and bind above leading signs. Thus `-2^2` gives −4. Factorial takes integers from 0 through 170. Zero raised to zero or a negative power and non-real operations raise errors.
- Calculations retain binary64 values (about 15–17 significant decimal digits, finite magnitude up to about 1.798 × 10³⁰⁸). Overflow is an error. Tiny inputs and results can round to subnormals or zero. Exact zero displays without a minus sign. Expect floating-point roundoff, especially for large angles and cancellation.
- Readouts round to 12 significant digits using the default nearest-even rounding mode. Long values switch to scientific notation. The rounded text never feeds back into Ans. Tangent rejects odd quarter-turns and the neighborhood where the absolute cosine is below 1e-14.

## Checks

```sh
./mojo/tests/run.sh
```

The runner builds the release executable and runs three Mojo suites covering grammar, scientific operations, error recovery, retained precision, label mapping, geometry and focus. The final Mojo test drives that executable through xdotool on an authenticated private Xvfb server. It checks the window size and title changes after keyboard input, clicks, mode changes and errors, then sends WM_DELETE_WINDOW via Xlib and waits for a clean exit. It uses a private home, runtime directory and D-Bus session with Wayland disabled. No images are captured.

Additional Arch packages used for tests were xorg-server-xvfb 26.1.0, xorg-xauth 1.1.5, xorg-xdpyinfo 1.4.0, dbus 1.16.6, xdotool 4.20260303.1, libx11 1.8.14, util-linux 2.42.4 and grep. All suites passed both in this checkout and from a separate copy with a local uv package cache. Window geometry was 772 × 666. The GUI returned 14 for `2+3*4`, retained enough precision for `1/7` followed by `*7` to yield 1, and recovered from zero division and overflow.

## References

Mojo distribution and language background
https://pypi.org/project/mojo/1.3.0/

raylib quick reference, checked against the installed 6.2 header at `/usr/include/raylib.h`
https://www.raylib.com/cheatsheet/cheatsheet.html
