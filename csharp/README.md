# Ledger

Ledger is a C# scientific calculator for Arch Linux x86-64. The editable expression stays above a live numeric preview. Press Enter to commit a value to **Ans**. Use the **M** menu to keep three intermediate values at full precision.

## Build and run

From the repository root, use Bash and the .NET 10 SDK. The first build needs network access to https://api.nuget.org/v3/index.json for the desktop, Fluent theme and Inter font packages, the Linux app host and their dependencies. The project locks the NuGet graph in `Desktop/packages.lock.json` and caches downloads under `csharp/.cache/`.

```sh
./csharp/build.sh
./csharp/bin/calc-gui
```

For a standalone copy of the directory, use `./build.sh` and `./bin/calc-gui` inside it. The executable is framework-dependent. Keep the entire published `bin/` directory together and install the .NET 10 runtime on the target machine. The application uses Avalonia's X11 backend, so it needs a working X11 or XWayland session and the usual X11 client libraries. The tested Arch setup included `libx11`, `libice`, `libsm`, `libxext`, `libxrandr`, `libxi`, `libxcursor`, `libxrender`, `libxfixes`, `fontconfig` and `freetype2`.

Tested with Arch packages `dotnet-sdk-10.0` and `dotnet-runtime-10.0` (SDK 10.0.116 and Microsoft.NETCore.App 10.0.16), Avalonia.Desktop, Avalonia.Themes.Fluent and Avalonia.Fonts.Inter 11.3.24.

## Calculate

For example, type `sqrt(3^2+4^2)*sin(30)` in **DEG** and press Enter for **2.5**. Type `*4` and press Enter again for **10**. An operator at the end of a committed expression continues from **Ans**. A digit there starts fresh. Move the caret or select text to edit the original expression. A function key wraps a selection or inserts its name and opening parenthesis. Close it with `)`.

| Control | Keyboard |
| --- | --- |
| Enter an expression | Digits, decimal point, `e` or `E` for scientific notation, parentheses, `+ - * / ^ !` |
| Calculate | Enter or `=` in the field |
| Edit | Arrows, Home, End, Backspace, Delete and standard selection and clipboard shortcuts |
| Clear expression | Escape |
| Choose Alpha, Beta or Gamma | Ctrl+1, Ctrl+2 or Ctrl+3 |
| Store, recall or clear the active register | F2, F3 or F4 |
| Toggle DEG and RAD | F6 |
| Navigate controls | Tab, Shift+Tab and Space |

Open **M** to see all three registers and their values. The active one is labeled and outlined. **Store** evaluates the current expression and saves the result. **Recall** inserts a parenthesized number, so a recalled negative value is a single operand even when raised to a power. **Clear register** in the menu affects only the active register.

Try storing 8 in Alpha, then selecting Beta and storing 2. Select Alpha, recall, press ÷, select Beta, recall and press Enter for **4**. Clearing the expression preserves both memory and Ans. They reset when the application closes.

## Expression rules

- Use explicit multiplication. For example, write `2*pi`. Names are case-insensitive. Constants are `pi` or π, `e` and `Ans` (initially zero). The symbols ×, ÷ and − also work.
- Factorial binds before power. Powers associate to the right and bind more tightly than a leading sign, so `-2^2` gives −4. Use `(-2)^2` for 4.
- The keypad exposes `sq`, `sqrt`, `inv`, `!` (also `fact(x)`), `ln`, `log` (also `log10`), `exp`, `sin`, `cos`, `tan`, `asin`, `acos` and `atan` directly. The three inverse functions have their own keys.
- **DEG** is the default. The selected unit applies to trig inputs and inverse outputs. Changing it refreshes the preview without changing the stored answer. Press Enter to commit the new result.
- The evaluator allows 512 UTF-16 code units and 64 nested groups, signs or exponent steps. It uses finite binary64 real numbers and displays up to 12 significant digits, switching to scientific notation as needed. Memory uses round-trip decimals. Tiny results can underflow to zero, and integer precision decreases beyond 2⁵³.
- Factorials require integers from 0 through 170. Zero raised to a nonpositive power is rejected. Direct trig inputs are limited to magnitude 10¹² in the selected unit. Tangent rejects odd quarter-turns, allowing two units of floating-point spacing for rounding in radians.
- A failed calculation keeps the expression editable and preserves Ans. Correct the input and press Enter again.

## Design and verification

The Fluent window uses Inter, a dark slate background and mint highlights for the selected register, angle mode and primary actions. Lighter digit keys separate number entry from scientific operations. The first tab stop is an Avalonia TextBox. C# constructs the controls directly, with ICommand availability and automation names on the controls, a live error message and an independently testable desk model. The expression scrolls horizontally, and the answer scales down to fit at the minimum window size of 466 × 540 logical pixels.

Run the independent test entry point from the repository root. It compiles the same calculation and model files as the desktop project. It needs no display or test framework.

```sh
dotnet run --project csharp/Checks
```

The packaged application was also exercised on a private Xvfb 26.1.0 display using xdotool 4.20260303.1. Checks covered pointer and keyboard entry, the register example, clearing one register, resizing, angle changes, recovery after division by zero and closing the window.

## Toolkit references

https://docs.avaloniaui.net/docs/fundamentals/coded-ui

https://docs.avaloniaui.net/docs/reference/controls/flyouts

https://www.nuget.org/packages/Avalonia.Desktop/11.3.24
