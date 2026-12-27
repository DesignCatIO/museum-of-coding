# 50 · PureScript · Typed GTK keypad

Build and finish one original scientific calculator for the Museum of Coding. Own only `purescript/` at the repository root. Target Arch Linux x86-64 with a graphical desktop. Use **PureScript** and **GJS and GTK 4**. This is an implementation assignment. Deliver runnable software, tests, documentation and a genuine window capture.

## Design and interaction

Design a compact GTK desktop window with a native header, right-aligned expression, status line, grid of symbols and a collapsible list of past answers. Keep the focused control and current angle obvious.

Represent events and errors using algebraic data types. Keep pure state separate from Effect. Connect each GTK signal once, stop GLib work when the window closes and avoid Node-only APIs in the GJS bundle.

Let the language and toolkit show even when the title is covered. Make intentional choices about proportions, typography, spacing, key hierarchy and feedback. Keep the display readable at launch and at the minimum supported size. Give every scientific function a discoverable pointer route. Support keyboard digits, operations, Enter, correction and clear with visible focus. Honor the toolkit's editing conventions and avoid duplicate events. Keep the current angle mode visible.

## Implementation

Use project-local npm packages for purescript and spago, purescript-gjs bindings and the system GJS with GTK 4. Verify entry-module bundling and GLib main loop early. If necessary bundle typed PureScript for an offline desktop runtime with minimal declarative host wiring. Keep hand-authored behavior in PureScript.

Start by checking the installed tools and opening a minimal window. Research the relevant programming tradition and verify APIs against the selected versions. A starting reference is https://github.com/purescript-gjs/purescript-gjs

Write the engine, input handling, event callbacks and UI behavior in PureScript. Standard runtimes, language bindings, declarative resources and build tooling are fine. Use an owned desktop window or the assigned graphical host. No external browser, remote application, calculator service or second-language application logic. Design independently. Do not copy PyCalc, generate a port, share source, assets, fixtures or build helpers, or read sibling projects at runtime.

## Calculation contract

Use editable algebraic expressions. Support signed decimals, scientific notation, parentheses, unary minus, binary + − × ÷, powers and nested function calls. Accept keyboard equivalents * / ^ and ASCII function names. Powers associate to the right and bind tighter than unary minus. Provide Ans. When an operator follows a committed value, continue from that value. A new digit begins a fresh calculation.

Test `2+3*4` → 14, `(2+3)*4` → 20, `2^3^2` → 512, `-2^2` → −4 and `1e-3*1000` → 1. Reject trailing garbage, mismatched parentheses, repeated decimal points and incomplete operands. Limit input length and nesting. Parse only the supported grammar. Never hand expressions to a language evaluator, shell or external calculator.

Include square, square root, reciprocal, factorial, π, e, natural and base-10 logs, exponential, sine, cosine, tangent and their inverses. Convert both input and inverse output correctly for DEG and RAD. Make shifted functions obvious. Keep the retained value at working precision when rounding the display. Handle long results with scientific notation or scrolling. Avoid spurious negative zero.

Reject division by zero, invalid real domains, negative and fractional factorials, overflow and undefined tangent at odd quarter-turns. Make an error easy to correct. A failed calculation must never become a plausible result or destroy the last successful value. Document numeric limits and rounding. A modest bounded implementation with clear diagnostics is welcome.

## Acceptance checks

1. Write local automated tests in PureScript for the actual production calculation code and state transitions. Include the examples above. Use appropriate floating-point tolerances. Check sin(30°) ≈ 0.5, cos(π radians) ≈ −1, inverse sine of 0.5 ≈ 30° in DEG, log10(1000) ≈ 3, ln(e) ≈ 1, 0! = 1 and 5! = 120. Test recovery from bad domains, zero division and overflow.
2. Submit 6/0 and show a typed error, replace the divisor by 2 and obtain 3. Toggle history repeatedly and confirm a single digit produces one transition. Run tests against the pure evaluator.
3. Run the real packaged launcher under a private Xvfb display with a free display number. Use toolkit testing facilities or xdotool to exercise both clicks and keys, change angle mode, correct an error and close. Target your own window ID. Do not use the user's desktop or kill other sessions. If display setup fails in the sandbox, follow the environment's escalation procedure. Inspect the actual window for clipped labels, contrast, layout, focus and feedback. Fix issues and repeat.
4. Capture the finished application window as `preview.png` inside `purescript/` with a meaningful nontrivial calculation visible. Use the real running program and an actual screenshot tool such as ImageMagick. Never substitute a mockup. Verify the PNG visually.

## Deliverables in `purescript/`

- Keep source, project metadata, reproducible dependency declarations, tests, local ignore rules and all required resources together. Leave build trees, caches, generated binaries, personal settings and downloaded dependencies out of Git.
- Provide an executable `build.sh`. Resolve paths relative to its own directory, fail visibly on missing tools or failed steps, build repeatably, and print the runnable path only on success. Produce executable `bin/calc-gui`. Put runtime files alongside the launcher as needed. Leave the local build usable. No end-user CLI calculator is requested.
- Verify `./purescript/build.sh` and `./purescript/bin/calc-gui` from the root, then test the isolated project directory without sibling files. Use a private copy or temporary working location for isolation checks. Do not move the original tree.
- Write `README.md` with the preview, design rationale, exact prerequisites, tested versions, dependency downloads, build, launch and test commands, key map, worked example, mode behavior and known limitations. Write URLs as complete bare text.

## Independent execution

The user authorized 52 parallel assignments. This supersedes the earlier sequential scheduling plan. You are responsible for this one directory only. Finish autonomously without spawning helpers or sending progress requests. Respect the user's AGENTS.md instructions. Check the working tree and index before editing and staging. Leave the root, directives, Python and all other projects untouched.

- Use installed tools and project-scoped dependencies. Use the existing nvm, uv with direnv, rustup and Go tools where applicable. Avoid global changes, system package installs, AUR builds and machine configuration changes. Prefer the stated toolkit. If it is genuinely blocked, try another simple local route in PureScript that preserves the design and report the reason. Defer complex installations. Never claim a check passed without running it.
- Share resources considerately. Limit expensive builds to one or two jobs, keep scratch paths unique to `purescript`, and isolate any mutable application profile. Do not start a shared server. Read `$HOME/.codex/BROWSER_PLAN.md` before any agent-browser or Chrome MCP use or browser configuration change. Read `$HOME/.codex/DATABASE.md` before database work. Neither is required for this assignment.
- This is a shared Git checkout. Review your own diff, run appropriate checks and make small coherent local commits as each change becomes ready. Stage only your files by explicit path. Use `git commit --only -m "..." -- purescript/` only when every change in the directory belongs in that commit. Otherwise list the exact owned files. Never commit the whole shared index, stash, reset, change branches, amend, rebase or remove a Git lock. Serialize Git writes with the same advisory lock as your peers, e.g. `flock /tmp/museum-of-coding-git.lock git add -- purescript/FILE` and likewise for commit and push. Retry transient contention. Do not hold the lock during development.
- Push the current branch before finishing as authorized. Use a normal fast-forward push and preserve unrelated work. If blocked, preserve the work and name the precise blocker. Your final message should identify the directory, commit IDs, build and test outcomes, screenshot status, any deviations and push result. No progress polling is expected.
