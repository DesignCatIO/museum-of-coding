# Fieldbook · LibreOffice Basic

Fieldbook opens a fresh Calc workbook with a scientific calculator and a single **Paper Tape** sheet. In DEG mode, type `30`, click **sin**, then **Append to tape**. The first row records `sin(30°)`, `DEG` and the number 0.5. Type `2 + 3 * 4` and press Enter. The calculator multiplies the running total 5 by 4. Append again, then close the dialog to see both rows.

## Build and open

From the repository root on Arch Linux x86-64 with a graphical desktop, run

```sh
./libreoffice-basic/build.sh
./libreoffice-basic/bin/calc-gui
```

The build uses local tools and downloads nothing. It places a portable, unsigned `Fieldbook.ods` beside the launcher. The launcher uses LibreOffice's `-n` option to open an untitled copy. **Close** or Escape dismisses the dialog without appending. **Open calculator** on the sheet starts a fresh calculation on the same tape. Save the workbook under your own name in ODS format to keep the tape and macros.

### Macro trust

Review `src/*.bas` and `package/` before enabling macros. If prompted, select **Enable Macros** only for a workbook you trust. Declining leaves the sheet available and disables the instrument. At high security levels, LibreOffice may block unsigned macros without offering this choice.

For a trusted build, place the workbook alone in a dedicated directory you control. In LibreOffice, open **Tools → Options → LibreOffice → Security → Macro Security → Trusted Sources** and add that directory to the trusted file locations. Close and reopen the document. If using the launcher, the dedicated directory is this project's generated `bin/`. Every document there is trusted, so keep other files out. Leave the security level intact. The launcher changes no profile settings.

The new-document and load events both point to `Standard.Instrument.OpenPanel`. The same macro is available through **Tools → Macros → Organize Macros → Basic** under the workbook. The instrument uses the document that opened it and checks the tape headings before writing. Each explicit append puts plain text and a Double below the last occupied row. A changed sheet name or changed headers can prevent logging. No spreadsheet formulas are evaluated.

## Controls

The native Basic dialog places scientific keys on the left, number entry and arithmetic on the right, and the tape action along the bottom. Inverses have their own keys. The read-only numeric field takes keyboard input and regains focus after pointer actions. Its expression line shows the recent operation. Pending operations and the angle mode have separate indicators. The modal dialog keeps the originating sheet fixed during entry. A modeless trial lost its controls when the Basic macro returned on the tested release.

| Key or button | Effect |
| --- | --- |
| 0–9, period or comma | Enter a decimal number. A second decimal point is ignored. |
| +, −, *, /, ^ | Add, subtract, multiply, divide or raise to a power. Type the ordinary minus key for subtraction. |
| Enter or = | Finish. Another equals leaves the answer unchanged. |
| S or ± | Reverse the current sign. |
| Backspace or ⌫ | Remove the last typed character. |
| Delete or CE | Clear this operand and keep the pending operation. |
| C or AC | Clear both operands and the operation. Keep the angle mode. |
| Tab, Shift+Tab, Space | Move between native controls and activate a focused button. |
| Escape or Close | Return to the worksheet. Unwritten entries are discarded. |

A second operator before a right operand replaces the first. A digit after equals starts a new calculation. An operator continues from the answer. Unary keys act immediately on the current entry. Click **DEG** or **RAD** to choose the units used by sin, cos and tan and the output units for asin, acos and atan. Switching units leaves the displayed number unchanged. Each reopened dialog starts in DEG.

An error leaves the previous operand available for correction. For example, after `8 / 0 Enter`, press Delete, 2, Enter to obtain 4. Append is unavailable during an error or unfinished operation.

## Precision and limits

- Entry accepts 15 digits. Calculations and tape values use Basic Double precision. The readout normally rounds to about 12 significant digits and uses scientific notation below 10⁻⁶ or at 10¹² and above. Formatted text never feeds back into arithmetic.
- Results may be zero or have magnitude from 10⁻¹⁰⁰ through 10¹⁰⁰. Factorials accept integers from 0 to 69. Powers require an integer exponent on a negative base and a positive exponent on zero.
- Trigonometric input is limited to 10⁶ radians after conversion. Tangent is rejected at odd quarter turns and when the cosine magnitude is below `1e-12 + 2e-16 × abs(radians)`. Roundoff still affects general calculations.
- Long expressions are shortened on screen. Chains with subexpressions over 36 characters can use their displayed subtotal in the tape text. The numeric result retains working precision.
- Button colors and focus cues depend on the LibreOffice desktop backend. The fixed-size dialog measured 614 × 408 pixels with the generic X11 backend in the test environment.

## Tests and dependencies

The tested system had LibreOffice 26.8.3.1, Arch package `libreoffice-fresh 26.8.3-2`. Build tools were Bash 5.3.20, coreutils 9.12, findutils 4.11, sed 4.10, zip 3.0 and unzip 6.0. The display requests Liberation Mono from `ttf-liberation 2.1.5`. LibreOffice can substitute a font.

The GUI test also used `xorg-server-xvfb 26.1.0`, `xorg-xauth 1.1.5`, `xdotool 4.20260303.1` and `util-linux 2.42.4` for mcookie. All dependencies are standard Arch packages. After building, run

```sh
./libreoffice-basic/tests/engine.sh
./libreoffice-basic/tests/gui.sh
```

The engine test loads the production module into an empty, headless LibreOffice profile. The GUI test uses an authenticated private Xvfb display and a temporary home. Only this temporary profile trusts the build directory. It launches the actual workbook, drives clicks and keys, checks the Calc cell types and values, inserts a partially occupied row, reopens the dialog and verifies the original rows survive. The GUI script expects English LibreOffice window names.

`package/Dialogs/Standard/Panel.xml` holds the editable Basic dialog. `src/Instrument.bas` binds UNO listeners and writes the tape. `src/Engine.bas` owns calculation state. The build wraps the modules as XML, fixes ZIP entry timestamps and order, stores the ODS mimetype first and checks the archive with both zip and unzip.

## LibreOffice references

- https://help.libreoffice.org/latest/en-US/text/sbasic/guide/create_dialog.html
- https://help.libreoffice.org/latest/en-US/text/shared/optionen/macrosecurity_sl.html
- https://api.libreoffice.org/docs/idl/ref/interfacecom_1_1sun_1_1star_1_1awt_1_1XKeyListener.html
- https://api.libreoffice.org/docs/idl/ref/interfacecom_1_1sun_1_1star_1_1table_1_1XCell.html
