# Development plan

## Circuit terrain and scenery improvement plan

Preserve the measured racing surface, banking, timing, pit routes and low-poly style. Start with Imola, then use Barcelona to check whether the shared improvements also suit a dry, open circuit. Keep existing defaults for other circuits until reviewed.

### 1. Record comparable views and measurements

- Capture both circuits at 12 evenly spaced lap positions using the race sky, fixed daylight, camera settings and graphics preset. Include chase, nose and trackside replay views. Repeat with identical settings after each phase.
- At Imola, measure both sides every 10 m from Tosa through Rivazza. Record the drop from the verge, horizontal run, steepest local grade and length of uninterrupted steep banks. Check these four reference sections from the road and side-on. Distances start at the timing line, so add LINE when sampling road coordinates.

| Imola reference | Lap distance | Current drop | Horizontal run |
|---|---:|---:|---:|
| Piratella approach | 2,250 m | 28.5 m | 47.0 m |
| Acque Minerali | 2,800 m | 11.2 m | 18.8 m |
| Variante Alta exit | 3,400 m | 26.6 m | 44.3 m |
| Rivazza approach | 3,900 m | 16.9 m | 29.1 m |

### 2. Rebuild Imola’s surrounding terrain

- In hill_track.gd, replace the global lowest-height constraint for Imola. It allows a distant low section to cap the entire hill. Interpolate nearby road heights across the landscape, then constrain ground clearance locally under the road, pits and runoff. Check both routes wherever sections approach each other.
- Prototype an 8–12 m grid near the circuit with coarser distant terrain. Blend the verge into the hillside with 4–8 curved segments and smooth normals. Try 10–25% grades over 100–200 m where space allows. Raise the surrounding ground first. Limit transitions near tight bends to prevent overlapping or folded geometry.
- Shape a wooded climb from Tosa, a broad crest at Piratella, a valley at Acque Minerali, high fields at Variante Alta and a descending hillside toward Rivazza. Allow uphill banks on one side and open views on the other. Reserve retaining walls for constrained locations.
- Make rendered surfaces, collision, verge_floor and forest_floor agree. Test terrain joins, off-road recovery and object foundations. Preserve the existing drivable surface and verify that the road profile and lap length are unchanged.

**Completion check.** Inspect bare terrain before adding props. At all four references, remove the paired straight banks of roughly 60% grade. Flag continuous runs over 30% grade lasting 50 m along either side for visual review. Check the entire lap for exposed seams, buried pavement, floating barriers and obstructed sightlines. Treat the proposed dimensions and thresholds as tuning targets.

### 3. Add shared scenery in layers

1. Restrict mowing stripes to maintained verges. Use broad patches of grass, exposed soil and gravel on slopes. Blend across terrain joins.
2. Update woodland.gd so widening the terrain transition does not also widen its tree exclusion zone. Keep runoff, sightlines, access routes and structures clear. Plant shrubs and small rocks on suitable slopes, then cluster trees behind them.
3. Audit existing trackside.gd placements before adding more. Connect service roads to marshal posts, equipment and parked maintenance vehicles. Add short runs of boards and fencing where they help drivers judge speed. Place spectators, flags, tents and hospitality areas on usable ground with views of the track.
4. Batch repeated objects, simplify distant groups and reduce optional detail on Low. Reuse existing flag movement and assess subtle foliage motion after profiling.

**Completion check.** Compare the lap views at speed. Keep braking boards, apexes and rival cars readable. Check that trees, spectators and buildings meet the terrain and that distant scenery stays visible between clusters.

### 4. Give each pilot circuit a local identity

- **Imola.** Frame the Tosa tower with a small group of terracotta roofs. Alternate wooded corridors and open fields, use hedges and cypress rows around Variante Alta, and fit spectator terraces into the Rivazza hillside.
- **Barcelona.** Preserve long views and dry grass. Break up exposed banks with stone pine clusters, rocky soil and spectator terraces. Extend selected stands at braking zones and add hospitality or industrial buildings in the middle distance. Check that skyline landmarks remain visible.

### 5. Verify and roll out

- Add repeatable terrain checks for road clearance, mesh joins, slope measurements and placement heights. Run full-lap, driving regression and pit-stop tests. Inspect wet conditions and replay cameras on both pilots.
- Compare loading time, frame pacing, draw calls and peak memory against the baseline. Use the [hardware and playtest criteria](hardware-and-playtests.md) for six-car races at 720p. Target 60 fps on the MX150, 30 fps on Low on the proposed 8 GB integrated-graphics machine and at most 2 GB peak private memory. Record untested configurations explicitly.
- Review one circuit at a time, starting with other hilly layouts. Check level, coastal and street layouts separately before changing defaults. Keep terrain and scenery settings independently adjustable per circuit.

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
