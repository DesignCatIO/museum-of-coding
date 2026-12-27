# 32 · Erlang · Register operator station

Build and finish one original scientific calculator for the Museum of Coding. Own only `erlang/` at the repository root. Target Arch Linux x86-64 with a graphical desktop. Use **Erlang** and **OTP wx**. This is an implementation assignment. Deliver runnable software, tests, documentation and a genuine window capture.

## Design and interaction

Compose an old-school wx control station with a framed accumulator, a labeled waiting operand and a line showing the last accepted operation. Place function keys in horizontal groups and memory lamps near the number.

Route both character hooks and button IDs through one command mapping. Suppress duplicate Return events. Use separate state transitions for clearing entry, clearing pending operation and clearing memory.

Let the language and toolkit show even when the title is covered. Make intentional choices about proportions, typography, spacing, key hierarchy and feedback. Keep the display readable at launch and at the minimum supported size. Give every scientific function a discoverable pointer route. Support keyboard digits, operations, Enter, correction and clear with visible focus. Honor the toolkit's editing conventions and avoid duplicate events. Keep the current angle mode visible.

## Implementation

Use erlc and erl with wx_object or an explicit wx owner. Pattern-match tagged events and state records. Keep pure transition functions testable with EUnit or an Erlang assertion runner. Start with a local beam path and exit the VM when the frame closes.

Start by checking the installed tools and opening a minimal window. Research the relevant programming tradition and verify APIs against the selected versions. A starting reference is https://www.erlang.org/docs/26/apps/wx/chapter.html

Write the engine, input handling, event callbacks and UI behavior in Erlang. Standard runtimes, language bindings, declarative resources and build tooling are fine. Use an owned desktop window or the assigned graphical host. No external browser, remote application, calculator service or second-language application logic. Design independently. Do not copy PyCalc, generate a port, share source, assets, fixtures or build helpers, or read sibling projects at runtime.

## Calculation contract

Use immediate execution like a physical calculator. Support digit entry, decimal point, sign change, backspace, entry clear, all clear, + − × ÷, power and equals. Show a pending operator. Apply unary functions to the current entry. Continue with an operator after equals, and start fresh with a digit. Handle a replacement operator explicitly. Document how repeated equals behaves.

Test the sequence 2 + 3 × 4 = for 20 with left-to-right execution. Check 2 raised to 3 gives 8, a repeated decimal point does not corrupt input, 0.5 changed to negative stays −0.5, and clearing just the right operand preserves the pending operation. Retain the previous usable number on an arithmetic error. Never execute text as code.

Include square, square root, reciprocal, factorial, π, e, natural and base-10 logs, exponential, sine, cosine, tangent and their inverses. Convert both input and inverse output correctly for DEG and RAD. Make shifted functions obvious. Keep the retained value at working precision when rounding the display. Handle long results with scientific notation or scrolling. Avoid spurious negative zero.

Reject division by zero, invalid real domains, negative and fractional factorials, overflow and undefined tangent at odd quarter-turns. Make an error easy to correct. A failed calculation must never become a plausible result or destroy the last successful value. Document numeric limits and rounding. A modest bounded implementation with clear diagnostics is welcome.

## Acceptance checks

1. Write local automated tests in Erlang for the actual production calculation code and state transitions. Include the examples above. Use appropriate floating-point tolerances. Check sin(30°) ≈ 0.5, cos(π radians) ≈ −1, inverse sine of 0.5 ≈ 30° in DEG, log10(1000) ≈ 3, ln(e) ≈ 1, 0! = 1 and 5! = 120. Test recovery from bad domains, zero division and overflow.
2. Calculate 7*8, store 56, then try division by zero. Clear entry and recall 56. Send the same series as messages in tests and verify that the owner handles close in the middle of a pending operation.
3. Run the real packaged launcher under a private Xvfb display with a free display number. Use toolkit testing facilities or xdotool to exercise both clicks and keys, change angle mode, correct an error and close. Target your own window ID. Do not use the user's desktop or kill other sessions. If display setup fails in the sandbox, follow the environment's escalation procedure. Inspect the actual window for clipped labels, contrast, layout, focus and feedback. Fix issues and repeat.
4. Capture the finished application window as `preview.png` inside `erlang/` with a meaningful nontrivial calculation visible. Use the real running program and an actual screenshot tool such as ImageMagick. Never substitute a mockup. Verify the PNG visually.

## Deliverables in `erlang/`

- Keep source, project metadata, reproducible dependency declarations, tests, local ignore rules and all required resources together. Leave build trees, caches, generated binaries, personal settings and downloaded dependencies out of Git.
- Provide an executable `build.sh`. Resolve paths relative to its own directory, fail visibly on missing tools or failed steps, build repeatably, and print the runnable path only on success. Produce executable `bin/calc-gui`. Put runtime files alongside the launcher as needed. Leave the local build usable. No end-user CLI calculator is requested.
- Verify `./erlang/build.sh` and `./erlang/bin/calc-gui` from the root, then test the isolated project directory without sibling files. Use a private copy or temporary working location for isolation checks. Do not move the original tree.
- Write `README.md` with the preview, design rationale, exact prerequisites, tested versions, dependency downloads, build, launch and test commands, key map, worked example, mode behavior and known limitations. Write URLs as complete bare text.

## Independent execution

The user authorized 52 parallel assignments. This supersedes the earlier sequential scheduling plan. You are responsible for this one directory only. Finish autonomously without spawning helpers or sending progress requests. Respect the user's AGENTS.md instructions. Check the working tree and index before editing and staging. Leave the root, directives, Python and all other projects untouched.

- Use installed tools and project-scoped dependencies. Use the existing nvm, uv with direnv, rustup and Go tools where applicable. Avoid global changes, system package installs, AUR builds and machine configuration changes. Prefer the stated toolkit. If it is genuinely blocked, try another simple local route in Erlang that preserves the design and report the reason. Defer complex installations. Never claim a check passed without running it.
- Share resources considerately. Limit expensive builds to one or two jobs, keep scratch paths unique to `erlang`, and isolate any mutable application profile. Do not start a shared server. Read `$HOME/.codex/BROWSER_PLAN.md` before any agent-browser or Chrome MCP use or browser configuration change. Read `$HOME/.codex/DATABASE.md` before database work. Neither is required for this assignment.
- This is a shared Git checkout. Review your own diff, run appropriate checks and make small coherent local commits as each change becomes ready. Stage only your files by explicit path. Use `git commit --only -m "..." -- erlang/` only when every change in the directory belongs in that commit. Otherwise list the exact owned files. Never commit the whole shared index, stash, reset, change branches, amend, rebase or remove a Git lock. Serialize Git writes with the same advisory lock as your peers, e.g. `flock /tmp/museum-of-coding-git.lock git add -- erlang/FILE` and likewise for commit and push. Retry transient contention. Do not hold the lock during development.
- Push the current branch before finishing as authorized. Use a normal fast-forward push and preserve unrelated work. If blocked, preserve the work and name the precise blocker. Your final message should identify the directory, commit IDs, build and test outcomes, screenshot status, any deviations and push result. No progress polling is expected.
