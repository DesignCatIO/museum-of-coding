# PyCalc

A Linux scientific calculator built with Python and Tkinter. The `>>>` prompt is an editable Tk entry. Try `sqrt(3**2 + 4**2)`, then press Enter and type `* 10`. PyCalc keeps the last answer as `Ans`.

![PyCalc showing sin(30) + sqrt(144) in degrees with a result of 12.5](preview.png)

## Build and run

From this directory, with Bash, uv and a system Python 3.11–3.15 with Tkinter installed, run

```sh
./build.sh
./bin/calc-gui
```

The script uses `/usr/bin/python3` for the distribution's Tk font support. Set `PYCALC_PYTHON` to select another Python with Tk. The first build downloads locked dependencies through uv. PyInstaller bundles Python, Tk and Pillow into a Linux executable for the build machine's architecture. Rebuild locally if the target system has an older glibc. The GUI needs an X11 or XWayland display.

To run the source directly, use `uv run --frozen --python /usr/bin/python3 python pycalc.py`.

## Using the calculator

- Type an expression or click the keys. In DEG mode, pressing `3`, `0`, then `sin` wraps the number in `sin(30)`. You can also select part of an expression and apply a function to it.
- Switch between DEG and RAD for trig functions. Press **2nd** for inverse trig, powers of ten, absolute value, cube, reciprocal and exponential.
- Press Enter or **=** to finish an expression and save it. PyCalc fills in missing closing parentheses. Esc closes history or clears the expression.
- Click the clock or press Ctrl+H for the last 100 calculations in this session. Click a row to restore its expression, angle mode and original value of `Ans`.
- Click the copy icon or press Ctrl+Shift+C to copy the result. Large integer results may appear in scientific notation on screen. Copy preserves their digits.

## Inside

`pycalc.py` builds the Tk canvas and handles input. `art.py` draws the keys and icons with Pillow. The blue trace is a decorative family of sine waves sampled with Python's `math.sin`.

`engine.py` parses a small arithmetic language without executing Python code. It accepts up to 256 characters, real numbers within the floating-point range and factorials from 0 to 170. Both `**` and `^` mean exponentiation. `log` is base ten, `ln` is natural, and `%` divides by 100. Floating-point results display up to 15 significant digits.

Run the arithmetic checks with `uv run --frozen --python /usr/bin/python3 python -m unittest`.
