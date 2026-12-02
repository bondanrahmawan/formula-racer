# Development plan

The first milestone is a playable race start. The first complete version ends when a player can launch the game, learn the circuit, finish a race, save a result and race again on the minimum test PC. The full circuit, racing modes, menus, controls and local saves are implemented in source. Gameplay testing, hardware qualification and release measurements are deferred. The milestones below retain their original scope and acceptance criteria.

## 1. Make the opening corner playable

1. Lay out a plain road with a grid, braking boards, a heavy braking zone, a fast bend and a curb. Keep the road collision surface smooth across joins. Provide a quick reset so the same corner can be driven repeatedly.
2. Implement acceleration, braking, automatic gear changes, speed-sensitive steering, grip loss and recovery. Tune keyboard steering buildup and gamepad dead zones separately. Update physics at a fixed rate. Check the same maneuver at both target display rates.
3. Try Godot's built-in vehicle on the test road. Keep it if the car brakes consistently, rides curbs predictably and survives side contact. If a repeatable problem persists after tuning, compare a simple custom arcade controller on that same maneuver before committing to it. Godot documents limitations in its built-in model. [Vehicle physics](https://docs.godotengine.org/en/stable/classes/class_vehiclebody3d.html) · [Fixed physics updates](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/physics_interpolation_introduction.html)
4. Add five rivals, a reference racing line and target corner speeds. Rivals must respond to a slower car, allow space when alongside, abandon a closed gap and recover after contact. Apply comparable braking and grip limits to every car.
5. Finish one representative corner visually and audibly. Add a chase camera, recognizable cars, road markings, simple shadows, scenery, rev-dependent engine sound, tire slip and nearby opponent audio.

**Completion check.** Start last, brake early in traffic, then repeat with a side-by-side entry. Verify the driver can place the car using either input device, hear a rival and read the braking point. Capture performance on both test machines while the cars are together. Fix recurring handling or performance failures here before furnishing the whole circuit.

## 2. Complete a race and a timed lap

- Close the circuit. Add ordered checkpoints, track limits, legal recovery points and grid positions. Calculate race order from completed laps and distance along the course.
- Implement countdown, start, lap timing, finish order, results, restart and Time Trial records. Define valid laps and recovery penalties consistently. A shortcut, reverse finish-line crossing or reset must never award an unearned lap or best time.
- Give rivals passing opportunities and recovery behavior around the full circuit. Check traffic behind a slow car and a rejoin after a spin.

**Completion check.** Finish a Quick Race, restart it, set a valid Time Trial record and attempt an invalid one. Verify close finishes, cars on different laps, final results and saved records. Repeat several laps to expose sustained performance issues.

## 3. Finish the circuit and player experience

- Produce the car, liveries, road, curbs, barriers and scenery. Reuse materials and geometry. Test distant fences for shimmer and braking boards for legibility at racing speed. Tune simpler distant models from the chase camera.
- Complete audio for acceleration, gear shifts, loss of grip, curb contact, impacts and rivals. Check that the loudest engine leaves nearby cars audible. Provide separate volume controls.
- Finish menus, pause, results, restart, remapping, sensitivity, graphics settings and local saves. Test menus with keyboard and controller, reconnection during a race and recovery from a damaged settings file.
- Observe new players on both input devices. Record where they miss a marker, overcorrect or abandon a pass. Retest the same maneuver after changing handling, camera or art.

**Completion check.** A new player can complete and retry a race without coaching, recognize the same braking point on the next lap, and recover their settings and valid best lap after relaunch.

## 4. Qualify the first release

Follow the [hardware and playtest criteria](docs/hardware-and-playtests.md) with final assets. Check a clean Windows launch and the full menu-to-race-to-restart flow. Record actual download and installed sizes, peak memory, frame pacing and known issues. Check asset rights, credits and bundled license notices.

Use the first finished circuit to estimate the art, layout, opponent tuning, memory and download cost of another. Decide on additional circuits or modes after the race passes the low-spec checks and players have tried it. A release date depends on those measurements and the remaining content choice.
