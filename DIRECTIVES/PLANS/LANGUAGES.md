# Scientific calculators for Linux

**Choose for character.** Let the calculator's appearance and behavior express its language's programming culture. Pick its signature framework, library or environment for the chosen era. Plan and implement [one independent calculator at a time](README.md#repository-and-build-plan).

## Language checklist

These 135 candidates include historical dialects and programmable calculator languages. Ticks identify documented implementation options for Linux. They do not certify a working calculator.

**GUI means a Linux desktop interface.** Count applications that present the calculator in their own desktop window, including Electron apps. The window can use desktop widgets, hand-drawn controls or an embedded rendering engine. Exclude interfaces that require the user to open a page in a separate browser, even on localhost. A graphical editor or database viewer alone does not qualify.

- **✓** The language can use its usual runtime, libraries or bindings. A CLI accepts input from the command line or standard input. A text-only terminal form by itself earns neither tick.
- **✓†** The proposed interface uses an additional host or helper, such as the `sqlite3` client, an editor, GTK-server, a compatibility layer or an emulator. The same desktop rule applies to these GUIs.
- **—** No suitable route identified so far.

Keep the calculator logic, input handling and interface behavior in the featured language. An existing toolkit or compiler can be implemented in another language. Avoid a custom front end in a second language or a shared calculator engine.

| Language | CLI | GUI |
| --- | :---: | :---: |
| ActionScript | — | ✓† |
| Ada | ✓ | ✓ |
| ALGOL 60 | ✓ | — |
| ALGOL 68 | ✓ | — |
| APL | ✓ | ✓† |
| Assembly (x86-64) | ✓ | ✓ |
| AWK | ✓ | ✓† |
| B | ✓ | — |
| Bash | ✓ | ✓† |
| BASIC (BBC BASIC) | ✓ | ✓ |
| BASIC (early Dartmouth dialect) | ✓ | — |
| BASIC (FreeBASIC) | ✓ | ✓ |
| BASIC (QBasic dialect) | ✓ | ✓ |
| bc | ✓ | — |
| BCPL | ✓ | ✓ |
| BQN | ✓ | ✓ |
| C | ✓ | ✓ |
| C shell | ✓ | ✓† |
| C++ | ✓ | ✓ |
| C# | ✓ | ✓ |
| Chapel | ✓ | — |
| Clean | ✓ | — |
| CLIPS | ✓ | ✓ |
| Clojure | ✓ | ✓ |
| COBOL | ✓ | ✓† |
| CoffeeScript | ✓ | ✓ |
| Common Lisp | ✓ | ✓ |
| Crystal | ✓ | ✓ |
| D | ✓ | ✓ |
| Dart | ✓ | ✓ |
| dc | ✓ | — |
| Dylan | ✓ | ✓ |
| Eiffel | ✓ | ✓ |
| Elixir | ✓ | ✓ |
| Elm | ✓ | ✓† |
| Emacs Lisp | ✓ | ✓† |
| Erlang | ✓ | ✓ |
| F# | ✓ | ✓ |
| Factor | ✓ | ✓ |
| Forth | ✓ | ✓ |
| Fortran (modern) | ✓ | ✓ |
| FORTRAN 77 | ✓ | ✓ |
| Gambas | ✓ | ✓ |
| GDScript | ✓ | ✓ |
| Gleam | ✓ | ✓† |
| Go | ✓ | ✓ |
| Groovy | ✓ | ✓ |
| Hack | ✓ | — |
| Hare | ✓ | ✓ |
| Haskell | ✓ | ✓ |
| Haxe | ✓ | ✓ |
| HP User RPL | — | ✓† |
| HP-42S keystroke programming | — | ✓† |
| Icon | ✓ | ✓† |
| Idris 2 | ✓ | ✓ |
| J | ✓ | ✓ |
| Java | ✓ | ✓ |
| JavaScript | ✓ | ✓ |
| Julia | ✓ | ✓ |
| K | ✓ | — |
| KornShell | ✓ | ✓† |
| Kotlin | ✓ | ✓ |
| LabVIEW (G) | — | ✓ |
| Lean | ✓ | ✓ |
| LibreOffice Basic | — | ✓† |
| Lisp 1.5 | ✓† | — |
| Logo | ✓ | ✓ |
| Lua | ✓ | ✓ |
| M (MUMPS) | ✓ | — |
| Maple | ✓ | ✓† |
| MATLAB | ✓ | ✓ |
| Maxima | ✓ | — |
| Mercury | ✓ | — |
| Modula-2 | ✓ | ✓ |
| Modula-3 | ✓ | ✓ |
| Mojo | ✓ | ✓ |
| Nim | ✓ | ✓ |
| Oberon-2 | ✓ | ✓ |
| Object Pascal (Delphi dialect) | ✓ | ✓ |
| Objective-C | ✓ | ✓ |
| OCaml | ✓ | ✓ |
| Octave | ✓ | ✓ |
| Odin | ✓ | ✓ |
| Pascal (ISO 7185) | ✓ | — |
| Perl | ✓ | ✓ |
| PHP | ✓ | ✓ |
| PL/I | ✓ | — |
| Pony | ✓ | ✓ |
| PostScript | ✓ | ✓† |
| PowerShell | ✓ | ✓ |
| Processing (Java mode) | — | ✓ |
| Prolog | ✓ | ✓ |
| PureBasic | ✓ | ✓ |
| PureScript | ✓ | ✓ |
| Python | ✓ | ✓ |
| q | ✓ | — |
| R | ✓ | ✓ |
| Racket | ✓ | ✓ |
| Raku | ✓ | ✓ |
| REBOL | ✓ | ✓† |
| REXX | ✓ | ✓† |
| Ruby | ✓ | ✓ |
| Rust | ✓ | ✓ |
| S-Lang | ✓ | ✓† |
| SAS (including SCL) | ✓ | ✓† |
| Scala | ✓ | ✓ |
| Scheme | ✓ | ✓ |
| Scilab | ✓ | ✓ |
| Scratch | — | ✓† |
| Shell (POSIX sh) | ✓ | ✓† |
| Simula 67 | ✓ | — |
| Smalltalk | ✓ | ✓ |
| Snap! | — | ✓† |
| SNOBOL4 | ✓ | — |
| SQL (SQLite dialect) | ✓† | — |
| Standard ML | ✓ | ✓ |
| Stata | ✓ | ✓† |
| Swift | ✓ | ✓ |
| Tcl | ✓ | ✓ |
| TI-BASIC | — | ✓† |
| TypeScript | ✓ | ✓ |
| Uiua | ✓ | ✓ |
| Unicon | ✓ | ✓ |
| V | ✓ | ✓ |
| Vala | ✓ | ✓ |
| Vim script | ✓ | ✓† |
| Visual Basic .NET | ✓ | ✓ |
| Visual Basic 6 | — | ✓† |
| WebAssembly text (WAT) | ✓ | — |
| Wolfram Language | ✓ | ✓† |
| Wren | ✓ | ✓ |
| xBase (Clipper dialect) | ✓ | ✓ |
| Xojo | ✓ | ✓ |
| Zig | ✓ | ✓ |
| Zsh | ✓ | ✓† |

## Linux tools and sources

Each entry gives evidence for a possible implementation. The final design choice depends on the character of the language and its tools. Some options require older libraries, a particular CPU, commercial software or calculator firmware.

<details>
<summary>A–D</summary>

- **ActionScript** — A Flash calculator running in the Ruffle desktop player.
  https://ruffle.rs/downloads
- **Ada** — GNAT and GtkAda.
  https://github.com/AdaCore/gtkada
- **ALGOL 60** — MARST or an ALGOL 60 interpreter.
  https://www.algol60.org/3translators.htm
- **ALGOL 68** — Algol 68 Genie.
  https://algol68genie.nl/en/algol-68-genie/
- **APL** — GNU APL for the terminal. Its `⎕GTK` system function drives GTK 3 widgets through a separate process. Handle events in APL.
  https://packages.debian.org/unstable/main/apl
  https://fossies.org/linux/apl/HOWTOs/Quad-GTK.html
- **Assembly (x86-64)** — NASM with Linux system calls and X11. Draw the keypad and handle X events directly.
  https://github.com/isene/chasm
- **AWK** — GNU awk and GTK-server.
  https://www.gtk-server.org/intro.html
- **B** — The abc compiler for 32-bit x86 Linux. Fixed-point arithmetic would fit the language’s word model.
  https://github.com/nir9/b-compiler
- **Bash** — Bash and GTK-server. Implement fixed-point arithmetic in Bash instead of delegating calculations to bc.
  https://www.gtk-server.org/intro.html
- **BASIC (BBC BASIC)** — BBC BASIC Console Mode and BBC BASIC for SDL 2.0.
  https://bbcbasic.net/aboutus.html
- **BASIC (early Dartmouth dialect)** — RetroBASIC in the style of a time-sharing terminal.
  https://github.com/maurymarkowitz/RetroBASIC
- **BASIC (FreeBASIC)** — FreeBASIC console and its built-in GfxLib.
  https://www.freebasic.net/wiki/GfxLib
- **BASIC (QBasic dialect)** — QB64 Phoenix Edition in console or graphics mode.
  https://github.com/QB64-Phoenix-Edition/QB64pe
- **bc** — GNU bc with the math library. Write the calculator functions in bc itself.
  https://manpages.debian.org/trixie/bc/bc.1.en.html
- **BCPL** — Cintcode BCPL and the SDL graphics library.
  https://www.cl.cam.ac.uk/~mr10/bcplman.pdf
- **BQN** — CBQN with raylib-bqn.
  https://github.com/Brian-ED/raylib-bqn
- **C** — GCC or Clang and GTK.
  https://docs.gtk.org/gtk4/getting_started.html
- **C shell** — C shell and GTK-server. Use fixed-point arithmetic.
  https://www.gtk-server.org/intro.html
- **C++** — GCC or Clang and Qt Widgets.
  https://doc.qt.io/qt-6/qtwidgets-index.html
- **C#** — .NET with Avalonia controls created in code.
  https://docs.avaloniaui.net/docs/fundamentals/coded-ui
- **Chapel** — Chapel compiler and standard I/O.
  https://chapel-lang.org/docs/usingchapel/compiling.html
- **Clean** — Clean command-line tools for Linux.
  https://clean.cs.ru.nl/Clean_System
- **CLIPS** — CLIPS shell and the CLIPSraylib bindings.
  https://clipsrules.net/
  https://github.com/mrryanjohnston/CLIPSraylib
- **Clojure** — Clojure on the JVM with Seesaw.
  https://github.com/clj-commons/seesaw
- **COBOL** — GnuCOBOL with GTK-server. SCREEN SECTION alone is a terminal interface.
  https://gnucobol.sourceforge.io/faq/gcfaq.html
- **CoffeeScript** — Compile CoffeeScript for Node.js. Use NodeGui's Qt widgets and write the event handlers in CoffeeScript.
  https://coffeescript.org/
  https://docs.nodegui.org/docs/guides/tutorial/
- **Common Lisp** — SBCL with McCLIM.
  https://mcclim.common-lisp.dev/main.html
- **Crystal** — Crystal with `gtk4.cr`.
  https://github.com/hugopl/gtk4.cr
- **D** — D compiler and GtkD.
  https://www.gtk.org/docs/language-bindings/
- **Dart** — Dart CLI and Flutter desktop for Linux.
  https://docs.flutter.dev/platform-integration/desktop
- **dc** — GNU dc macros. Show the stack and registers in the terminal. Implement missing scientific functions as macros.
  https://manpages.debian.org/trixie/dc/dc.1.en.html
- **Dylan** — Open Dylan and the GTK backend of DUIM.
  https://package.opendylan.org/opendylan/hacker-guide/duim/index.html

</details>

<details>
<summary>E–J</summary>

- **Eiffel** — EiffelStudio and EiffelVision 2.
  https://www.eiffel.org/resources/libraries/eiffelvision2
- **Elixir** — Elixir and Erlang/OTP’s wx binding.
  https://github.com/ijcd/wx_widgets
- **Elm** — Use elm-pages scripts for the CLI. For a desktop build, package the `index.html` generated by `elm make` with NW.js for Linux. Its manifest can open the file directly, keeping the controls and event handlers in Elm.
  https://elm-pages.com/blog/introducing-v3/
  https://guide.elm-lang.org/interop/
  https://docs.nwjs.io/References/Manifest%20Format/
  https://docs.nwjs.io/For%20Users/Package%20and%20Distribute/
- **Emacs Lisp** — Emacs batch mode and interactive controls in a graphical Emacs frame.
  https://www.gnu.org/software/emacs/manual/html_node/calc/
- **Erlang** — Erlang/OTP with wx.
  https://www.erlang.org/docs/26/apps/wx/chapter.html
- **F#** — .NET with Avalonia.FuncUI.
  https://funcui.avaloniaui.net/
- **Factor** — Factor console and the Factor UI toolkit.
  https://www.factorcode.org/
- **Forth** — Gforth with MINOS2. Keep the stack visible as the user calculates.
  https://gforth.org/
  https://github.com/forthy42/gforth/blob/master/INSTALL.md
- **Fortran (modern)** — GNU Fortran and gtk-fortran.
  https://github.com/vmagnin/gtk-fortran
- **FORTRAN 77** — Fixed-form source with GNU Fortran’s legacy support and DISLIN widget routines.
  https://gcc.gnu.org/fortran/
  https://www.dislin.de/manual/kap15.html
- **Gambas** — Gambas console applications and graphical forms.
  https://gambaswiki.org/wiki
- **GDScript** — Godot in headless script mode and Godot Control nodes.
  https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html
- **Gleam** — Gleam CLI and Plushie. Gleam defines the widgets and handles events. A separate Iced renderer draws the desktop window.
  https://gleam.run/command-line-reference/
  https://plushie-gleam.hexdocs.pm/0.4.0/index.html
- **Go** — Go and Fyne.
  https://docs.fyne.io/
- **Groovy** — Groovy on the JVM with SwingBuilder.
  https://docs.groovy-lang.org/latest/html/gapi/groovy/swing/SwingBuilder.html
- **Hack** — HHVM command-line mode. XHP can generate forms, but the documented approach needs a browser to display them.
  https://docs.hhvm.com/hhvm/basic-usage/command-line/
  https://docs.hhvm.com/hack/XHP/introduction/
- **Hare** — Hare with hare-raylib.
  https://github.com/raysan5/raylib/blob/master/BINDINGS.md
- **Haskell** — GHC with gi-gtk.
  https://github.com/haskell-gi/haskell-gi
- **Haxe** — Haxe command-line target and OpenFL.
  https://www.openfl.org/
- **HP User RPL** — Custom menus and input forms on an emulated HP 48 in x48.
  https://sourceforge.net/projects/x48/
  https://literature.hpcalc.org/community/prog-userrpl.pdf#page=28
- **HP-42S keystroke programming** — Program custom soft keys and the display in the Free42 simulator.
  https://thomasokken.com/free42/
  https://thomasokken.com/free42/history.html
- **Icon** — Icon and GTK-server.
  https://www.gtk-server.org/intro.html
- **Idris 2** — Idris 2 with Idris2GL.
  https://github.com/ECburx/Idris2GL
- **J** — J console and the Qt window driver in Jqt.
  https://github.com/jsoftware/qtide
  https://www.jsoftware.com/docs/help701/user/window_forms.htm
- **Java** — JDK with Swing.
  https://docs.oracle.com/javase/tutorial/uiswing/
- **JavaScript** — Node.js or GJS for the CLI. Use Electron's `BrowserWindow` to open the bundled calculator interface, or GJS with GTK for desktop widgets.
  https://www.electronjs.org/docs/latest/api/browser-window
  https://www.gtk.org/docs/language-bindings/
- **Julia** — Julia with Gtk4.jl.
  https://juliagtk.github.io/Gtk4.jl/stable/

</details>

<details>
<summary>K–O</summary>

- **K** — Use the oK terminal interpreter. The iKe canvas runs in a browser. Older K3 had a built-in GUI, but a usable Linux distribution with that GUI remains unconfirmed.
  https://github.com/johnearnest/ok
  https://beyondloom.com/ok/docs/ikeManual.html
  https://forum.kx.com/t/cant-run-k-code-from-nsl-com-k-n00b-warning/12142
- **KornShell** — ksh93 and GTK-server.
  https://www.gtk-server.org/intro.html
- **Kotlin** — Kotlin/JVM and Compose Multiplatform for desktop.
  https://www.jetbrains.com/compose-multiplatform/
- **LabVIEW (G)** — Graphical front panel in LabVIEW for Linux. NI’s documented headless workaround needs a separate caller.
  https://knowledge.ni.com/KnowledgeArticleDetails?id=kA00Z0000019RYlSAM
- **Lean** — Lean 4 with Raylib.lean.
  https://github.com/KislyjKisel/Raylib.lean
- **LibreOffice Basic** — A form and event macros in LibreOffice.
  https://help.libreoffice.org/latest/en-US/text/sbasic/guide/create_dialog.html
- **Lisp 1.5** — Batch input and output on a simulated IBM 7094.
  https://decuser.github.io/posts/lisp-1.5/
- **Logo** — Berkeley Logo with turtle graphics and mouse input.
  https://people.eecs.berkeley.edu/~bh/downloads/ucblogo.pdf#page=66
- **Lua** — Lua interpreter and LÖVE for a drawn keypad.
  https://love2d.org/
- **M (MUMPS)** — M routines with terminal I/O in YottaDB.
  https://docs.yottadb.com/ProgrammersGuide/langfeat.html
- **Maple** — Command-line Maple and interactive Maplets.
  https://www.maplesoft.com/support/help/maple/view.aspx?path=Maplets%2FElements%2FButton
- **MATLAB** — Use batch mode for the CLI. On a release with Java support, create Swing controls through MATLAB's Java interface and implement callbacks in MATLAB.
  https://www.mathworks.com/help/matlab/ref/matlablinux.html
  https://www.mathworks.com/matlabcentral/answers/93642-how-do-i-create-listeners-for-my-java-gui-in-matlab
- **Maxima** — Maxima batch files. A worksheet displaying output in wxMaxima alone would not qualify as a calculator GUI.
  https://maxima.sourceforge.io/
- **Mercury** — Mercury compiler and the standard I/O module.
  https://www.mercurylang.org/
- **Modula-2** — GNU Modula-2 for the terminal. Explore the older XDS compiler and xds-gtk2 for graphics.
  https://freepages.modula2.org/libsr.html
- **Modula-3** — Critical Mass Modula-3 with Trestle on X11.
  https://www.opencm3.net/doc/tutorial/index.html
- **Mojo** — Mojo and mojo-raylib.
  https://github.com/kivicode/mojo-raylib/blob/main/README.md
- **Nim** — Nim with Owlkettle.
  https://github.com/can-lehmann/owlkettle/blob/main/README.md
- **Oberon-2** — XDS Oberon-2 and xds-gtk2.
  https://freepages.modula2.org/libsr.html
- **Object Pascal (Delphi dialect)** — Free Pascal with the Lazarus Component Library.
  https://www.lazarus-ide.org/
- **Objective-C** — Clang or GCC and GNUstep AppKit.
  https://github.com/gnustep/libs-gui
- **OCaml** — OCaml and Lablgtk3.
  https://opam.ocaml.org/packages/lablgtk3/
- **Octave** — GNU Octave command line and uicontrol with the Qt toolkit.
  https://docs.octave.org/latest/UI-Elements.html
- **Odin** — Odin and its bundled raylib bindings.
  https://pkg.odin-lang.org/vendor/raylib/

</details>

<details>
<summary>P–S</summary>

- **Pascal (ISO 7185)** — Free Pascal in ISO mode. The Object Pascal entry covers a dialect with desktop libraries.
  https://docs.freepascal.org/docs-html/prog/progse78.html
- **Perl** — Perl and Tkx.
  https://tkdocs.com/tutorial/
- **PHP** — PHP CLI and a compatible build of the experimental UI extension.
  https://www.php.net/manual/en/book.ui.php
- **PL/I** — Iron Spring PL/I for Linux.
  https://www.iron-spring.com/download.html
- **Pony** — ponyc and SDL2.
  https://github.com/xyproto/sdl2-examples
- **PostScript** — Ghostscript and GTK-server.
  https://www.gtk-server.org/intro.html
- **PowerShell** — PowerShell on Linux with GliderUI.
  https://github.com/mdgrs-mei/GliderUI
- **Processing (Java mode)** — A Processing sketch with a drawn display and mouse input.
  https://processing.org/reference/mousePressed_
- **Prolog** — SWI-Prolog with XPCE.
  https://www.swi-prolog.org/packages/xpce/index.md
- **PureBasic** — PureBasic console and window libraries.
  https://www.purebasic.com/
- **PureScript** — Node.js for the CLI. Use the PureScript GJS bindings for GTK 4 controls on the GNOME desktop.
  https://github.com/purescript-contrib/purescript-optparse
  https://github.com/purescript-gjs/purescript-gjs
- **Python** — Python 3 with tkinter.
  https://docs.python.org/3/library/tkinter.html
- **q** — Use the q terminal. HTTP callbacks can serve a page but do not create a desktop window.
  https://code.kx.com/kdb-x/how_to/general_guidance/use-the-q-terminal.html
  https://code.kx.com/q/ref/dotz/
- **R** — Rscript and the tcltk package.
  https://stat.ethz.ch/R-manual/R-devel/library/tcltk/html/tcltk-package.html
- **Racket** — Racket with racket/gui.
  https://docs.racket-lang.org/gui/
- **Raku** — Rakudo and GTK::Simple.
  https://raku.land/zef%3Afinanalyst/GTK%3A%3ASimple
- **REBOL** — REBOL and GTK-server.
  https://www.gtk-server.org/intro.html
- **REXX** — Regina REXX and GTK-server.
  https://www.gtk-server.org/intro.html
- **Ruby** — Ruby with Ruby-GNOME.
  https://github.com/ruby-gnome/ruby-gnome
- **Rust** — Cargo with egui and eframe.
  https://www.egui.rs/
- **S-Lang** — S-Lang shell and GTK-server.
  https://www.gtk-server.org/intro.html
- **SAS (including SCL)** — Batch SAS and SAS/AF frames with SAS Component Language event handlers.
  https://support.sas.com/documentation/installcenter/en/ikfdtnlaxsr/66396/PDF/default/sreq.pdf#page=42
  https://support.sas.com/documentation/cdl/en/afframe/65152/HTML/default/n1ezathsef1vv3n1j4fc7za3eoxk.htm
- **Scala** — Scala on the JVM with scala-swing.
  https://github.com/scala/scala-swing
- **Scheme** — Guile with GTK bindings.
  https://www.gtk.org/docs/language-bindings/
- **Scilab** — Scilab CLI and uicontrol.
  https://help.scilab.org/docs/2025.0.0/en_US/uicontrol.html
- **Scratch** — Use the Linux Scratch 1.4 environment running on Squeak. Draw the keys with sprites and use variables for the display.
  https://packages.debian.org/bookworm/scratch
  https://packages.debian.org/bookworm/squeak-vm
- **Shell (POSIX sh)** — An ash implementation and GTK-server. Use fixed-point arithmetic.
  https://www.gtk-server.org/intro.html
- **Simula 67** — A Simula 67 compiler. A graphical IDE does not establish GUI support in the target language.
  https://github.com/rochus-keller/Simula
- **Smalltalk** — Pharo headless scripts and Spec 2 in the Pharo image.
  https://get.pharo.org/
  https://books.pharo.org/BuildingApplicationsWithSpec/book/2024-10-26-Spec2.pdf#page=9
- **Snap!** — Build the calculator in Snap! blocks and run the project in the community Snap!Desktop application. It packages Snap! with Electron and has Linux builds.
  https://forum.snap.berkeley.edu/t/snap-desktop-snap-for-desktop-but-with-titlebar-integration/20820
  https://github.com/ilikecoding-197/snap-desktop/releases
- **SNOBOL4** — CSNOBOL4 for pattern-driven expression parsing.
  https://www.regressive.org/snobol4/csnobol4/
- **SQL (SQLite dialect)** — CLI only. Use the `sqlite3` shell to bind input parameters and run SQL expressions with SQLite's math functions enabled. SQLPage serves web pages. A query editor's own controls do not give SQL a desktop calculator interface.
  https://www.sqlite.org/cli.html
  https://www.sqlite.org/lang_mathfunc.html
  https://github.com/sqlpage/SQLPage
- **Standard ML** — Poly/ML or MLton with the Giraffe GTK library.
  https://giraffelibrary.org/
- **Stata** — Stata batch mode and Stata’s dialog programming facilities.
  https://www.stata.com/support/faqs/programming/db-intro/dialog-programming/
- **Swift** — Swift for Linux and SwiftCrossUI with its GTK backend.
  https://docs.swiftcrossui.dev/documentation/swiftcrossui/gtkbackend/

</details>

<details>
<summary>T–Z</summary>

- **Tcl** — tclsh and Tk through wish.
  https://tkdocs.com/tutorial/
- **TI-BASIC** — A calculator program that draws its own screen and handles keys in TilEm.
  https://packages.debian.org/bookworm/tilem
- **TypeScript** — Node.js for the CLI. Use Electron Forge's TypeScript template or NodeGui's Qt widgets for the desktop. Keep the callbacks in TypeScript.
  https://www.electronforge.io/templates/typescript-%2B-webpack-template
  https://docs.nodegui.org/docs/guides/tutorial/
- **Uiua** — Uiua CLI with the experimental rayua bindings.
  https://github.com/raysan5/raylib/blob/master/BINDINGS.md
- **Unicon** — Unicon with integrated graphics and widgets.
  https://uniconproject.github.io/unicon/
- **V** — V with V UI.
  https://github.com/vlang/ui
- **Vala** — Vala and GTK.
  https://www.gtk.org/docs/language-bindings/
- **Vim script** — Vim in Ex mode and GTK-server for controls.
  https://www.gtk-server.org/intro.html
- **Visual Basic .NET** — .NET console and GTK calls from Visual Basic.
  https://github.com/jamesplotts/simpleide
- **Visual Basic 6** — Classic VB forms in a Windows executable under Wine. Keep the original build environment separate from the Linux runtime.
  https://github.com/yereverluvinunclebert/Panzer-StopWatch-Clock-VB6
- **WebAssembly text (WAT)** — A hand-written module using WASI terminal I/O under Wasmtime.
  https://docs.wasmtime.dev/cli-options.html
- **Wolfram Language** — WolframScript and interactive controls in a notebook front end.
  https://www.wolfram.com/wolframscript/
  https://reference.wolfram.com/language/ref/Manipulate.html
- **Wren** — Wren CLI and raylib-wren.
  https://github.com/raysan5/raylib/blob/master/BINDINGS.md
- **xBase (Clipper dialect)** — Harbour with FiveLinux2 on GTK.
  https://github.com/FiveTechSoft/FiveLinux2
- **Xojo** — Xojo console and desktop targets.
  https://xojo.com/
- **Zig** — Zig with DVUI.
  https://github.com/david-vanderson/dvui
- **Zsh** — Zsh and GTK-server.
  https://www.gtk-server.org/intro.html

</details>
