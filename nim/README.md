# Unit Dial

A small scientific calculator written in Nim for a GTK 4 desktop. A linked DEG/RAD switch sets the convention for trigonometry. A separate conversion button changes the value. The small line beneath the answer shows what that conversion would do, even when the result came from a formula.

The Owlkettle view keeps the expression entry in place while the answer and keypad update. A five-column grid puts arithmetic in the right column and gives equals a double-width target. **More** unfolds two rows in place, keeping the normal trig keys above their inverses. The display uses the system font and theme colors. Large results use smaller tabular numerals.

## Build and run

Tested on Arch Linux x86-64 with Bash 5.3.20, Nim 2.4.4 including Nimble 0.28.1, GCC 16.2.1, Git 2.98.0, pkgconf 3.0.11 and GTK 4.24.2. The Arch packages are `bash nim gcc git pkgconf gtk4`. Use a graphical session to launch. From the museum root run

```sh
./nim/build.sh
./nim/bin/calc-gui
```

The build script also works from another directory. It limits compilation to two jobs and writes the executable path to standard output on success. The first build needs network access for Nimble's package index and Owlkettle 3.1.0. The lock file pins revision `edc5256390eb97d77b829439aece0cbf5d629255`. Dependencies and build caches stay in `.build/`. The application embeds its stylesheet and uses the installed GTK libraries. No network access is needed to run it.

## Try it

1. In **DEG**, enter `180` and click **Convert to RAD**. The entry becomes `3.14159265359`. Click **Convert to DEG** to return to 180.
2. Press Escape, type `sin(30)` and press Enter. The answer is 0.5. Type `*10` and press Enter to obtain 5 from `Ans*10`.
3. Switch to **RAD**. The formula and committed answer stay put. Enter `cos(pi)` for −1. Click **Recall** twice to revisit the previous result with DEG restored.

**Live** marks an uncommitted preview. The angle switch updates that preview and leaves the input intact. Enter commits the result as **Ans**. Clicking Convert first evaluates any unfinished edit. A failed operation leaves the expression available for correction and preserves the last good answer. Recall cycles backward through up to 20 successful results and conversions in memory, restoring the formula, value and unit. Ans starts at zero.

## Controls

| Input | Action |
| --- | --- |
| Digits, `.`, `e` or `E` | Decimal or scientific notation such as `1e-3`. The EE key inserts E. |
| `+`, `-`, `*`, `/`, `^`, `!`, `(`, `)` | Arithmetic, power, postfix factorial and grouping. The keypad also accepts −, × and ÷. |
| Enter or the = button | Commit. At the end of a committed expression an operator continues from Ans and a digit starts fresh. |
| Backspace, Delete, arrows, Home, End, Ctrl+A, Ctrl+C, Ctrl+V | Standard GTK entry editing. Keypad inserts replace the current selection. |
| Escape or C button | Clear the entry and keep Ans. |
| `pi`, `π`, `e`, `Ans` | Constants and last answer. Use explicit multiplication, as in `2*pi`. |
| `sq`, `sqrt`, `inv`, `fact`, `ln`, `log10` (or `log`), `exp` | Square, square root, reciprocal, factorial, natural log, base-10 log and exponential. |
| `sin`, `cos`, `tan`, `asin`, `acos`, `atan` | Direct functions use the active input unit. Inverses return angles in that unit. |

Function names ignore ASCII case and require parentheses. Most function keys insert a name and opening parenthesis. Supply the argument and close it with `)`. The n! button goes after a value. Powers associate to the right, with `-2^2` equal to −4.

## Limits

- Up to 512 UTF-8 bytes per expression and 48 nested signed-power parser calls, counting parentheses, function arguments, signs and powers. Only real arithmetic is supported.
- Calculations and Ans use binary64. The display rounds to 12 significant digits, strips trailing fractional zeros and switches to scientific notation for extreme values. Conversion keeps full precision until the rounded entry is edited. Underflow may round to zero. Overflow produces an error.
- Factorial accepts integers from 0 through 170. Zero raised to a nonpositive exponent and negative bases with fractional exponents are rejected.
- Floating-point trig can leave a tiny residual at exact zeros. For tangent, the calculator rejects angles whose absolute cosine is at most `max(1e-14, 5e-16 * abs(radians))` to account for rounding near odd quarter-turns. Degree arguments are first reduced modulo 360.

## Tests

Run the production parser and session tests from the museum root with Nim alone.

```sh
cd nim
for suite in engine session; do
  nim c -r --parallelBuild:2 --nimcache:.build/test-"$suite" \
    --out:bin/test-"$suite" tests/test_"$suite".nim || exit 1
done
```

The packaged window was also exercised under a private Xvfb display with xdotool and GTK accessibility queries. Checks covered typing, clicks, repeated unfolding, cursor placement, focus, both directions of conversion, history, error correction and closing the window.

## References

Owlkettle source and examples at the selected release

https://github.com/can-lehmann/owlkettle/tree/v3.1.0

Owlkettle tutorial on viewable state and automatic updates

https://can-lehmann.github.io/owlkettle/docs/tutorial.html

GNOME guidance on grouped controls and action buttons

https://developer.gnome.org/hig/patterns/controls/buttons.html
