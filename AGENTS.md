# Workspace Rules

## Git workflow

When the owner requests a commit and push, check the branch, remote and changed files once. Run each Git command separately so existing command approvals can apply.

1. Stage the requested files with `git add -- <paths>`. Include new files when the owner requests all changes.
2. Run `git commit -m "<message>"`.
3. On `main` with the expected origin, run `git push origin main`. Follow any explicit branch or remote instructions instead.
4. Check `git status --short --branch` and report the commit and push result promptly.

If a command fails or approval is denied, tell the owner immediately which step failed and what remains. Respect the review decision.

## Godot CLI & Background Task Hygiene

1. **Always guard headless Godot runs against hanging on parse errors:**
   - Godot `--headless -s <script>` does not exit on `SCRIPT ERROR` / `Parse Error` / `Compile Error`; it stays open indefinitely.
   - Always pass `--quit-after <frames>` (e.g., `--quit-after 300` for terrain/build tests, or an appropriate upper bound for longer simulations) so any failed script auto-exits instead of hanging.
2. **Kill failed background tasks immediately:**
   - If a backgrounded command logs a parse/compile/runtime error, immediately cancel it with `manage_task(Action="kill")` before fixing and re-running.
3. **Verify zero stray background tasks before replying:**
   - Whenever any command was backgrounded during a turn, call `manage_task(Action="list")` before sending the final response and cancel any stuck or unneeded tasks. Never leave non-daemon background tasks running when telling the user work is complete.

## Owner Hardware Profile

- **Primary test machine:** Acer Swift 3 SF314 — 8th-gen Intel Core i5 hard-capped at **1.6 GHz**, **20 GB RAM**, dedicated **NVIDIA GeForce MX150**.
- **Performance priority:** Keep 22-car racing at 60 FPS at 720p. Single-thread CPU overhead from draw calls, scene nodes and per-frame physics and collision detection is the primary bottleneck.
- **Validation:** Use the full 22-car grid for race simulations, AI, track evolution and performance tests. Verify the actual car count and report any checks that require a smaller or isolated setup.
