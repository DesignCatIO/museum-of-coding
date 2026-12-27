# Lambda Stack

A Common Lisp scientific RPN calculator for Arch Linux x86-64. The transcript on
the left is a short Lisp-machine-style listener. Each output and each stack
value is a McCLIM presentation. Clicking its digits sends the original number
through a presentation-to-command translator, even if the text was rounded.
The command menu, keycaps and keyboard use the same command table.

The bottom row of the stack is X. Its amber band matches Enter. Both columns
grow upward to keep the current values near the numeric prompt. The fixed
840 × 670 client area reserves room for eight levels, the prompt and separate
inverse trig keys. The caret marks the single keyboard input location. No
shift layer or command-line expression evaluator is needed.

## Building and running

Use Bash, coreutils, tar, gzip, curl with trusted HTTPS certificates, and SBCL
with its bundled ASDF. The desktop needs X11 or XWayland with a working
DISPLAY. Tested with SBCL 2.6.11, ASDF 3.3.1, curl 8.24.0, McCLIM 1.0.0
(2026-12-26 snapshot) and CLX (2026-11-29 snapshot).

Run from the museum root on your desktop.

```sh
./common-lisp/build.sh
./common-lisp/bin/calc-gui
```

The first build downloads 20 Quicklisp source archives over HTTPS, verifies
their SHA-256 digests from `dependencies.lock`, then compiles the ASDF
system. It selects McCLIM's core, CLX TrueType backend and DejaVu fonts
without the unrelated PDF and experimental backends. Archives, sources,
compiler output and logs stay in `.build/`. Rebuilds reuse cached archives
offline. Upstream compilation warnings are recorded in `.build/compile.log`.
Keep `bin/`, `.build/` and the project sources together. The launcher runs SBCL
in script mode. No Quicklisp installation or user initialization is required.

## Using the listener

Type **2 Enter 3 ^**. The top value is 8. Click the **8** beside `(power)`
in the transcript, then press **+** for 16. You can reuse any of the last
eight outputs, including an old operand already consumed by an operation.

| Key | Action |
| --- | --- |
| 0–9, period | Append a digit or decimal point. The numeric keypad also works. |
| Enter | Push entry, or duplicate X if entry is empty. An empty stack gives an error. |
| n or ± | Toggle the entry sign. With no entry, negate X or begin a negative entry on an empty stack. |
| Backspace, Ctrl+U | Delete the last character or erase the entry. |
| +, -, *, /, ^ | Compute Y op X, where Y is the second value. |
| d, s | Drop X or swap X and Y. |
| !, p, e | Factorial, π or Euler's number. |
| g, r | Degrees or radians. |
| Escape | Clear the stack, entry and transcript. Keep the angle unit. |
| Ctrl+Q | Close the listener. |

All scientific operations have visible keys. DEG is the startup mode. It
converts trig arguments from degrees and inverse results back to degrees.
RAD uses radians throughout. Changing units leaves existing numbers intact.

An operation first pushes pending digits once. This includes Drop, Swap,
constants and presentation clicks. The final stack may contain up to eight
values. A binary command can consume pending input even at full capacity.
Errors leave the stack, transcript and entry untouched. For example, after
**7 Enter 0 /**, press **Backspace 2 /** for 3.5. If the bad operand was
already pushed, use Drop.

## Numeric boundaries

* The hand-written decimal parser accepts up to 16 characters with an optional
  leading sign, one optional point and at least one ASCII digit. Exponent
  entry, code and reader syntax are unsupported. Reader evaluation is disabled
  while the GUI runs.
* Calculations use SBCL double floats (roughly 15–16 significant digits,
  magnitude up to about 1.798e308). Display rounds to about 12 significant
  digits, trimming zeros and using scientific notation for small or large
  magnitudes. Floating-point trig can leave a tiny residual near a true zero.
* Factorials accept integers 0 through 170. Negative bases require whole
  exponents. Zero requires a positive exponent. Real-domain failures,
  division by zero, overflow and products that underflow to zero are errors.
* Tangent rejects odd quarter-turns and a small rounding neighborhood where
  the absolute cosine is at most the larger of 1e-14 and four double-float
  epsilons times the absolute angle in radians. RAD tangent arguments above
  1e12 in magnitude must be reduced first. DEG reduces modulo 360.

## Verification

```sh
sbcl --script common-lisp/tests.lisp
./common-lisp/build.sh
./common-lisp/test-gui.sh
```

The first suite tests the production Lisp functions without a display.
The second needs Arch packages xorg-server-xvfb (tested 26.1.0), xorg-xauth
(1.1.5), xorg-xdpyinfo (1.4.0), xorg-xprop (1.2.8), dbus (1.16.6),
util-linux (2.42.4), grep and xdotool (4.20260303.1). It checks a private
Xvfb before running the packaged launcher under a private bus and home.
It verifies focus, menu selection, keyboard and pointer actions, numeric
presentations, recovery, angle switching, a long factorial result and quit.
Test mode measures labels and keycaps using McCLIM text metrics and reports
session state as text. Both suites and repeat builds passed at the repository
root and in a standalone copy.

The McCLIM source archive includes the Guided Tour, Listener manual and CLX
implementation used to check presentation types, translators and gestures.

https://mcclim.common-lisp.dev/main.html

https://beta.quicklisp.org/dist/quicklisp/2026-12-26/releases.txt
