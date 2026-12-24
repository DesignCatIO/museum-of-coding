# Can a shell script drive a graphical calculator on Linux?

**Yes.** A Bash script can ask a GUI tool to draw controls, read the user's selection, do the arithmetic and update the display. That earns Bash a **✓†** in the GUI column of `LANGUAGES.md`. The dagger identifies the separate helper.

The two windows below came from a Bash script running on Linux. Zenity returned the selected number on standard output. Bash calculated its factorial and passed the answer to a second dialog.

| Input | Output |
| --- | --- |
| ![Slider at 5](EVIDENCE/zenity/slider-5.png) | ![5! = 120](EVIDENCE/zenity/result-5.png) |

## Choosing a shell GUI

| Tool | What the shell can control | Use in a Bash calculator | Evidence |
| --- | --- | --- | --- |
| Zenity | Standard GTK dialogs, sliders and messages | Demonstrate one operation at a time | Tested below |
| YAD | Forms, buttons and tabbed dialogs | Try a keypad layout and test repeated input | Manual |
| GTK-server | GTK widgets, events and updates over a text connection | Possible persistent calculator window | Manual and upstream Bash examples |
| KDialog | KDE input and message dialogs | Alternative for individual questions | KDE guide |
| Xdialog | Traditional graphical dialog boxes | Historical desktop option | Project documentation |
| dialog | Text boxes and menus in a terminal | Optional terminal UI | Manual |
| whiptail | Terminal dialogs using newt | Optional terminal UI | Manual |

A terminal UI can complement the command line. It does not demonstrate graphical support. The survey treats standard input and command-line arguments as CLI inputs.

### How a persistent keypad could work

GTK-server documents a text interface to GTK and lists Bash, KornShell, Zsh, C shell, ash and AWK among tested clients. Its examples show that a shell script can keep a window open and handle events. Those demonstrations support the design below. The museum has yet to test a GTK-server build or a complete keypad.

1. Start GTK-server using a local pipe. Have the shell request a window, a display and a grid of keys.
2. Associate each returned widget identifier with a digit, operation or command.
3. Ask for the next event with `gtk_server_callback wait`. Dispatch the identifier in the shell.
4. Update the input buffer, angle mode or memory. On equals, evaluate the expression in the shell and send the result back to the display widget.
5. Repeat until the window closes, then stop the helper.

For the first trial, press `2`, `+`, `3`, `=`, then clear and repeat in the same window. Check that closing the window also ends the helper.

**Where the code belongs.** Bash should define the layout, interpret input, maintain state and do the math. Zenity, YAD or GTK-server can supply controls. Keep the character of a shell session in the prompts, history and printed results. A custom Python, C or JavaScript front end or a separate calculator engine would defeat the purpose of a Bash implementation.

## Reproduce the Bash experiment

Save the following block as `factorial.sh` and run `bash factorial.sh` in a graphical Linux session with Zenity installed. This is a one-operation demonstration. The slider limits input to integers from 0 to 20.

```bash
#!/usr/bin/env bash

n=$(zenity --scale \
    --title="Scientific Calculator" \
    --text="Calculate factorial" \
    --min-value=0 \
    --max-value=20 \
    --value=5) || exit "$?"

result=1

for ((i=2; i<=n; i++)); do
    ((result *= i))
done

zenity --info \
    --title="Result" \
    --text="$n! = $result"
```

### Observed results

Tested on 2026-12-24 on Arch Linux x86-64 with Bash 5.3.20 and Zenity 4.2.2. A private Xvfb display ran the dialogs using GTK's X11 backend and Cairo renderer. The test used xdotool to send keystrokes and ImageMagick to capture each window. These tools were part of the test setup. The example itself only needs Bash, Zenity and a display.

| Selection | Keys starting from 5 | Displayed text | Script exit status |
| --- | --- | --- | --- |
| 0 | Home, Enter | `0! = 1` | 0 |
| 1 | Home, Right, Enter | `1! = 1` | 0 |
| 5 | Enter | `5! = 120` | 0 |
| 10 | Right five times, Enter | `10! = 3628800` | 0 |
| 20 | End, Enter | `20! = 2432902008176640000` | 0 |
| Cancel | Escape | No result dialog | 1 |
| No display | Launch without a display | GTK reported `Failed to open display` | 1 |

<details>
<summary>Window captures for 0, 1, 10 and 20</summary>

| Input | Output |
| --- | --- |
| ![Slider at 0](EVIDENCE/zenity/slider-0.png) | ![0! = 1](EVIDENCE/zenity/result-0.png) |
| ![Slider at 1](EVIDENCE/zenity/slider-1.png) | ![1! = 1](EVIDENCE/zenity/result-1.png) |
| ![Slider at 10](EVIDENCE/zenity/slider-10.png) | ![10! = 3628800](EVIDENCE/zenity/result-10.png) |
| ![Slider at 20](EVIDENCE/zenity/slider-20.png) | ![20! = 2432902008176640000](EVIDENCE/zenity/result-20.png) |

</details>

### What changed after testing

The original example used `|| exit 0`. That reported success both on cancellation and when GTK failed to open a display. The example above preserves Zenity's exit status with `|| exit "$?"`. Repeating the tests gave the same five results. Both unsuccessful cases returned 1, so the status alone cannot distinguish them. GTK also wrote a diagnostic to standard error when the display was missing.

To inspect the exchange, run `bash -x factorial.sh`. The relevant trace lines for a selection of 5 were

```text
+ n=5
+ zenity --info --title=Result '--text=5! = 120'
```

To repeat the display failure without changing desktop settings, run

```bash
env -u DISPLAY -u WAYLAND_DISPLAY GDK_BACKEND=x11 bash factorial.sh
printf 'Exit status %s\n' "$?"
```

### Why the slider stops at 20

Bash's built-in arithmetic uses fixed-width integers and does not check for overflow. Running the same loop outside the GUI on this machine gave the following results.

| Input | Exact factorial | Bash result |
| --- | ---: | ---: |
| 20 | 2432902008176640000 | 2432902008176640000 |
| 21 | 51090942171709440000 | -4249290049419214848 |

For a scientific Bash calculator, try fixed-point arithmetic with an explicit scale and range checks before multiplication. Test rounding and error bounds for square roots, trigonometric functions and logarithms. These are proposed experiments. The factorial test verifies only integer multiplication and the dialog exchange.

## Evidence and further reading

**Local checks.** `bash --version`, `zenity --version`, `zenity --help-scale`, `zenity --help-info`, `bash -n factorial.sh`, `bash -x factorial.sh` and Bash's `help let` establish the versions, supported options, control flow and arithmetic limits. The ten original window captures are in `EVIDENCE/zenity/`.

**GTK-server.** The project lists client languages, describes its communication protocol and callback commands, and publishes shell demos and applications.

- https://www.gtk-server.org/intro.html
- https://www.gtk-server.org/gtk-server.1.html
- https://www.gtk-server.org/examples.html
- https://www.gtk-server.org/apps.html

**Dialog tools.** These references describe the graphical and terminal controls in the comparison.

- Zenity — https://man.archlinux.org/man/zenity.1.en
- YAD — https://man.archlinux.org/man/yad.1.en
- KDialog — https://develop.kde.org/docs/administration/kdialog/
- Xdialog — https://fossies.org/linux/Xdialog/doc/intro.html
- dialog — https://invisible-island.net/dialog/manpage/dialog.html
- whiptail — https://man.archlinux.org/man/whiptail.1.en

**Arithmetic and test environment.** See the arithmetic evaluation section of the Bash manual and the X11 tool manuals.

- https://man.archlinux.org/man/bash.1.en
- https://man.archlinux.org/man/Xvfb.1.en
- https://man.archlinux.org/man/xdotool.1.en
