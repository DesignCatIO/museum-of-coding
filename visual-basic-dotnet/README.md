# FormCalc

FormCalc is a Visual Basic .NET scientific calculator for an Arch Linux x86-64 desktop. It uses the classic VB control array pattern. A command index travels through the GTK signal's user data to one `Select Case` in `Calculator.Press`. Hover over a key to see its index and action. The footer reports the last command.

The inset readout reserves one line for the pending operation and errors. The 6 × 6 grid groups direct and inverse trigonometry across the top, separates numeric and operator keys by color and gives the default equals button a double border. GTK controls sizing, focus and tab traversal. A framed memory register and angle options stay visible. There is no shift layer.

## Build and run

Install the Arch packages `dotnet-sdk-10.0`, `dotnet-targeting-pack-10.0`, `dotnet-runtime-10.0`, `gtk3`, `pkgconf`, `bash` and `coreutils` with their dependencies. Tested with .NET SDK 10.0.116, runtime and targeting pack 10.0.16, GTK 3.24.52, pkgconf 3.0.11, Bash 5.3.20 and coreutils 9.12. The build requires GTK 3.24 and uses the installed .NET packs. No extra workloads, NuGet packages or downloads are required. The SDK may print a workload verification notice on first use.

From the repository root on a graphical desktop, run

```sh
./visual-basic-dotnet/build.sh
./visual-basic-dotnet/bin/calc-gui
```

The executable needs its adjacent DLL, JSON and CSS files and an installed .NET 10 runtime. The scripts resolve paths from their own locations. To use the folder independently, run `./build.sh` and `./bin/calc-gui` inside it.

## Operation

Press `2 + 3 × 4 =` to get **20**. Pressing × computes 5 immediately and puts `5 ×` on the upper line. A second operator before another entry replaces the first. Equals with no new operand cancels the pending operator. Repeated equals leaves the result alone. A digit after a result begins a fresh entry, while an operator continues from that result.

| Input | Action |
| --- | --- |
| 0–9 and keypad digits | Enter digits |
| Period, comma or keypad decimal | Enter a point once, displayed as `.` in all locales |
| `+`, `-`, `*`, `/`, `^` | Add, subtract, multiply, divide or raise to a power |
| Return, keypad Enter or `=` | Equals, independent of button focus |
| F9 or `!` | Change sign or apply factorial, respectively |
| Backspace or ← button | Remove a digit or point from a typed entry |
| Delete or CE | Replace this operand with zero, preserving the pending operation |
| Escape or AC | Clear calculation, preserving memory and mode |
| Tab, Shift+Tab, arrows and Space | Navigate GTK controls and activate the focused control |
| Ctrl+Q | Close |

Click any scientific button to apply it to the displayed operand. π and e insert constants. The angle radios select the input unit for sin, cos and tan and the output unit for asin, acos and atan. DEG is initially selected. Switching modes leaves the current number alone.

For example, enter `1.5 + 2.25 =` to get **3.75**. Click MS to store it. Enter `+ 9 CE MR =` for **7.5**. M+ adds the display to memory, starting at zero. MC empties it. Memory lasts until the application closes.

## Precision and recovery

- Enter up to 15 digits including a leading zero. Extra digits produce a warning. Use Backspace to edit. Results use binary64 throughout and round to 14 significant digits for display with .NET's invariant G14 format, including scientific notation. Floating-point roundoff and underflow to zero are possible. Signed zero is normalized.
- Factorial accepts integers from 0 through 170. Powers use real-valued `Math.Pow` and reject zero raised to a nonpositive exponent. Logarithms need positive inputs. Division by zero, nonfinite results and invalid real domains raise visible errors.
- DEG inputs are reduced by whole turns. Direct RAD functions accept magnitudes up to 100 million radians. Tangent rejects inputs near odd quarter-turns when the absolute cosine is at most `1e-14 × max(1, |angle in radians|)`.
- Errors leave the number and pending operator available. For `9 ÷ 0 =`, press `CE 3 =` to obtain **3**. Typing a digit directly after an arithmetic error also replaces the faulty entry. Only typed entries support Backspace.

## Verification

For GUI tests also install `xorg-server-xvfb` (26.1.0), `xorg-xauth` (1.1.5), `xorg-xdpyinfo` (1.4.0), `util-linux` (2.42.4), `dbus` (1.16.6) and `xdotool` (4.20260303.1). Enable the en_US.UTF-8 locale.

```sh
./visual-basic-dotnet/tests/run.sh
```

The script builds, runs 58 VB engine checks under the de-DE numeric culture, then tests GTK and the packaged launcher under en_US.UTF-8. For engine checks alone use `dotnet run --project visual-basic-dotnet/tests/EngineTests.vbproj --disable-build-servers`.

Each GUI test runs on an authenticated private Xvfb server with a temporary home, runtime directory and session bus. The wrapper forces X11, removes Wayland variables and requires a successful display query before launching. The widget tests use GTK properties and clicks, force garbage collection, count Return activations and exercise focus, angle conversion, correction, memory and recovery. The launcher test sends keys to the new window and waits for clean exit.

The full suite passed from both the repository root and an isolated export of this folder. The tested GTK theme allocated 482 × 564 initially and 462 × 551 at minimum with a long scientific result, error and pending operation. Font and theme differences may affect dimensions.

## Implementation references

Microsoft's discussion of VB control arrays and event handling

https://learn.microsoft.com/en-us/archive/msdn-magazine/2003/may/using-net-programming-events-of-the-framework-class-libraries

.NET platform invocation and GTK signal signatures

https://learn.microsoft.com/en-us/dotnet/standard/native-interop/pinvoke

https://docs.gtk.org/gobject/func.signal_connect_data.html

https://docs.gtk.org/gtk3/signal.Widget.key-press-event.html
