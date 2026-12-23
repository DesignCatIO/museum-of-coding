# Digital Museum of Code · Scientific calculators

The museum honors programmers by preserving how they wrote useful software. As AI changes how people write and read code, visitors should be able to run a calculator, open its source and see how programmers working in different languages approached the same problem.

**Start with Linux.** Aim for a command-line and a desktop scientific calculator wherever the language supports them. A terminal-only exhibit or a period GUI with rough edges still belongs in the collection. Later targets are macOS, Windows, FreeBSD, OpenBSD, NetBSD and DragonFly BSD. This survey makes no compatibility claims for those ports.

**No browser GUIs.** The calculator must draw its interface with desktop widgets or graphics. This excludes browser tabs, localhost web pages, offline web apps and embedded browsers such as Electron or a WebView. Desktop helpers, emulators and older graphical runtimes still qualify when the calculator uses their own controls or drawing facilities.

## Findings and evidence

| File | Contents |
| --- | --- |
| [LANGUAGES.md](LANGUAGES.md) | The complete language checklist, CLI and GUI ticks, proposed Linux tools and sources for each entry |
| [SHELL-GUI.md](SHELL-GUI.md) | Seven interface tools, a Bash and Zenity experiment, the proposed GTK-server keypad, limitations and reproduction steps |
| [EVIDENCE/zenity](EVIDENCE/zenity/) | Ten original Linux window captures showing five inputs and five factorial results |

### Linux feasibility survey

The 2026-12-24 survey covers **135 candidates**. The count includes historical dialects, visual languages and programmable calculator languages. Separate entries preserve differences such as ISO Pascal versus Object Pascal, and FORTRAN 77 versus modern Fortran.

| Routes identified | No extra host or helper | Uses a host or helper | Total |
| --- | ---: | ---: | ---: |
| CLI and desktop GUI | 83 | 20 | 103 |
| CLI only | 20 | 2 | 22 |
| Desktop GUI only | 2 | 7 | 9 |
| **Candidates with a route** | **105** | **29** | **134** |

That gives **125 CLI candidates** and **112 desktop GUI candidates**. Snap! remains in the checklist with two dashes. Its offline player still requires a browser, and no CLI was identified. Compilers, runtimes and library bindings count as part of the language ecosystem. A dagger marks an additional host or helper.

The checklist contains 157 source references across 138 distinct URLs. Every row has a matching toolchain note and at least one source. Some sources describe an interpreter or a graphical library. A tick records a plausible route to an exhibit. A dash leaves that route open for further research. Neither mark reports a completed calculator build.

### Desktop reassessment

**SQL is CLI-only.** The SQLite shell can bind operands and run a SQL calculator with math functions enabled. SQLPage renders forms in a browser even when the server runs locally. No Linux desktop toolkit was identified that lets SQLite SQL define the keypad and handle its events. A database viewer or a custom GUI written in another language would not meet the museum's criteria.

The review removed six GUI ticks. The language notes in `LANGUAGES.md` give the evidence for each decision.

| Finding | Languages |
| --- | --- |
| Keep only the CLI route | Elm, Hack, K, q and SQL |
| No qualifying interface identified | Snap! |
| Use desktop widgets through GTK or Qt | APL with `⎕GTK`, CoffeeScript and TypeScript with NodeGui, PureScript with GJS |
| Use a dedicated desktop renderer or runtime | Gleam with Plushie, MATLAB with Swing, Scratch 1.4 with Squeak |

Electron uses Chromium to render its windows. NodeGui uses Qt widgets directly. JavaScript and languages that compile to it can therefore qualify when the chosen toolkit draws a desktop interface.

- https://www.electronjs.org/docs/latest/tutorial/process-model
- https://docs.nodegui.org/docs/guides/tutorial/

### What has run

Bash and Zenity displayed the correct results for 0!, 1!, 5!, 10! and 20! on a private Linux X11 display. Tests also covered cancellation, a missing display and integer overflow at 21! on that machine. The shell report shows the correction to the example's exit handling. A persistent keypad and the scientific functions remain untested.

## Preserving each language

- Write the parser, calculator state, math operations and interface behavior in the featured language. Use its normal math libraries, idioms and tools.
- Use existing bindings and GUI toolkits. For example, a Fortran program can create GTK widgets through gtk-fortran. Keep the event handlers in Fortran.
- Share specifications, input examples and expected answers across exhibits. Give each language its own implementation. A shared calculation engine or a hand-written second-language front end would hide much of the work on display.
- Record limitations alongside the source. Include dependencies such as an older toolkit, a particular CPU, commercial software or firmware. Distinguish a graphical keypad from a text interface running inside a terminal window.

One way to make the differences visible is to follow a single calculation through the program. A Forth exhibit could show its operand stack as the visitor enters `3 4 +`. APL could apply the operation to a whole array. In Smalltalk, visitors could inspect a live button and follow its message to the calculator.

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
