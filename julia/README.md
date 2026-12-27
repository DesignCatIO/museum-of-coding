# Folio

Folio is a scientific calculator in Julia and Gtk4.jl. A scrollable notebook keeps each numbered expression, angle mode and result together. The editor and keypad stay in place. Violet prompts and function keys distinguish input from the green output rows. The three colored dots, Julia's `//` fraction display and numeric type labels make the computation visible.

## Build and run

Use an x86-64 Arch Linux desktop, Julia 1.13 with its standard libraries, a POSIX shell, coreutils and DejaVu fonts. The first build needs network access for Julia's General registry, package sources and Linux binary artifacts including GTK. Julia Pkg uses the checked-in project and manifest, with an ignored local depot under `.depot/`. Allow about 500 MB of storage. No global Julia project changes are needed.

Run from the repository root.

```sh
./julia/build.sh
./julia/bin/calc-gui
```

From an independent copy of this directory, use `./build.sh` and `./bin/calc-gui`. Keep the launcher with its source, stylesheet, metadata and depot. The build limits precompilation to one task. Loading Julia and compiling callbacks can take several seconds. GtkApplication owns the main loop until the window closes.

Tested on Arch Linux with Julia 1.13.5, Gtk4.jl 0.7.15, GTK4_jll 4.18.6+0 and DejaVu 2.37. The initial window is 564 × 680 logical pixels. GTK measured a minimum of 500 × 606 with the tested fonts and theme.

## Try a calculation

1. Type `1/3` and press Enter. The first answer shows `1//3` and `0.3333333333333`.
2. Click that output. The editor inserts `Out1`, a reference to its full value. Type `*3` and press Enter to get exactly 1. The first row stays unchanged.
3. In DEG, enter `asin(0.5)` for 30 degrees. Switch to RAD and enter `cos(pi)` for −1. The mode applies to forward inputs and inverse outputs in the current calculation. Earlier rows retain their original modes.
4. Enter `sqrt(-1)`. The editor keeps the expression and shows the problem below it. Remove the minus and run again. Only successful entries change `Ans`.

## Keys and functions

| Control | Effect |
| --- | --- |
| Enter or Run | Commit the current expression |
| Backspace, Delete, arrows, Home, End | Edit with the native GTK entry. Standard selection and clipboard shortcuts work. |
| Esc or Clear | Clear just the draft. Press this before a fresh negative number after a result. |
| Ctrl+Q | Close the window |
| `+ - * / ^ !` | Arithmetic, powers and postfix factorial. An operator immediately after a result continues from `Ans`. A digit starts fresh. |
| `( )`, decimal point, `e` or `E` | Grouping, decimal literals and scientific notation such as `1.25e-3` |
| `pi` or `π`, `e`, `Ans`, `Out3` | Constants, last successful answer and a numbered output |
| `square`, `sqrt`, `inv`, `fact` | Square, square root, reciprocal and factorial |
| `ln`, `log10` or `log`, `exp` | Natural log, common log and exponential |
| `sin`, `cos`, `tan`, `asin`, `acos`, `atan` | Trigonometric functions and their inverses |

Function keys enter the opening parenthesis. With a selection they wrap the selected expression. Inverse functions have dedicated keys. Names are case insensitive. Use explicit multiplication. Powers associate to the right and bind tighter than unary minus, so `-2^2` yields −4. Use `/` to type fractions. The parser accepts only calculator expressions.

## Precision and limits

- Integer and decimal literals become `Rational{BigInt}`. Dispatch preserves exact arithmetic for division, integer powers and perfect rational square roots. Constants, transcendental functions, other roots, fractional powers and mixed arithmetic explicitly use Float64.
- The decimal readout rounds to 13 significant digits and switches to scientific notation as needed. The notebook retains the original number. Long expressions and exact forms may be ellipsized. Hover over the expression or output for detail. Output tooltips show up to 80 characters.
- Limit each expression to 256 characters and 32 recursive parsing levels. Scientific exponents range from −324 to 324. Exact powers permit integer exponents of magnitude up to 4096. Exact numerators and denominators are limited to 4096 bits each. Every result must have a finite Float64 representation, and a nonzero rational must survive conversion as nonzero. Floating operations can underflow to zero.
- Real numbers only. Factorials accept integers from 0 to 170. Forward angles are bounded by 10¹² in the selected units. Tangent rejects odd quarter turns within two floating-point spacings of the quarter-turn count. Julia's integer power convention gives `0^0 = 1`.
- History lives in memory for one session. Each successful calculation adds GTK widgets, so very long sessions consume additional memory.

## Tests

Run after building, from the repository root. The first command uses Julia Test on the production parser, arithmetic and state transitions without a display.

```sh
JULIA_DEPOT_PATH="$PWD/julia/.depot:" julia --startup-file=no --project=julia julia/test/runtests.jl
./julia/test/gui.sh
```

The second command requires Xvfb, xdpyinfo and grep. It creates and verifies a private display, disables Wayland, isolates desktop settings and tests GTK allocations, focus, edits and error feedback. The packaged launcher was also exercised with xdotool using its window ID on private Xvfb. Tested with xorg-server-xvfb 26.1.0, xorg-xdpyinfo 1.4.0 and xdotool 4.20260303.1.

## References

Julia multiple dispatch

https://docs.julialang.org/en/v1/manual/methods/

Gtk4.jl widgets, signals and the application loop

https://juliagtk.github.io/Gtk4.jl/stable/

https://juliagtk.github.io/Gtk4.jl/stable/howto/nonreplusage/
