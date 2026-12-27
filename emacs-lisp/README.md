# Lambda · Scientific RPN in Emacs Lisp

Lambda opens a calculator buffer in graphical GNU Emacs. Try `2 RET 3 RET 4 * +`. Multiplication replaces 3 and 4 with 12, then addition combines that with 2 to leave **14**. Press `u` to get 2 and 12 back.

## Build and run

Use Arch Linux x86-64 with Bash, GNU coreutils and GNU Emacs 29.1 or later built with X support. Launch on an X11 display or through XWayland. Everything else, including ERT and the text button library, comes with Emacs. No dependency downloads, package archive, init file or running Emacs server are needed.

From the repository root run

```sh
./emacs-lisp/build.sh
./emacs-lisp/bin/calc-gui
```

The build byte-compiles the two local features, treats compiler warnings as errors and prints the launcher path on success. Keep the generated `bin/` contents together. Rebuild after changing Emacs versions. The scripts resolve paths from their own locations. Inside an isolated project copy the commands are `./build.sh` and `./bin/calc-gui`.

The launcher uses `emacs -Q`. The minimum supported frame is the launch size of 59 columns by 34 lines with the tested default fixed-pitch font (8 × 18 pixel cells). Enlarge the frame if a different font or scaling leaves too little vertical space. Run `M-x lambda-rpn` for a second independent calculator. Switch buffers with `C-x b`.

## Reading the buffer

The four stack rows follow the classic calculator convention. X, the top of the stack, sits closest to the entry strip. The larger mint number is the next operand. Y is the left operand in a binary operation. For example, `7 RET 2 -` computes 7 − 2. The mode line counts all stored values, including those above T. Drop a value to bring the next one into view.

The prompt keeps unfinished digits separate from the stack. A thin cursor marks point. The text buttons inherit the editor font and show their shortcuts on hover. Teal and violet distinguish direct and inverse trig functions. Amber marks arithmetic operations and keyboard focus. Click any button, or move point with TAB and press RET or Space. Activation returns point to the prompt.

| Keys | Action |
| --- | --- |
| `0`–`9`, `.`, Backspace | Type a decimal or remove its last character |
| `_` (±) | Toggle the entry sign, or negate X on an empty entry. With an empty stack it can start a minus sign |
| `RET` | Push the entry, or duplicate X if the entry is empty. With neither, display a diagnostic |
| `+`, `-`, `*`, `/`, `^` | Compute Y + X, Y − X, Y × X, Y ÷ X or Y raised to X |
| `x`, `d`, `k` | Exchange X and Y, drop X, clear stack and entry |
| `u`, `C-_`, `C-/` | Undo the last successful stack action once, restoring its prior entry too |
| `r`, `v`, `i`, `!` | Square, square root, reciprocal, factorial |
| `p`, `e` | Push π or Euler’s number |
| `l`, `L`, `E` | Natural log, base-10 log, exponential |
| `s`, `c`, `t` | Sine, cosine, tangent |
| `S`, `C`, `T` | Inverse sine, cosine, tangent |
| `a` | Switch between degrees (initial) and radians |
| TAB, Shift-TAB | Visit the next or previous button and cycle back to the prompt |
| `C-g`, `C-x C-c` | Standard Emacs quit and exit commands |

An operator uses pending digits exactly once. Constants push the entry first. Drop with a completed pending number discards just that number. The stack holds 16 values and checks capacity after each complete action, so a binary operation can still consume a new entry at capacity. Changing the angle unit affects trig inputs and inverse outputs, leaving stored values and undo history alone.

Errors leave operands, pending digits and undo history intact. Try `8 RET 0 /`, then Backspace, `4 /` to get **2**. For a signed second operand, type its digits before pressing ±.

## Numeric scope

Input accepts up to 18 characters including sign and point. The engine parses decimal numbers only. It uses Emacs floating-point primitives and never evaluates input as Lisp or calls Calc. Binary64 retains about 15–17 significant decimal digits with a finite magnitude limit near 1.798 × 10³⁰⁸. The display rounds to 12 significant digits with compact scientific notation and normalizes signed zero. Calculations retain the underlying float.

Factorials accept whole values from 0 through 170. Powers require integer exponents for negative bases and positive exponents for zero. Division by zero, invalid real domains, nonfinite results and products, quotients, powers or exponentials that underflow to zero produce diagnostics. Tangent rejects odd quarter turns in degrees and radian inputs with absolute cosine below 10⁻¹⁴. Very large angles, inputs near poles and decimal values near domain boundaries are subject to floating-point error. There is no complex arithmetic or arbitrary precision.

## Tests

From the repository root run

```sh
emacs -Q --batch -L emacs-lisp -l lambda-rpn-test -l lambda-rpn-mode-test \
  -f ert-run-tests-batch-and-exit
```

For an isolated copy, change `-L emacs-lisp` to `-L .` inside that directory. The tests exercise the production engine and keyboard dispatch, including focus traversal, undo, independent buffers, overflow and domain recovery.

Tested on Arch Linux with Emacs 31.1-2 (GTK3/X11), Bash 5.3.20-1 and coreutils 9.12-3. GUI checks used xorg-server-xvfb 26.1.0-4, xorg-xdpyinfo 1.4.0-1 and xdotool 4.20260303.1-1 on a private X display. The checks measured rendered text against the window, clicked the angle toggle, mixed keyboard input with ENTER and division clicks, recovered from zero division and closed with `C-x C-c`.

The installed GNU Emacs Calc manual’s “RPN Calculations and the Stack” section describes the stack convention. The Emacs Lisp reference covers the button and mode-line APIs.

https://www.gnu.org/software/emacs/manual/html_node/calc/

https://www.gnu.org/software/emacs/manual/html_node/elisp/Buttons.html

https://www.gnu.org/software/emacs/manual/html_node/elisp/Mode-Line-Format.html
