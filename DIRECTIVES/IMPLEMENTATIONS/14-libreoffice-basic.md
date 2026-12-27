# 14 · LibreOffice Basic · Calc workbook instrument

Build and finish one original scientific calculator for the Museum of Coding. Own only `libreoffice-basic/` at the repository root. Target Arch Linux x86-64 with a graphical desktop. Use **LibreOffice Basic** and **LibreOffice dialog and Basic macros**. This is an implementation assignment. Deliver runnable software, tests, documentation and a genuine window capture.

## Design and interaction

Create a modeless calculator dialog if supported or a native modal dialog with a clear reopen control. Use UNO form controls, a large numeric field, grouped functions and a single worksheet as the session's paper tape with named columns.

Give the user a deliberate action to write expression, mode and numeric result to the next free tape row. Never overwrite existing cells or active personal documents. Keep macro security intact and describe the normal trust prompt and launch action.

Let the language and toolkit show even when the title is covered. Make intentional choices about proportions, typography, spacing, key hierarchy and feedback. Keep the display readable at launch and at the minimum supported size. Give every scientific function a discoverable pointer route. Support keyboard digits, operations, Enter, correction and clear with visible focus. Honor the toolkit's editing conventions and avoid duplicate events. Keep the current angle mode visible.

## Implementation

Build a portable macro-enabled ODS with editable Basic module sources, dialog definitions and manifest in this directory. Use a deterministic local packaging script, zip and unzip checks. Implement all arithmetic and events in Basic. Avoid spreadsheet formula evaluation. Use a dedicated private LibreOffice profile for tests.

Start by checking the installed tools and opening a minimal window. Research the relevant programming tradition and verify APIs against the selected versions. A starting reference is https://help.libreoffice.org/latest/en-US/text/sbasic/guide/create_dialog.html

Write the engine, input handling, event callbacks and UI behavior in LibreOffice Basic. Standard runtimes, language bindings, declarative resources and build tooling are fine. Use an owned desktop window or the assigned graphical host. No external browser, remote application, calculator service or second-language application logic. Design independently. Do not copy PyCalc, generate a port, share source, assets, fixtures or build helpers, or read sibling projects at runtime.

## Calculation contract

Use immediate execution like a physical calculator. Support digit entry, decimal point, sign change, backspace, entry clear, all clear, + − × ÷, power and equals. Show a pending operator. Apply unary functions to the current entry. Continue with an operator after equals, and start fresh with a digit. Handle a replacement operator explicitly. Document how repeated equals behaves.

Test the sequence 2 + 3 × 4 = for 20 with left-to-right execution. Check 2 raised to 3 gives 8, a repeated decimal point does not corrupt input, 0.5 changed to negative stays −0.5, and clearing just the right operand preserves the pending operation. Retain the previous usable number on an arithmetic error. Never execute text as code.

Include square, square root, reciprocal, factorial, π, e, natural and base-10 logs, exponential, sine, cosine, tangent and their inverses. Convert both input and inverse output correctly for DEG and RAD. Make shifted functions obvious. Keep the retained value at working precision when rounding the display. Handle long results with scientific notation or scrolling. Avoid spurious negative zero.

Reject division by zero, invalid real domains, negative and fractional factorials, overflow and undefined tangent at odd quarter-turns. Make an error easy to correct. A failed calculation must never become a plausible result or destroy the last successful value. Document numeric limits and rounding. A modest bounded implementation with clear diagnostics is welcome.

## Acceptance checks

1. Write local automated tests in LibreOffice Basic for the actual production calculation code and state transitions. Include the examples above. Use appropriate floating-point tolerances. Check sin(30°) ≈ 0.5, cos(π radians) ≈ −1, inverse sine of 0.5 ≈ 30° in DEG, log10(1000) ≈ 3, ln(e) ≈ 1, 0! = 1 and 5! = 120. Test recovery from bad domains, zero division and overflow.
2. Start a fresh workbook copy. Calculate sin of 30 degrees and append 0.5 as a number. Append a second result and verify the first survives. Verify safe cancellation and reopening. Test the actual macro path where permissions permit.
3. Run the real packaged launcher under a private Xvfb display with a free display number. Use toolkit testing facilities or xdotool to exercise both clicks and keys, change angle mode, correct an error and close. Target your own window ID. Do not use the user's desktop or kill other sessions. If display setup fails in the sandbox, follow the environment's escalation procedure. Inspect the actual window for clipped labels, contrast, layout, focus and feedback. Fix issues and repeat.
4. Capture the finished application window as `preview.png` inside `libreoffice-basic/` with a meaningful nontrivial calculation visible. Use the real running program and an actual screenshot tool such as ImageMagick. Never substitute a mockup. Verify the PNG visually.

## Deliverables in `libreoffice-basic/`

- Keep source, project metadata, reproducible dependency declarations, tests, local ignore rules and all required resources together. Leave build trees, caches, generated binaries, personal settings and downloaded dependencies out of Git.
- Provide an executable `build.sh`. Resolve paths relative to its own directory, fail visibly on missing tools or failed steps, build repeatably, and print the runnable path only on success. Produce executable `bin/calc-gui`. Put runtime files alongside the launcher as needed. Leave the local build usable. No end-user CLI calculator is requested.
- Verify `./libreoffice-basic/build.sh` and `./libreoffice-basic/bin/calc-gui` from the root, then test the isolated project directory without sibling files. Use a private copy or temporary working location for isolation checks. Do not move the original tree.
- Write `README.md` with the preview, design rationale, exact prerequisites, tested versions, dependency downloads, build, launch and test commands, key map, worked example, mode behavior and known limitations. Write URLs as complete bare text.

## Independent execution

The user authorized 52 parallel assignments. This supersedes the earlier sequential scheduling plan. You are responsible for this one directory only. Finish autonomously without spawning helpers or sending progress requests. Respect the user's AGENTS.md instructions. Check the working tree and index before editing and staging. Leave the root, directives, Python and all other projects untouched.

- Use installed tools and project-scoped dependencies. Use the existing nvm, uv with direnv, rustup and Go tools where applicable. Avoid global changes, system package installs, AUR builds and machine configuration changes. Prefer the stated toolkit. If it is genuinely blocked, try another simple local route in LibreOffice Basic that preserves the design and report the reason. Defer complex installations. Never claim a check passed without running it.
- Share resources considerately. Limit expensive builds to one or two jobs, keep scratch paths unique to `libreoffice-basic`, and isolate any mutable application profile. Do not start a shared server. Read `$HOME/.codex/BROWSER_PLAN.md` before any agent-browser or Chrome MCP use or browser configuration change. Read `$HOME/.codex/DATABASE.md` before database work. Neither is required for this assignment.
- This is a shared Git checkout. Review your own diff, run appropriate checks and make small coherent local commits as each change becomes ready. Stage only your files by explicit path. Use `git commit --only -m "..." -- libreoffice-basic/` only when every change in the directory belongs in that commit. Otherwise list the exact owned files. Never commit the whole shared index, stash, reset, change branches, amend, rebase or remove a Git lock. Serialize Git writes with the same advisory lock as your peers, e.g. `flock /tmp/museum-of-coding-git.lock git add -- libreoffice-basic/FILE` and likewise for commit and push. Retry transient contention. Do not hold the lock during development.
- Push the current branch before finishing as authorized. Use a normal fast-forward push and preserve unrelated work. If blocked, preserve the work and name the precise blocker. Your final message should identify the directory, commit IDs, build and test outcomes, screenshot status, any deviations and push result. No progress polling is expected.
