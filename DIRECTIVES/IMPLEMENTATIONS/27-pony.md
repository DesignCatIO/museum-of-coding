# 27 · Pony · Message-driven keypad

Build and finish one original scientific calculator for the Museum of Coding. Own only `pony/` at the repository root. Target Arch Linux x86-64 with a graphical desktop. Use **Pony** and **SDL2 via Pony FFI**. This is an implementation assignment. Deliver runnable software, tests, documentation and a genuine window capture.

## Design and interaction

Compose an ordered receipt of commands beside a bright, compact display and deliberate rectangular keys. Use a legible local glyph solution with SDL2_ttf if available. A short key highlight should acknowledge accepted input immediately.

Process messages in order. Guard against stale display updates. Closing the last window must cancel any timers and release the renderer, textures and window. Keep SDL event polling cooperative.

Let the language and toolkit show even when the title is covered. Make intentional choices about proportions, typography, spacing, key hierarchy and feedback. Keep the display readable at launch and at the minimum supported size. Give every scientific function a discoverable pointer route. Support keyboard digits, operations, Enter, correction and clear with visible focus. Honor the toolkit's editing conventions and avoid duplicate events. Keep the current angle mode visible.

## Implementation

Use ponyc with the installed SDL2 compatibility layer. Declare precise ABI calls in Pony. Keep SDL work on an appropriate pinned event thread and verify it with this runtime. Pass typed commands to the calculator actor or an isolated value model. Use PonyTest or a focused native test harness.

Start by checking the installed tools and opening a minimal window. Research the relevant programming tradition and verify APIs against the selected versions. A starting reference is https://github.com/xyproto/sdl2-examples

Write the engine, input handling, event callbacks and UI behavior in Pony. Standard runtimes, language bindings, declarative resources and build tooling are fine. Use an owned desktop window or the assigned graphical host. No external browser, remote application, calculator service or second-language application logic. Design independently. Do not copy PyCalc, generate a port, share source, assets, fixtures or build helpers, or read sibling projects at runtime.

## Calculation contract

Use immediate execution like a physical calculator. Support digit entry, decimal point, sign change, backspace, entry clear, all clear, + − × ÷, power and equals. Show a pending operator. Apply unary functions to the current entry. Continue with an operator after equals, and start fresh with a digit. Handle a replacement operator explicitly. Document how repeated equals behaves.

Test the sequence 2 + 3 × 4 = for 20 with left-to-right execution. Check 2 raised to 3 gives 8, a repeated decimal point does not corrupt input, 0.5 changed to negative stays −0.5, and clearing just the right operand preserves the pending operation. Retain the previous usable number on an arithmetic error. Never execute text as code.

Include square, square root, reciprocal, factorial, π, e, natural and base-10 logs, exponential, sine, cosine, tangent and their inverses. Convert both input and inverse output correctly for DEG and RAD. Make shifted functions obvious. Keep the retained value at working precision when rounding the display. Handle long results with scientific notation or scrolling. Avoid spurious negative zero.

Reject division by zero, invalid real domains, negative and fractional factorials, overflow and undefined tangent at odd quarter-turns. Make an error easy to correct. A failed calculation must never become a plausible result or destroy the last successful value. Document numeric limits and rounding. A modest bounded implementation with clear diagnostics is welcome.

## Acceptance checks

1. Write local automated tests in Pony for the actual production calculation code and state transitions. Include the examples above. Use appropriate floating-point tolerances. Check sin(30°) ≈ 0.5, cos(π radians) ≈ −1, inverse sine of 0.5 ≈ 30° in DEG, log10(1000) ≈ 3, ln(e) ≈ 1, 0! = 1 and 5! = 120. Test recovery from bad domains, zero division and overflow.
2. Send 1, 2, +, 3, = rapidly and require 15, then clear immediately after another queued operation. Confirm a late reply cannot overwrite the cleared display. Verify the executable terminates.
3. Run the real packaged launcher under a private Xvfb display with a free display number. Use toolkit testing facilities or xdotool to exercise both clicks and keys, change angle mode, correct an error and close. Target your own window ID. Do not use the user's desktop or kill other sessions. If display setup fails in the sandbox, follow the environment's escalation procedure. Inspect the actual window for clipped labels, contrast, layout, focus and feedback. Fix issues and repeat.
4. Capture the finished application window as `preview.png` inside `pony/` with a meaningful nontrivial calculation visible. Use the real running program and an actual screenshot tool such as ImageMagick. Never substitute a mockup. Verify the PNG visually.

## Deliverables in `pony/`

- Keep source, project metadata, reproducible dependency declarations, tests, local ignore rules and all required resources together. Leave build trees, caches, generated binaries, personal settings and downloaded dependencies out of Git.
- Provide an executable `build.sh`. Resolve paths relative to its own directory, fail visibly on missing tools or failed steps, build repeatably, and print the runnable path only on success. Produce executable `bin/calc-gui`. Put runtime files alongside the launcher as needed. Leave the local build usable. No end-user CLI calculator is requested.
- Verify `./pony/build.sh` and `./pony/bin/calc-gui` from the root, then test the isolated project directory without sibling files. Use a private copy or temporary working location for isolation checks. Do not move the original tree.
- Write `README.md` with the preview, design rationale, exact prerequisites, tested versions, dependency downloads, build, launch and test commands, key map, worked example, mode behavior and known limitations. Write URLs as complete bare text.

## Independent execution

The user authorized 52 parallel assignments. This supersedes the earlier sequential scheduling plan. You are responsible for this one directory only. Finish autonomously without spawning helpers or sending progress requests. Respect the user's AGENTS.md instructions. Check the working tree and index before editing and staging. Leave the root, directives, Python and all other projects untouched.

- Use installed tools and project-scoped dependencies. Use the existing nvm, uv with direnv, rustup and Go tools where applicable. Avoid global changes, system package installs, AUR builds and machine configuration changes. Prefer the stated toolkit. If it is genuinely blocked, try another simple local route in Pony that preserves the design and report the reason. Defer complex installations. Never claim a check passed without running it.
- Share resources considerately. Limit expensive builds to one or two jobs, keep scratch paths unique to `pony`, and isolate any mutable application profile. Do not start a shared server. Read `$HOME/.codex/BROWSER_PLAN.md` before any agent-browser or Chrome MCP use or browser configuration change. Read `$HOME/.codex/DATABASE.md` before database work. Neither is required for this assignment.
- This is a shared Git checkout. Review your own diff, run appropriate checks and make small coherent local commits as each change becomes ready. Stage only your files by explicit path. Use `git commit --only -m "..." -- pony/` only when every change in the directory belongs in that commit. Otherwise list the exact owned files. Never commit the whole shared index, stash, reset, change branches, amend, rebase or remove a Git lock. Serialize Git writes with the same advisory lock as your peers, e.g. `flock /tmp/museum-of-coding-git.lock git add -- pony/FILE` and likewise for commit and push. Retry transient contention. Do not hold the lock during development.
- Push the current branch before finishing as authorized. Use a normal fast-forward push and preserve unrelated work. If blocked, preserve the work and name the precise blocker. Your final message should identify the directory, commit IDs, build and test outcomes, screenshot status, any deviations and push result. No progress polling is expected.
