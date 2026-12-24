# Digital Museum of Code · Scientific calculators

## Character

This is an art project, a digital museum of software. The calculator is a familiar object that visitors can pick up and use. **The UI expresses the character of the language, its tools and the people who built software with them.** We want the whole range, from elegant to goofy.

As AI changes how people write and read code, we want to preserve the small decisions programmers made by hand. Visitors can run the software, then open its source and find those decisions.

Put two working calculators side by side. On one, a raised Tk key sinks under the pointer and the answer appears in a recessed display. On the other, a Visual Basic 6 form has a tight grid of gray buttons, a little frame around the angle options and a heavy border around the default button. The visitor can feel the difference before reading a line of code.

The calculator still has to work. In degree mode, the sine of 30 degrees is 0.5 in every exhibit that supports it. The pleasure is in how you choose the mode, enter the number, operate the control and see the answer. An incorrect result, a lost keystroke or an unreadable display is a bug.

### Choosing the tools

1. **Choose a language in its time.** Start with the framework, library or programming environment that programmers from that community would recognize. When several traditions fit, pick one and explain the choice. A modern release and a historical dialect can deserve different treatments.
2. **Let the toolkit show.** Keep its controls, layout conventions, typography, keyboard habits and feedback. A clunky Windows 95–era form is welcome. A modern toolkit can look modern. Give each its own face and resist applying a house theme across the collection.
3. **Find character in use.** Look at what happens when a visitor presses a key, corrects a mistake or recalls a result. In a CLI, the prompt, spacing, number formatting and rhythm of the session do this work. A language logo alone tells us very little.
4. **Keep the scope modest.** Make a good, dependable scientific calculator. Spend the extra effort on the details that make this version unmistakable. A feature belongs when it helps someone calculate or reveals something about the software.

When reviewing an exhibit, cover its title. What can a visitor see, hear or do that gives away the toolkit or the era? Open the source afterward to show how the programmer made that happen.

### Platforms

**Start with Linux.** Aim for a command-line and a desktop scientific calculator wherever the language supports them. A terminal-only exhibit or a period GUI with rough edges still belongs in the collection. Later targets are macOS, Windows, FreeBSD, OpenBSD, NetBSD and DragonFly BSD. This survey makes no compatibility claims for those ports.

**Electron counts as a desktop GUI.** The distinction is how the visitor runs the calculator. A desktop application can own its window and render the controls with Chromium, a WebView, a widget toolkit or custom graphics. A page that visitors open in a separate browser falls outside the collection, even if it works offline or runs on localhost.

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

The checklist contains 162 source references across 143 distinct URLs. Every row has a matching toolchain note and at least one source. Some sources describe an interpreter or a graphical library. A tick records a plausible route to an exhibit. A dash leaves that route open for further research. Neither mark reports a completed calculator build.

### Desktop reassessment

**SQL is CLI-only in this survey.** The SQLite shell can bind operands and run a SQL calculator with math functions enabled. SQLPage serves a web page and supplies no desktop window on its own. Writing a custom Electron front end in JavaScript for this exhibit would break the single-language rule.

The language notes in `LANGUAGES.md` give the evidence for each decision.

| Finding | Languages |
| --- | --- |
| Keep only the CLI route | Hack, K, q and SQL |
| Use a desktop application with an embedded renderer | JavaScript and TypeScript with Electron, Snap! with Snap!Desktop, Elm with NW.js |
| Use desktop widgets through GTK or Qt | APL with `⎕GTK`, CoffeeScript and TypeScript with NodeGui, PureScript with GJS |
| Use a dedicated desktop renderer or runtime | Gleam with Plushie, MATLAB with Swing, Scratch 1.4 with Squeak |

Electron creates desktop windows and uses Chromium to render their contents. NodeGui uses Qt widgets directly. Both qualify for the JavaScript and TypeScript exhibits.

- https://www.electronjs.org/docs/latest/tutorial/process-model
- https://docs.nodegui.org/docs/guides/tutorial/

### What has run

Bash and Zenity displayed the correct results for 0!, 1!, 5!, 10! and 20! on a private Linux X11 display. Tests also covered cancellation, a missing display and integer overflow at 21! on that machine. The shell report shows the correction to the example's exit handling. A persistent keypad and the scientific functions remain untested.

## Preserving each language

- Write the parser, calculator state, math operations and interface behavior in the featured language. Use its normal math libraries, idioms and tools.
- Use existing bindings and GUI toolkits. For example, a Fortran program can create GTK widgets through gtk-fortran. Keep the event handlers in Fortran.
- Share mathematical expectations and examples. Give each language its own implementation and interface. A shared calculation engine or a hand-written second-language front end would hide much of the work on display.
- Record limitations alongside the source. Include dependencies such as an older toolkit, a particular CPU, commercial software or firmware. Distinguish a graphical keypad from a text interface running inside a terminal window.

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
