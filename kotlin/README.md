# Arc

Arc is a scientific calculator written in Kotlin with Compose Desktop. An outlined editor keeps the entire expression available for correction. Three compact rows expose all scientific operations, including the inverse trig functions. Taller number keys, a double-width zero and a teal equals key give the most frequent actions more space.

A dark rail keeps the last 50 successful calculations in this session. At widths below 800 dp it slides over the keypad so the editor and keys keep their size. The default window is 920 × 714 dp and the minimum is 500 × 620 dp.

## Build and run

Tested on Arch Linux x86-64 with OpenJDK 27.0.1.1, Bash 5.3.20, curl 8.24.0, unzip 6.0 and GNU coreutils. Use the full JDK with `java`, `javac` and `jar` on PATH. A graphical desktop with X11 or XWayland and standard desktop fonts is needed for interactive use.

From the repository root, run these commands to build, test and launch.

```sh
./kotlin/build.sh
./kotlin/bin/calc-gui
```

The first build downloads the SHA-256-checked Gradle 9.9.4 distribution and resolves Kotlin JVM and Compose compiler 2.5.0, Compose Desktop 1.13.0, Skiko, AndroidX, JUnit 4.13.2 and their dependencies. It needs network access to the Gradle distribution host and its redirects, Maven Central, the Gradle Plugin Portal and Google's Maven repository. No system Gradle or Kotlin installation is needed. Downloads and the Gradle user home stay under `kotlin/.tools/`. The generated `bin/` directory can travel as a unit with its `lib/` subdirectory. Run it with the same Java version.

## Editing and calculation

| Action | Keyboard or pointer |
| --- | --- |
| Enter an expression | Digits, decimal point, `1e-3`, `+`, `-`, `*`, `/`, `^`, parentheses and `!` |
| Commit once | Enter, keypad Enter or the **=** button |
| Correct | Arrow keys, selection, Backspace, Delete, clipboard shortcuts or **Del** for backspace |
| Clear the draft | Escape or **AC**. History and Ans survive. |
| Change units | **DEG** or **RAD**. Degrees are the default. |
| Open narrow history | **History** or Ctrl+H. Dismiss with Escape, Ctrl+H, **Close** or a click outside. |
| Recall | Click a history entry to restore the expression, saved angle and full-precision result with the caret at the end. |
| Continue | Type an operator after a result to use **Ans** as the left operand. A digit starts fresh. Move the caret or select text to edit instead. |

Type `7*6` and watch the preview show 42. Resize the window or open history. The preview remains unrecorded. Press Enter to save 42. Recall the entry and type `/2`, then press Enter to get 21.

Use `pi` or `π`, `e`, and `Ans`. Names are case insensitive. Multiplication must be explicit. Functions take one parenthesized argument and can nest. The function buttons insert the opening parenthesis too. Close it with **)**. The **x²** and **x!** keys append `^2` and `!`. Use parentheses to square a signed value, as in `(-3)^2`. Powers associate to the right, so `2^3^2` gives 512 and `-2^2` gives −4.

- `square`, `sqrt`, `inv` and `fact` calculate the square, square root, reciprocal and factorial.
- `ln`, `log10` (also `log`) and `exp` give natural log, common log and the natural exponential.
- `sin`, `cos` and `tan` take the selected angle unit. `asin`, `acos` and `atan` return that unit. Try `asin(0.5)` in DEG for 30.
- Changing units updates the preview. A committed result stays fixed. Editing an expression containing `Ans` uses the current answer, including after recall.

## Limits

The parser accepts up to 512 characters with 48 levels of recursive operand parsing, including the outer operand, signs, powers and groups. It evaluates real numbers with JVM binary64 arithmetic. Results round to 12 significant decimal digits with ties to even. Decimal exponents outside −6 through 11 use scientific notation. Ans and history keep the underlying double. Tiny residuals and underflow to zero are possible. Factorials accept integers from 0 through 170. Tangent rejects radian magnitudes above 10¹² and values whose absolute cosine is at most the larger of 10⁻¹⁴ and twice the floating-point spacing of the angle in radians.

An unfinished or invalid preview shows a dash. Enter reports a diagnostic and keeps the draft editable. Errors never enter history or change Ans. The calculator keeps no data across launches.

## Verification

The build runs eight Kotlin tests against the production parser and session. To exercise the packaged launcher after building, install the test prerequisites if needed and run the following command. The tested Arch packages are xorg-server-xvfb 26.1.0, xorg-xauth 1.1.5, xorg-xdpyinfo 1.4.0, dbus 1.16.6 and util-linux 2.42.4.

```sh
./kotlin/test-gui.sh
```

The script starts an authenticated private Xvfb, checks readiness and runs a private session bus. A Kotlin test agent uses Compose semantics and AWT input events to check labels, bounds, focus, the caret, resizes, history, keyboard and pointer entry, error recovery and native window close. The test relies on the default Xvfb US keyboard layout. The private bus disables service activation, so an accessibility-bus warning is harmless. The compiler also flags Compose's value-based outlined text field overload as deprecated. This version uses it to keep selection and expression together in the immutable session.

The build, eight tests and packaged GUI checks passed in the checkout and in a standalone copy containing only this project and its local tool cache. Both desktop runs checked 920 × 714 and 500 × 620 layouts.

## Design references

The session follows Compose state hoisting. The application owns the session and displays a read-only preview of a calculation. Only explicit input handlers can commit. The desktop keyboard handler leaves normal editing to Compose.

https://www.jetbrains.com/compose-multiplatform/

https://developer.android.com/develop/ui/compose/state

https://kotlinlang.org/docs/multiplatform/compose-desktop-top-level-windows-management.html

https://kotlinlang.org/docs/multiplatform/compose-desktop-keyboard.html
