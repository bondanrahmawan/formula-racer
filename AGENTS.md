# Workspace Rules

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
- **Performance priority:** Single-thread CPU overhead (draw calls, scene nodes, per-frame physics/collision broadphase) is the primary bottleneck; keep 720p 6-car racing at 60 fps.
