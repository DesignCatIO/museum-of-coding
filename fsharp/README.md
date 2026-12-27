# Lambda · Equation pad

Lambda is a desktop scientific calculator for Arch Linux x86-64. The editable expression and result share a central axis. A narrow line under the value shows the last reduction, such as `2 + 12` for `2+3*4`, or the column where parsing or evaluation stopped. The left keypad keeps inverse functions visible beside their forward group. The larger right keypad favors repeated arithmetic.

The design follows the F# model–view–update tradition. A discriminated union describes the empty, preview, problem and confirmed states. Every edit and key action goes through `Model.update`. A FuncUI virtual view describes the Fluent controls. Avalonia keeps the native single-line editor, caret and selection across updates. The engine reads only its own expression grammar.

## Build and run

Tested with Bash 5.3, .NET SDK 10.0.116 including F# Interactive, .NET runtime 10.0.16 and FSharp.Core 10.0.115. Use the Arch `dotnet-sdk-10.0` and `dotnet-runtime-10.0` packages. The framework-dependent Linux x64 app uses X11 or XWayland. The tested desktop has `libx11`, `libice`, `libsm`, `libxrandr`, `libxi`, `libxcursor`, `libxext`, `libxrender`, `libxinerama`, `libxfixes`, `libglvnd`, `fontconfig`, `freetype2` and `ttf-dejavu`.

Run from the museum root on a graphical desktop.

```sh
./fsharp/build.sh
./fsharp/bin/calc-gui
```

Inside a standalone copy, use `./build.sh` and `./bin/calc-gui`. Keep the `bin/pad` directory beside the launcher. The first build needs network access to NuGet. The build restores Avalonia.Desktop and Avalonia.Themes.Fluent 12.2.2, Avalonia.FuncUI 2.0.0 and the transitive packages in `packages.lock.json`, including SkiaSharp and HarfBuzzSharp. The default download cache lives under `.cache/`. Existing `DOTNET_CLI_HOME` and `NUGET_PACKAGES` settings take precedence.

## Using the pad

1. Type `2+3` and press Enter. The mint Saved value and Ans both read 5.
2. Type `sin(30)`. With DEG active the lilac Preview reads 0.5. Click RAD to see approximately −0.988031624 then DEG to return to 0.5. Ans remains 5.
3. Delete the closing parenthesis. The value disappears and the caption identifies the missing parenthesis. Restore it and press Enter to save 0.5.
4. Type `*10` to continue as `Ans*10`. Enter saves 5 again.

The angle switch sets the units for direct trig inputs and inverse trig outputs. It recalculates pending expressions immediately. A confirmed value stays fixed until the next successful confirmation. Clear and errors retain Ans for the current window session.

| Key or input | Behavior |
| --- | --- |
| Digits, decimal point, letters | Edit at the caret. At the end of a confirmed expression they begin a new calculation. |
| `+`, `-`, `*`, `/`, `^`, `!` | Continue from a confirmed answer or insert an operator. Also accepts `− × ÷`. |
| Enter or the = button | Confirm a valid preview. |
| Backspace, Delete, arrows, Home, End, Shift, Ctrl+A | Native correction, navigation and selection. Click a keypad button to replace a selection. |
| Escape or Clear | Clear the expression. |
| Tab, Shift+Tab, Space | Move focus between controls and activate a focused button with Space. |
| Ctrl+Q | Close the window. |

Use explicit multiplication and parentheses, for example `2*pi`, `sqrt(sqr(-4))`, `1e-3*1000` or `2^-3`. Names are case insensitive. The constants are `pi` or π, `e` and `Ans`. Functions are `sin cos tan asin acos atan ln log10 exp sqr sqrt inv fact`. Function buttons insert the name and opening parenthesis. Finish with the right parenthesis key. The x! key appends postfix factorial and xʸ inserts power. Factorial binds first, powers associate to the right, then signs, products and sums follow.

## Numerical limits

The evaluator accepts up to 512 UTF-16 code units and 48 nested groups, calls, signs or powers. Numbers use invariant-culture binary64 with a decimal point. Results show up to 15 significant digits with scientific notation for long magnitudes. Ans keeps the original double. Exact negative zero displays as zero. Underflow can round to zero and trig results can have small residuals.

Only real finite results are accepted. Zero raised to a nonpositive power is rejected. Factorials require integers from 0 through 170. Degree inputs are reduced modulo 360. Direct trig in RAD accepts magnitudes up to 10¹² radians. Tangent rejects inputs where the absolute cosine is below the larger of 10⁻¹² and 5 × 10⁻¹⁶ times the absolute radian argument. Precision near singularities and at large magnitudes is limited.

## Verification

Run the build first. The GUI test also needs `xorg-server-xvfb` (tested 26.1.0), `xorg-xauth`, `xorg-xdpyinfo`, `xdotool` (4.20260303.1), `dbus` (1.16.6), `util-linux` and GNU coreutils.

```sh
dotnet fsi fsharp/EngineTests.fsx
dotnet fsi fsharp/ModelTests.fsx
./fsharp/test-gui.sh
```

The GUI script creates a private Xvfb display, home, runtime directory and D-Bus session, unsets Wayland variables and checks X11 readiness. It exercises the launcher with xdotool, then repeats the sequence using the published window class and checks widget properties in F#. The checks cover the 690 × 620 launch layout and 600 × 560 minimum, all key labels and bounds, focus, editing, mode switching, recovery and close. Output is text only.

## References

https://funcui.avaloniaui.net/

https://www.nuget.org/packages/Avalonia.FuncUI/2.0.0

https://www.nuget.org/packages/Avalonia.Desktop/12.2.2

https://api.nuget.org/v3/index.json
