# Formula Racer

An offline Windows open-wheel racing game set at Cima Circuit. Double-click [Play.cmd](Play.cmd) to open the game using the portable Godot engine included in this checkout. Developers can open [project.godot](project.godot) in Godot 4.7.2 and use the project's main scene.

## Drive

| Mode | Objective |
|---|---|
| Quick Race | Start sixth and race five rivals for three full laps. The gantry marks the start and finish. The results screen updates as the other cars finish. |
| Time Trial | Drive solo. Timing begins when you first cross the line. Complete a clean lap to set a local personal best. Choose **Finish Time Trial** in the pause menu for the session result. |
| Opening-sector sprint | Race the same grid from the start to the gold stripe by the S1 board. |

The bronze dot on the circuit map marks your car. Distance boards count down to the opening right-hander. Cross checkpoints in order around the circuit. Leaving the road beyond the curbs invalidates a timed lap. Extended excursions return the car behind its last legal progress when there is a safe gap. The race clock continues during recovery.

## Default controls

| Action | Keyboard | Controller |
|---|---|---|
| Accelerate and brake | W/S or up/down arrows | Right/left triggers |
| Steer | A/D or left/right arrows | Left stick |
| Return to the circuit | F | Y |
| Restart session | R | X |
| Pause or resume | Escape | Back in every mode or Start in circuit modes |
| Restart the opening sprint | R | Start |

Use the arrow keys and Enter, or the controller's directional controls and confirm button, to navigate menus. **Settings** includes driving control bindings, steering response, stick dead zone, engine and effects volume, fullscreen and graphics quality. Low graphics reduces the internal 3D resolution while keeping the dashboard at the window resolution.

## Local progress

The game stores the best valid Time Trial lap, latest Quick Race result, settings and bindings in Godot's per-user data directory as `driver.cfg`. It retains a previous copy for recovery. Engine and third-party notices are available under **Credits**.

## Development and hardware

The design targets 8 GB of total system RAM. The full-circuit implementation has yet to undergo gameplay or hardware testing. The earlier opening-sector results apply to that earlier milestone.

- [Development plan](DEVELOPMENT_PLAN.md)
- [Hardware and playtest criteria](docs/hardware-and-playtests.md)
