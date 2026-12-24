# Digital Museum of Code · Scientific calculators

One directory, one calculator codebase in its own programming language, one local build script. Implement the calculators one at a time. The repository itself is the digital museum of software. There is no gallery planned for this phase.

**First calculator** · [PyCalc](../../python/README.md) is a Linux desktop scientific calculator written in Python with Tkinter. Its directory contains the source, build script, instructions and a screenshot.

## Character

This is an art project. **The UI expresses the character of the language, its tools and its programming culture.** We want the whole range, from elegant to goofy.

As AI changes how people write and read code, we want to preserve the small decisions programmers made by hand. You can run a calculator, then open its directory and find those decisions in the source.

Put two working calculators side by side. On one, a raised Tk key sinks under the pointer and the answer appears in a recessed display. On the other, a Visual Basic 6 form has a tight grid of gray buttons, a little frame around the angle options and a heavy border around the default button. You can feel the difference before reading a line of code.

The calculator still has to work. In degree mode, the sine of 30 degrees is 0.5. The pleasure is in how you choose the mode, enter the number, operate the control and see the answer. An incorrect result, a lost keystroke or an unreadable display is a bug.

### Choosing the tools

1. **Choose a language in its time.** Start with the framework, library or programming environment that programmers from that community would recognize. When several traditions fit, pick one and explain the choice. A modern release and a historical dialect can deserve different treatments.
2. **Let the toolkit show.** Keep its controls, layout conventions, typography, keyboard habits and feedback. A clunky Windows 95–era form is welcome. A modern toolkit can look modern. Give each its own face and resist applying a house theme across the collection.
3. **Find character in use.** Look at what happens when you press a key, correct a mistake or recall a result. In a CLI, the prompt, spacing, number formatting and rhythm of the session do this work. A language logo alone tells us very little.
4. **Keep the scope modest.** Make a good, dependable scientific calculator. Spend the extra effort on the details that make this version unmistakable. A feature belongs when it helps someone calculate or reveals something about the software.

Cover the calculator's title. What about using it gives away the toolkit or the era?

## Repository and build plan

### One calculator at a time

Choose one language or distinct historical dialect. Research its programming culture, choose its signature tools and design its calculator from scratch. Finish that calculator, including its own build script and instructions for trying it, before starting the next. The survey is a list of candidates. Leave the other directories uncreated until their turn.

Give each calculator its own top-level directory. The same codebase can offer both CLI and desktop entry points where appropriate. Let the language's conventions determine the internal layout.

- Keep the calculator's source, assets, dependency declarations, build logic, documentation and any checks inside that directory.
- Write the calculator logic, input handling and UI behavior in the featured language. Use libraries and bindings from its ecosystem. For example, Fortran can call gtk-fortran while the event handlers stay in Fortran.
- Share nothing between calculator projects. No common engine, parser, UI, theme, assets, templates, generated ports, specification files, test fixtures or build helpers. Each project chooses its dependencies independently.
- A copy of one directory should be enough to build and run that calculator with its documented tools installed. It should work without the repository root or any sibling directory.

### Build one or build all

The Python GUI builds locally with `./python/build.sh` and runs with `./python/bin/calc-gui` from the repository root. The root build command remains planned.

| Action | Behavior |
| --- | --- |
| Run `./build.sh` inside one calculator directory | Its own script builds just that calculator, puts its runnable outputs in its local `bin/` and prints the paths. |
| Run `./build all` at the repository root (planned) | Visit each implemented calculator directory in turn, run its local script there and collect the results in a terminal summary. |
| Try a calculator | Run a reported path directly. For example, a future `tcl/` project could produce `tcl/bin/calc-cli` and `tcl/bin/calc-gui`. |

The root command only coordinates builds. It has no language-specific build logic and generates no code. If a toolchain is missing or a build fails, identify the affected directory, continue with the others and report the incomplete build at the end. Only list outputs produced or confirmed by successful builds.

Where a language produces a native binary, keep that binary ready to run. Where it needs an interpreter, VM, image or emulator, keep the runnable package and its launcher together and name the required runtime. Each calculator documents its own prerequisites and limitations.

### Platforms

**Start with Linux.** Aim for CLI and desktop interfaces wherever the language supports them. A terminal-only calculator or a period GUI with rough edges is welcome. Later targets are macOS, Windows, FreeBSD, OpenBSD, NetBSD and DragonFly BSD. This survey makes no compatibility claims for those ports.

**Electron counts as a desktop GUI.** A desktop application can own its window and render the controls with Chromium, a WebView, a widget toolkit or custom graphics. A page requiring a separate browser falls outside the project, even if it works offline or runs on localhost.

## Findings and evidence

| File | Contents |
| --- | --- |
| [LANGUAGES.md](LANGUAGES.md) | The complete language checklist, CLI and GUI ticks, proposed Linux tools and sources for each entry |
| [SHELL-GUI.md](SHELL-GUI.md) | Seven interface tools, a Bash and Zenity experiment, the proposed GTK-server keypad, limitations and reproduction steps |
| [EVIDENCE/zenity](EVIDENCE/zenity/) | Ten original Linux window captures showing five inputs and five factorial results |

### Linux feasibility survey

The 2026-12-24 survey covers **135 candidates**. The count includes historical dialects, visual languages and programmable calculator languages. Separate entries preserve differences such as ISO Pascal versus Object Pascal, and FORTRAN 77 versus modern Fortran.

The survey answers what can run on Linux. A tick leaves the artistic choice open. If a historical toolkit needs a compatible runtime, identify both. A convenient binding can establish feasibility without being the best way to represent a language.

| Routes identified | No extra host or helper | Uses a host or helper | Total |
| --- | ---: | ---: | ---: |
| CLI and desktop GUI | 83 | 21 | 104 |
| CLI only | 19 | 2 | 21 |
| Desktop GUI only | 2 | 8 | 10 |
| **Candidates with a route** | **104** | **31** | **135** |

That gives **125 CLI candidates** and **114 desktop GUI candidates**. Compilers, runtimes and library bindings count as part of the language ecosystem. A dagger marks an additional host or helper.

The checklist contains 162 source references across 143 distinct URLs. Every row has a matching toolchain note and at least one source. Some sources describe an interpreter or a graphical library. A tick records a plausible implementation. A dash leaves that route open for further research. Neither mark reports a completed calculator build.

### Desktop reassessment

**SQL is CLI-only in this survey.** The SQLite shell can bind operands and run a SQL calculator with math functions enabled. SQLPage serves a web page and supplies no desktop window on its own. Writing a custom Electron front end in JavaScript for the SQL calculator would break the single-language rule.

The language notes in `LANGUAGES.md` give the evidence for each decision.

| Finding | Languages |
| --- | --- |
| Keep only the CLI route | Hack, K, q and SQL |
| Use a desktop application with an embedded renderer | JavaScript and TypeScript with Electron, Snap! with Snap!Desktop, Elm with NW.js |
| Use desktop widgets through GTK or Qt | APL with `⎕GTK`, CoffeeScript and TypeScript with NodeGui, PureScript with GJS |
| Use a dedicated desktop renderer or runtime | Gleam with Plushie, MATLAB with Swing, Scratch 1.4 with Squeak |

Electron creates desktop windows and uses Chromium to render their contents. NodeGui uses Qt widgets directly. Both qualify for the JavaScript and TypeScript calculators.

- https://www.electronjs.org/docs/latest/tutorial/process-model
- https://docs.nodegui.org/docs/guides/tutorial/

### What has run

Bash and Zenity displayed the correct results for 0!, 1!, 5!, 10! and 20! on a private Linux X11 display. Tests also covered cancellation, a missing display and integer overflow at 21! on that machine. The shell report shows the correction to the example's exit handling. A persistent keypad and the scientific functions remain untested.

## How the candidate list was assembled

The selection spans scientific and business computing, early terminals and home computers, desktop software, systems programming, scripting, functional and logic programming, visual environments and programmable calculators. It is a starting collection. The history and usage sources below informed the selection. The evidence for individual interface choices appears next to the language notes in `LANGUAGES.md`.

- Computer History Museum, software and languages timeline — https://www.computerhistory.org/timeline/software-languages/
- Stack Overflow Developer Survey, language usage over time — https://survey.stackoverflow.co/2026/technology/data/languages-timeseries
- GitHub, language trends in Octoverse 2025 — https://github.blog/ai-and-ml/llms/why-ai-is-pushing-developers-toward-typed-languages

### Recheck the counts

Run these commands from the repository root. The first groups rows by the exact pair of marks. The other two count references and distinct URLs in the language notes.

```sh
catalog=DIRECTIVES/PLANS/LANGUAGES.md
awk -F ' *[|] *' '
    /^\| / && $3 ~ /^(✓†?|—)$/ && $4 ~ /^(✓†?|—)$/ {
        count[$3 " " $4]++
        total++
    }
    END {
        for (pair in count) print pair, count[pair]
        print "Total", total
    }
' "$catalog" | sort
grep -c '^  https://' "$catalog"
grep '^  https://' "$catalog" | sort -u | wc -l
```
