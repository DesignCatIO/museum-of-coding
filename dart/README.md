# Fold

Fold is a Material scientific calculator for Flutter on Linux. The dark display
keeps the editable expression above a live answer. Press Enter to save it. The
answer turns lime, matching the selected angle unit. Violet keys group the
operators, blue-green keys group scientific functions, and the coral AC key
clears the editor. Hover over a key for its name.

## Build and run

Use Arch Linux x86-64, Bash, GNU coreutils, Git and a writable Flutter SDK
with Linux desktop support and its bundled Dart on PATH. The native build
needs Clang, CMake, Ninja, pkgconf, the C++ standard library and GTK 3 with
GLib and GIO headers. Running the bundle requires GTK 3, a graphical session
and an OpenGL-capable driver. The tested system used Flutter 3.50.3 stable
with Dart 3.14.3, Clang 23.1.7, CMake 4.5.2, Ninja 1.13.2, pkgconf 3.0.11
and GTK 3.24.52.

From the repository root, run

```sh
./dart/build.sh
./dart/bin/calc-gui
```

From the standalone project directory use `./build.sh` and `./bin/calc-gui`.
The build runs `flutter pub get --enforce-lockfile` followed by
`flutter build linux --release --no-pub`. Keep the entire generated `bin/`
directory together, including `data/` and `lib/`. The application runs locally
and the release bundle needs no SDK.

Flutter may download missing engine artifacts from https://storage.googleapis.com
and packages from https://pub.dev on first use. The lockfile includes
`material_ui` 1.14.0, Flutter's Material package, and the test and lint
dependencies. With the SDK artifacts and Pub cache populated, use
`FOLD_OFFLINE=1 ./dart/build.sh` to resolve packages offline.

The Arch `flutter-bin` wrapper can require a writable overlay. In a restricted
environment where its mount was unavailable, the build used a private copy of
the installed SDK. To reproduce that setup in a shell with roughly 3 GB free,
run these commands before building.

```sh
work=$(mktemp -d /tmp/fold-sdk.XXXXXXXX)
cp -R --preserve=timestamps /opt/flutter "$work/sdk"
export PATH="$work/sdk/bin:$PATH" PUB_CACHE="$work/pub"
flutter --version
```

## Controls

| Input | Effect |
| --- | --- |
| Digits, decimal point, `1e-3` | Enter numbers. EE inserts the exponent marker. |
| `+`, `-`, `*`, `/`, `^`, `!`, `(`, `)` | Arithmetic, powers, factorial and grouping. The editor also accepts −, × and ÷. |
| Enter, keypad Enter, `=` | Commit the result in the editor. |
| Backspace, Delete, arrows, Ctrl+A/C/V | Standard Flutter text editing. The backspace button also removes selections. |
| Escape or AC | Clear the expression while retaining Ans, mode and history. |
| Tab, Shift+Tab, Space | Move between controls and activate the focused button. |
| Advanced | Unfold the scientific keys. Inverse trig keys sit directly below their forward functions. |
| DEG or RAD | Select the input unit for trig and output unit for inverse trig. DEG is initial. |
| History | Select a row to load its full-precision result. Clearing history preserves Ans. |

A single controller survives resizing. Below 840 logical pixels wide,
History opens as a sheet. Wider windows show the list beside the keypad.
Use at least 360 × 540 logical pixels. The keypad scrolls in short windows
and reflows for larger text. A long result scrolls horizontally.

Names are case insensitive. Use `pi` or π, `e`, `Ans`, `square(x)`, `sqrt(x)`,
`inv(x)`, `fact(x)`, `ln(x)`, `log10(x)` or `log(x)`, `exp(x)`, `sin(x)`,
`cos(x)`, `tan(x)`, `asin(x)`, `acos(x)` and `atan(x)`. Function keys insert
the opening parenthesis. Close it with the ) key. Use explicit multiplication,
for example `2*pi`. Powers associate right and bind more tightly than unary
minus. Use `(-2)^2` to square a negative base.

Try `sqrt(3^2+4^2) + sin(30)` in DEG. Press Enter to save **5.5**, then type
`*2` and press Enter for **11**. An operator after a saved calculation
continues with Ans. A digit starts a new calculation. Move the caret into the
expression or select part of it to edit the original. Changing mode affects
new calculations and uncommitted input. Saved results keep their original
units. History retains the 40 most recent successes for the current session.

## Limits and recovery

The parser accepts up to 512 UTF-16 code units and 48 levels of nesting,
including signs and powers. It uses real IEEE 754 doubles. The readout
rounds to 12 significant digits and switches to scientific notation below
1e-6 in magnitude or at 1e12 and above. Ans keeps the unrounded double.
Binary rounding and underflow to zero are possible. Factorials accept whole
numbers from 0 to 170 and can be approximate. Trig inputs are limited to
one billion quarter-turns. Tangent rejects odd quarter-turns, including
inputs within 1e-14 of the axis in the selected unit. Zero raised to a
nonpositive power is undefined.

An incomplete expression shows a dash. Enter reports the error and leaves
the expression editable. For example, after `1/0`, press Backspace, type
`4` and press Enter to obtain **0.25**. A failure leaves Ans and history
unchanged.

## Checks

After building, run these commands inside `dart/`.

```sh
flutter analyze --no-pub
flutter test --no-pub --concurrency=1
```

The tests cover the parser, controller, keyboard and pointer interaction,
layout changes and 200% text scaling. The packaged application was also
exercised under a private Xvfb display using xdotool, including resizing,
changing angle mode and correcting division by zero.

Flutter references

- https://docs.flutter.dev/platform-integration/desktop
- https://docs.flutter.dev/ui/adaptive-responsive/best-practices
- https://api.flutter.dev/flutter/widgets/Shortcuts-class.html
- https://api.flutter.dev/flutter/widgets/EditableText-class.html
