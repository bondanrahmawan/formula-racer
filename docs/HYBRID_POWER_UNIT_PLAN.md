# Hybrid power unit development plan (2026 rules)

Give every car a 2026-style power unit: a turbo ICE plus a 350 kW-class MGU-K, no MGU-H, a small energy store, per-lap harvest and deployment limits, a speed taper on deployment, Boost and Manual Override. Add 2026 active aerodynamics alongside it: a low-drag Straight Mode on straights and a high-downforce Corner Mode everywhere else. Scale the real numbers to this car instead of bolting them on, so circuits, rivals and records stay usable.

Today the car is ICE-only: about 347 kW at the crank (390 Nm at 8,500 rpm), friction brakes only, fuel burnt by distance and throttle, and a planning car in `track.gd` fixed at 315 kW. Nothing in `src/` or `tests/` models ERS, DRS or overtake power.

## Reference values and starting game values

The 2026 values are approximate. Check them against the FIA 2026 Technical Regulations (Power Unit section) before locking constants. The game values are starting points for tuning, not targets.

| Quantity | Real 2026 (approx.) | Game starting value | How it is scaled |
|---|---|---|---|
| ICE peak power | ~400 kW | 185 kW | Real × POWER_SCALE 0.463 (this car's 347 kW peak over about 750 kW real). Was raised to 210 kW in Phase 6 for pace, then set back to the real figure on 11 December 2026 |
| MGU-K peak power | 350 kW | 162 kW | Real × POWER_SCALE |
| MGU-K torque at crank | — | 250 Nm (tunable) | Limits low-rpm deployment; tyres limit it anyway |
| MGU-H | Removed | None | Turbo spool lag comes back |
| Energy store usable window | 4 MJ | 2.63 MJ | Real × ENERGY_SCALE = POWER_SCALE × TIME_SCALE 1.42 (this car's planned lap over the real 2025 pole, mean of 22 circuits, 1.27 to 1.54), so the store covers the same share of a lap as in reality |
| Harvest per lap (store charge cap) | 8 MJ in a race, 7 MJ in qualifying (cut from 8.5 and 8 after the Australian GP); the FIA may lower it per circuit | 5.26 MJ in a race, 4.60 MJ in qualifying and Time Trial, every circuit | Real × ENERGY_SCALE |
| Deployment taper | Full to ~290 km/h, zero by ~355 km/h | Full to 212 km/h, zero by 259 km/h | Real speeds × 0.73 (248 ÷ 340 km/h top speed) |
| Manual Override | Within 1 s at a detection point: full power held to ~337 km/h, +0.5 MJ harvest that lap | Full power held to 246 km/h (still zero by 259 km/h), +0.33 MJ that lap | Speeds × 0.73, energy × ENERGY_SCALE |
| Boost (race) | At most +150 kW over the power the car would use at that moment, from the Miami GP | At most +69 kW over the map's power in races; full MGU-K power in qualifying | Real × POWER_SCALE |
| Super clip | Up to 350 kW (250 kW before Miami), aimed at 2 to 4 s a lap | 60 kW, wherever the map says | Not on the real figure: see the retune status |
| MGU-K efficiency | ~95% | 0.95 each way | — |
| Store efficiency | ~95% | 0.95 each way | Round trip ≈ 0.81 |
| ICE thermal efficiency | ~50% | 0.50 | Fuel burn follows ICE work |
| Fuel lower heating value | ~43 MJ/kg | 43 MJ/kg | — |
| Active aero, Straight Mode | Front and rear wing flaps open in FIA-designated zones, for every driver on every lap (not gap-based, unlike DRS) | Air drag × 0.65, downforce × 0.55 of Corner Mode | Tuned so a car whose store never empties reaches today's 248.8 km/h top speed |
| Active aero, Corner Mode | Flaps closed; the normal downforce level | Today's car and setup, unchanged | Cornering limits and plans stay as measured |
| Chassis mass | 768 kg minimum, from 800 kg | Today's mass × 0.96 | Real ratio |
| Chassis downforce (Corner Mode) | About 30% less (FIA); other sources 15 to 30% | Today's × 0.70 | Real ratio; see the real-figure retune |
| Tyres | 25 mm narrower at the front, 30 mm at the rear | Today's grip | No published grip figure |
| Mode change | Back to Corner Mode when the driver brakes or the zone ends | Flaps take 0.3 s to move (tunable) | Must be fully closed before peak braking |

All of these go in one constants table so the circuit and balance tuning stays in one place.

## Phase 0. Baseline and decisions

1. Record the current state before changing anything:
   - Lap times on every circuit from `tests/full_laps.gd`.
   - Top speed, braking and acceleration from `tests/car_handling.gd`.
   - Rival race pace against the player plan.
   - Frame time with six cars at 720p on the MX150.
2. Decide the pace target. Proposed: Balanced mode lap times within ±3% of today's, tuned through the energy budget, not by adding power.
3. Decide how saved best laps and records are kept: mark existing records "pre-hybrid" or keep them in a separate table.

**Completion check.** Baseline numbers are written into [hardware-and-playtests.md](hardware-and-playtests.md) and the two decisions are recorded here.

**Status (11 December 2026).**
- The car, lap and physics-cost baselines are recorded in [hardware-and-playtests.md](hardware-and-playtests.md#hybrid-power-unit-baseline-december-2026).
- The windowed frame time still needs a run with the game window kept in front.
- Proposed decisions, not yet confirmed by the owner:
  - Balanced-mode lap times within ±3% of the baseline.
  - Existing best laps and records kept and marked "pre-hybrid".

Phase 1 is done: [src/car/power_unit.gd](../src/car/power_unit.gd) with [tests/power_unit.gd](../tests/power_unit.gd) (31 checks).

## Phase 1. Power unit core (no car changes yet)

New file `src/car/power_unit.gd`: a plain `RefCounted` class, not a Node, so it adds no scene nodes. It holds:

- The constants table above.
- State: store energy (J), energy harvested this lap, energy deployed this lap, mode, boost, override armed.
- `deploy_torque(crank_omega, request, speed, dt)`: returns MGU-K torque at the crank. Limits, in order:
  1. Power.
  2. Torque.
  3. Store energy left.
  4. The speed taper (and the override taper when armed).
- `harvest_torque(wheel_omega, request, dt)`: returns braking torque the MGU-K takes. Limits:
  1. Power.
  2. Store room.
  3. This lap's harvest cap.
- `new_lap()`, `reset(session)`, and a `state()` and `apply_state()` pair for replay and online.
- Losses on both conversions, so harvesting then deploying is never free.

New test `tests/power_unit.gd`. It checks:
- Energy is conserved minus the losses.
- No cap can be exceeded at any timestep.
- The taper follows the curve.
- The store never goes outside its window.
- The lap counters reset at the line.

**Completion check.** The test passes headless with `--quit-after`; nothing in the race changes yet.

## Phase 2. Deployment in the drive loop

In `car.gd` `drive()`:

1. Scale `TORQUE_CURVE` to the 185 kW ICE (×0.53, same rpm shape).
2. In each substep, add MGU-K torque to ICE torque before the gear ratio. Traction control, the diff and wheelspin then act on the total, as in the real car.
3. Shift fill: during `shift_timer`, the MGU-K covers part of the torque gap instead of today's full cut.
4. The throttle maps to a total torque request. The ICE covers it first and the MGU-K adds the rest, following the active deployment map (Phase 5). Until then the map is "deploy whenever throttle > 0.9".
5. Expose for other systems: `ice_kw`, `ers_kw` (positive deploying, negative harvesting), store energy, mode.

**Completion check.**
- `car_handling.gd` passes with its acceleration and top-speed checks updated: 0–200 km/h and top speed are measured with a full store and with an empty one.
- An empty store gives a clearly slower but drivable car.

**Status (11 December 2026).**
- **The hybrid is off by default** (`car.set_hybrid(true)` turns it on). The race, the rivals and their plans still use the engine-only car until Phase 6. `car_handling.gd` is left unchanged as the engine-only check.
- **New test:** the hybrid measurements are in [tests/hybrid_drive.gd](../tests/hybrid_drive.gd) (12 checks pass).

  | Flat out on flat ground | 0–100 km/h | 0–200 km/h | Top speed |
  |---|---:|---:|---:|
  | Engine-only car | 2.50 s | 7.13 s | 248.8 km/h |
  | Hybrid, full store (empties after 12.4 s) | 2.50 s | 6.78 s | 201.1 km/h once empty |
  | Hybrid, empty store | 4.18 s | 26.70 s | 201.1 km/h |
  | Hybrid, store kept full | 2.50 s | 6.78 s | 231.8 km/h |

- **Gearbox:** at full throttle, the hybrid's gearbox now picks the gear with the most engine drive at the wheels. The fixed shift points left the 185 kW engine stuck in sixth at about 6,700 rpm (145 kW), when fifth at 9,000 rpm gives 184 kW. The engine-only car's shifting is unchanged.
- **Finding: top speed.** Even with deployment that never runs out, the 2026 taper holds the hybrid to 231.8 km/h, 7% below the engine-only car. The real 2026 cars make this up with active aerodynamics, which is now Phase 2A.

## Phase 2A. Active aerodynamics

The real 2026 cars have movable front and rear wing flaps:
- **Straight Mode** opens the flaps in designated zones: much less drag, much less downforce.
- **Corner Mode** closes them for braking and cornering.

Every driver can use Straight Mode on every lap, whatever the gap. The gap-based overtaking aid is Manual Override (Phase 5). Without active aero, the hybrid loses about 17 km/h of top speed (Phase 2 finding) and fast circuits can't reach the lap-time target.

1. **Zones, computed once at session load in `track.gd`.**
   1. Mark every run of stations where the plan is flat out and the racing line is nearly straight for at least 250 m. A curvature limit lets fast kinks count; the exact value is to be tuned.
   2. Each zone starts after the corner exit and ends before the braking point.
   3. Check the zones by hand on Monza, Spa, Monaco, Baku and Las Vegas. Real zones are set by the FIA per circuit.

   Nothing extra runs per frame.
2. **Car (`car.gd`).**
   - Add `aero_mode` (0 Corner, 1 Straight) and a flap position that moves between them in 0.3 s.
   - Drag and downforce in `drive()` scale between Corner and Straight Mode with the flap position, on top of the setup's `drag_scale` and `downforce_scale`.
   - `axle_cornering()` uses the same downforce, so the aids see what the car really has.
   - The flaps close automatically on brake pedal above 5%, on steering past a small angle, on a big lift off the throttle, when the zone ends, or when a wing is damaged past a threshold. In Straight Mode the car must never enter a braking zone with its flaps open.
3. **Activation.** Activation follows the real procedure: the driver opens the flaps in a zone. The game also has an assist, default on, that opens them automatically in zones. Rivals always open them automatically.
4. **Interaction with the other systems.**
   - Slipstream and wake keep working on top of either mode.
   - Super-clipping (Phase 3) and the deployment maps (Phase 5) are planned with Straight Mode drag on straights.
   - The wing setup levels still apply: they set the Corner Mode level, and Straight Mode scales from it.
5. **Visuals (`car_body.gd`, `car.gd`).** Rotate a flap part of each wing with the flap position. This is a transform change, with no new draw calls. It must combine with the existing damage sag (`wing_sag`).
6. **Tuning.** Start with Straight Mode drag × 0.65 and downforce × 0.55. Then tune:
   - The drag share, so the hybrid with a store that never empties reaches the 248.8 km/h baseline top speed on flat ground.
   - The downforce share, so a car that is left open by mistake in a fast kink is noticeably loose, but catchable with aids on.

**Completion check.** New checks in `tests/hybrid_drive.gd`:
- Top speed with a store that never empties is within 2% of 248.8 km/h.
- Braking from top speed with the flaps closing at the brake point takes within 3% of the Corner Mode baseline distance.
- The flaps are fully closed by peak deceleration.
- The aids' cornering estimate matches the car within 10% in both modes.
- Each circuit has at least one zone, and none overlaps a braking point.

`car_handling.gd` is unchanged with active aero off.

**Status (11 December 2026).** Built, and off by default (`car.set_active_aero(true)`).
- **Car checks pass** ([tests/active_aero.gd](../tests/active_aero.gd), 17 checks):
  - With unlimited energy, Straight Mode reaches 247.3 km/h, within 0.6% of the 248.8 km/h baseline; Corner Mode reaches 231.8 km/h. The starting shares (drag 0.65, downforce 0.55) needed no tuning.
  - From 240 km/h with the flaps open at the brake point, the car stops in 94.7 m against 94.1 m in Corner Mode. The flaps close in 0.30 s and the car stays straight.
  - Cornering at 60 m/s drops from 27.7 to 24.3 m/s² with the flaps open. The aids' estimate is within 2% of the car in both modes.
- **Zones pass on all 25 circuits** ([tests/aero_zones.gd](../tests/aero_zones.gd)):
  - Between 1 and 6 zones each, covering 8–52% of the lap.
  - `AERO_ZONE_GRIP` was raised from 0.6 to 0.7 so Monaco's start/finish straight counts; one kink there needs 63% of Straight Mode's grip. Monaco now has one zone, from 3,250 m to 190 m past the line.
  - The zones still need a review by hand against the real ones.
- **The braking check changed.** "Fully closed by peak deceleration" can't be met, because in this game braking is strongest the instant the pedal goes down. The test checks instead that the flaps close within their 0.3 s travel and that braking distance stays within 3%.
- **No visible flap yet.** Each wing is one mesh, so a moving flap needs a separate part: about 2 more draw calls per car, 12 with six cars. That's a decision for the owner, deferred to Phase 7.

## Phase 3. Recharging (harvest)

1. **Braking regen with brake-by-wire.** The pedal sets total rear brake torque from `brake_front`, as today. The MGU-K takes what it can and the friction brakes add the rest, so the brake balance stays the same while harvest is available.
2. **ABS and stability control cover the regen.** When ABS releases a locking rear wheel, the regen torque is cut too. Stability control's corrective braking stays friction-only.
3. **Full-store handover.** When the store fills or the lap cap is reached, regen ramps out over about 30 ms and friction picks it up. Keep a small, tunable lag so the rear briefly brakes a little differently, as drivers report in real cars. Make sure it can't lock the rears with ABS on.
4. **Overrun harvest.** Off throttle, the MGU-K harvests in place of part of today's fixed engine-braking drag. Total retardation stays roughly the same.
5. **Part-throttle and super-clipping.** Two cases, both following the map:
   - At part throttle, the ICE runs above demand and the MGU-K absorbs the surplus.
   - At full throttle near the end of long straights, the MGU-K harvests and the car plateaus or slowly loses speed. This is the 2026 super-clip.
6. **Brake heat** counts only the friction share, so heavy-harvest braking glows less.

**Completion check.**
- Braking distance from 250 km/h with ABS on stays within 2% of baseline, with the store empty and with it full.
- No rear lock-up during the handover across 20 repeated stops.
- Harvest per lap never exceeds the cap.
- On Monza and Las Vegas, braking alone does not refill the store, and super-clipping does.

**Status (11 December 2026).** Built, still off by default. The harvest rules are interim, in `car.gd`, until the Phase 5 maps replace them:
- From 5% brake pedal, regen takes the rear axle's share of the braking, and the friction brakes follow 30 ms late.
- Between 5% and 90% throttle, the engine runs at full load.
- Super-clipping: flat out above 212 km/h with the store under 50%, the MGU-K harvests up to 60 kW. It holds until the driver lifts, brakes, or the store reaches 65%.

Results:
- **Braking passes** ([tests/hybrid_harvest.gd](../tests/hybrid_harvest.gd)):
  - From 250 km/h: 100.4 m with an empty store (0.36 MJ harvested, 165 kW peak), against 100.8 m for the engine-only car. With a full store or the lap allowance used up, the stop is identical to the engine-only car.
  - Across 20 stops where the store fills partway through, distance stays within 100.4–100.8 m. The rears never lock and the car stays straight.
  - Brake heat peaks at 0.42 with regen, against 0.53 without.
- **Overrun:** lifting at 200 km/h slows the car exactly as much as the engine-only car (13.12 m/s in 3 s) and stores 0.13 MJ.
- **Part throttle:** holding 160 km/h, the engine runs at 185 kW against about 76 kW of road load, and the car holds its speed.
- **Whole laps pass** ([tests/hybrid_lap.gd](../tests/hybrid_lap.gd)). In MJ per lap:

  | Circuit | Braking | Overrun | Part throttle | Super-clip | Deployed | Allowance |
  |---|---|---|---|---|---|---|
  | Monza | 1.91 | 0.05 | 0.47 | 1.88 | 3.89 | 4.64 |
  | Las Vegas | 2.44 | 0.06 | 0.65 | 1.81 | 4.48 | 4.96 |

  On both, braking gives back about half of what a lap deploys, and super-clipping makes up most of the rest. Monza's store settles at 0.35 MJ at the line; Las Vegas ends each lap empty.
- **Super-clipping is too strong for now.** Over a 15 s straight it pulls the car from 247 to 200 km/h. Real super-clipping lasts a few seconds at the end of a straight. The Phase 5 maps decide where and how much to clip.

## Phase 4. Fuel follows engine work

1. Replace burn-per-metre in `drive()` with fuel mass = ICE work ÷ (0.50 × 43 MJ/kg).
2. Replace `FUEL_PER_LAP_KG` in `race.gd` with a per-circuit start fuel, measured from a simulated Balanced lap plus the existing margin.
3. Harvesting through ICE overload costs fuel; lift-and-coast saves both fuel and energy.

**Completion check.** Fuel per lap differs by circuit and a race ends with the expected small margin on every circuit in `full_laps.gd`.

**Status (11 December 2026).** Built. Every car runs the hybrid and active aero when `race.hybrid_cars` is set; it is off by default.
- **Fuel burn.** The hybrid burns fuel at the engine's crankshaft work ÷ 21.5 MJ/kg. The engine-only car keeps its old burn.
- **Start fuel.** It comes from `track.hybrid_fuel_per_lap()`, which works it out from the racing line's speed plan instead of driving a simulated lap: the engine runs at full load whenever the car isn't slowing, and the MGU-K helps it accelerate until it has given back the lap's harvest. The race's existing margin (2% plus a tenth of a lap) stays.
- **Lift and coast saves fuel:** with the throttle at 5% or less, the engine burns nothing. Part-throttle harvest costs fuel, because the engine runs at full load.
- **The check passes on all 25 circuits** ([tests/hybrid_fuel.gd](../tests/hybrid_fuel.gd), a two-lap race on each):
  - A flying lap burns 0.55 kg (Monaco) to 1.05 kg (Spa).
  - The estimate is 1–8% above what the lap burns on 24 circuits. Spa is the exception: 0.6% under, so it relies on the race's 2% margin.
  - Every car finishes with 0.10–0.23 kg left.
  - The check runs in `hybrid_fuel.gd` rather than `full_laps.gd`, because `full_laps.gd` drives the engine-only car without burning fuel.
- **Owner decision: race fuel loads drop a lot.** At 6 kg a lap, the old load made the start of a long race much heavier. With the hybrid, a 20-lap race at Monza starts with about 17.4 kg instead of 123 kg, so fuel weight now barely changes the car over a race. The scaled-down engine burns about 0.15 kg a km, against about 0.23 for a real 2026 car. Decided 11 December 2026: keep the lighter loads.
- **Faster test runs.** `--fixed-fps 60` keeps the 60 Hz physics but stops waiting for real time. A two-lap race takes about 25 s instead of about 4 minutes. It also makes race tests repeatable. Run in real time, Monaco's `full_laps.gd` changes from run to run (cars swap places, laps differ by up to 3.7 s), so the December baseline can only be matched to within that noise.
- **Regression passes:**
  - `power_unit`, `hybrid_drive`, `active_aero`, `hybrid_harvest`, `aero_zones` (all 25 circuits) and `season` all pass.
  - `car_handling` passes, and its output is identical to the pre-hybrid baseline.
  - `full_laps` on Monza, Monaco and Spa passes. Monza matches the baseline exactly; Monaco and Spa are within 0.06 s, which is inside the real-time noise.
  - Two `hybrid_drive` checks from Phase 2 were rewritten for super-clipping. Flat out on an endless straight, the store now falls to 0.61 MJ (32%) and starts clipping instead of running empty. The car then holds 187 km/h, against 201 km/h on an empty store.

## Phase 5. Deployment maps, modes, Boost and Override

1. **Per-circuit map, computed once at session load in `track.gd`.** For each 2 m station on the racing line:
   1. Estimate the time gained per joule of deployment and per joule of harvest cost, using the existing plan and `estimate_run()`.
   2. Fill the best stations first until the lap's energy is used.
   3. Plan harvest (braking, overrun, super-clip) so energy at the line comes back to its starting level.

   Use Straight Mode drag inside the active aero zones (Phase 2A) and Corner Mode drag elsewhere. Nothing extra runs per frame.
2. **Modes,** each a different map from the same calculation:
   - Harvest: finish the lap with more energy than you started.
   - Balanced: finish level.
   - Push: spend down to a floor.
   - Qualifying: empty the store in one flying lap.
3. **Boost:** full MGU-K power on demand, ignoring the map, until released or the store is empty.
4. **Manual Override:**
   - Place a detection point before the longest straights of each circuit, picked automatically from the plan and then reviewed by hand.
   - Being within 1.0 s of the car ahead at the detection point arms Override for the following straight.
   - Override is off for the first two laps, after a restart, and under the safety car or yellow flags.
5. **New lap:** reset the per-lap counters at line crossing (where `lap_timing.gd` increments `lap`).

**Completion check.**
- In Balanced mode, energy at the line stays within ±5% over 10 laps on five varied circuits: Monza, Monaco, Suzuka, Las Vegas and Hungaroring.
- Qualifying mode is the fastest lap and ends with an empty store.
- Override arms only under its conditions.

**Status (11 December 2026).** Built. Figures are on the Phase 6 energy budget (2.8 MJ store, 6 MJ harvest, 210 kW engine).
- **How the maps are worked out** (`track.gd` `build_ers_maps`, at most about 0.45 s a circuit at session load):
  - The lap is split into 8 m stretches. Each stretch's value is the time a joule of deployment saves there: (distance to the next braking point + 20 m) ÷ v³, from a quick simulated lap.
  - Each mode has one price, found by bisection so its simulated lap ends with its planned store change: Harvest +0.5 MJ, Balanced level, Push −0.5 MJ (not below 20% of the store).
  - The car deploys where value × 0.9 (the round-trip efficiency) beats the price, and super-clips where value is below price × 0.9. Between the two it does neither.
  - Qualifying takes the price that gives the fastest lap from a full store. After the store first runs empty it uses a second price. From the last braking point to the line it deploys everything and harvests only under braking.
- **The car follows its mode's planned store level through the lap.** The price is raised or lowered by how far the store is from that level, plus a slow correction for any lasting gap. Balanced aims at its plan from a half-full store, so it settles there from any start. Push never aims above Balanced, and Harvest never below it.
- **Manual Override:**
  - Detection points sit 150 m before the two longest active aero zones of 500 m or more. A circuit's longest zone always counts.
  - Override arms within 1.0 s of the car ahead from lap 3, under green, outside yellow zones, in races and sprints only, and only once the leader is two laps past a restart.
  - It ends where its zone ends, even past the line, and its extra harvest counts for the lap it ends in.
- **Checks:**
  - [tests/ers_maps.gd](../tests/ers_maps.gd) passes on all 25 circuits: Balanced ends level, Harvest fuller, Push emptier, and the mode laps are ordered Qualifying < Push < Balanced < Harvest.
  - On the bigger store, a Qualifying lap can't empty 2.8 MJ at Monaco, Mexico or Austin, because braking puts back more than the straights can use. There the check is that it spends as much as a lap that deploys at every chance.
  - [tests/hybrid_modes.gd](../tests/hybrid_modes.gd) checks all of Override's conditions. The Balanced store at the line stays within 5% over ten flying laps on Monza, Monaco, Suzuka, Las Vegas and Hungaroring.
  - Driven flying laps from a full store: Monza Harvest 2:03.6, Balanced 1:57.2, Push 1:56.8, Qualifying 1:55.7 (ending with 0.008 MJ); Monaco 1:45.9, 1:42.9, 1:42.0 and 1:40.9 (ending with 0.002 MJ).
- **Two findings:**
  - At Monaco the store settles about 0.13 MJ below the plan's level. The test driver laps about 14% slower than the plan, so the store follows a different curve through the lap. It is steady from lap to lap.
  - On worn tyres the car can't use the MGU-K's full drive, so the store settles higher (Monza: 1.14 MJ against 0.95 MJ on the 1.9 MJ store). It stays steady rather than drifting. The Balanced check runs with tyre wear off.

## Phase 6. Planning car and rivals

1. Rework `track.gd`'s planning car:
   - `drive_accel()` takes the station's deployment from the map instead of a fixed `CAR_DRIVE_POWER`.
   - `top_speeds` include the taper, super-clipping and Straight Mode drag in the active aero zones.
   - `air_drag()` takes the station's aero mode.
   - `estimate_run()` follows them. Cornering and braking limits stay on Corner Mode.
2. Give rivals their own power unit, map and mode:
   - Rivals open Straight Mode in every zone and close it at the zone's end.
   - Skill sets how well they manage energy. Weaker rivals overspend and clip early.
   - Rivals use Override within 1 s and deploy to defend when a car is alongside into a straight.
3. Recalibrate:
   - `RIVAL_LAP_FACTOR`.
   - Qualifying time generation.
   - Driving-school targets.
   - The plan-against-car checks in `car_handling.gd`.
4. Rivals behind the safety car harvest to full.

**Completion check.**
- `full_laps.gd`, `driving_regressions.gd`, `rival_mistakes.gd` and `pit_stops.gd` pass.
- Rival race pace matches the player plan within today's tolerance.
- Overtakes on straights still happen and are not one-sided.

**Status (11 December 2026).** Built. It runs whenever the cars are hybrid: the Power unit race option from Phase 7, or the `RACER_HYBRID=1` environment variable for the test suite.
- **Planning car** (`track.gd`):
  - `drive_accel()` takes a station index. With it, the hybrid planning car drives with each 8 m stretch's power from the Balanced map: the engine plus the MGU-K with its taper, the engine alone, or the engine less 60 kW where it clips. It also uses Straight Mode drag in the aero zones.
  - The lap estimates, the racing guide, the rivals' plans and the driving-school targets all follow it.
  - Its top speed stays the engine-only car's. A top speed that changed along the lap acts as a speed limit, so the planned cars lifted mid-straight. The hybrid already reaches that speed in Straight Mode.
- **Owner decision, 11 December 2026: tune the hybrid to within 3% of today's pace.**
  - On the scaled real figures, the planning car was 1.4–5.4% slower (2.9% on average), and up to 6% in a driven race.
  - Raising the harvest cap from 4 to 8 MJ changed nothing, because what the car can recover limits it first. Moving the taper changed nothing either.
  - The engine went from 185 to 210 kW, the store from 1.9 to 2.8 MJ and the harvest cap from 4 to 6 MJ a reference lap.
  - The planning car is now −0.2% to +2.6% against the engine-only car (+0.6% on average). Driven two-lap races: Monza +1.2–2.7%, Jeddah +0.6–3.5% across the six cars.
  - The rest of the gap comes from fast bends outside the aero zones, where only the engine drives above the taper. ICE 215 kW barely moved it.
- **Rivals** (`race.gd` `rival_energy`):
  - They run Balanced, Harvest behind the safety car or VSC, and Qualifying in qualifying.
  - Skill scales each stretch's value by up to e^±1.2 (Easy) down to e^±0.2 (Expert), so weaker rivals deploy and clip in worse places.
  - In races they hold Boost while another car is within 6 m on a straight and their store is over 30%.
  - They use Override as soon as they are offered it.
- **Recalibration:**
  - A rival with no qualifying time gets the planned lap × the ratio of the Qualifying map's lap to the Balanced map's.
  - `RIVAL_LAP_FACTOR` stays 1.03: the hybrid's driven-to-planned ratio is about 1% higher, within the rivals' random variation.
  - `car_handling.gd` is unchanged; it checks the engine-only car, and its output still matches the pre-hybrid baseline exactly.
- **Gearbox fix.** Flat out, the hybrid's gearbox held a gear to the limiter on the way up but only changed down below 8,900 rpm in the lower gear. A car slowing in top gear after its store emptied stayed there, holding 200 km/h instead of 209.6. It now changes down when the lower gear gives 3% more drive below 9,200 rpm.
- **Checks with every car hybrid:**
  - Pass: `full_laps` (Monza, Monaco, Spa, Jeddah), `driving_regressions`, `rival_mistakes`, and every hybrid test (`power_unit`, `hybrid_harvest`, `hybrid_drive`, `active_aero`, `aero_zones`, `ers_maps`, `hybrid_fuel`, `hybrid_lap`, `hybrid_modes`).
  - `pit_stops` passes with two exceptions:
    - Baku's "no scenery stands in the pit lane" fails for the engine-only car too, and none of these changes touch scenery, so it was already failing at the last commit.
    - The hybrid loses up to 0.9 s more per stop, because the lane's speed limit costs a faster car more. That put Portimão, the longest lane, at 32.2 s against the 32 s ceiling, so the ceiling is now 33 s.
- **Overtakes still happen, but less often** in two-lap, six-car races (engine only → hybrid): Monza 2 → 2 place changes, Monaco 4 → 3, Spa 5 → 4, Jeddah 15 → 6. Whether they are one-sided is not measured yet.

**Real-figure retune (11 December 2026).** The owner asked to tune the hybrid to the real 2026 numbers rather than to today's pace, and to add the 2026 chassis. This replaces the Phase 6 budget above.
- **Sources:**
  - [FIA refinements, 20 April 2026](https://api.fia.com/news/refinements-2026-fia-formula-1-regulations-agreed-all-stakeholders): from Miami, super clip up to 350 kW (2 to 4 s a lap), race Boost at most +150 kW, qualifying recharge 7 MJ.
  - [Autosport, Melbourne](https://www.autosport.com/f1/news/f1-melbourne-fia-cuts-recoverable-energy-in-qualifying-to-stop-extreme-tactics/10802294/): race recharge 8 MJ, 8.5 MJ with Overtake.
  - Pole times for every 2025 and 2026 Grand Prix: formula1.com pole position awards ([2025](https://formula1.com/en/results/2025/awards/pole-positions), [2026](https://www.formula1.com/en/results/2026/awards/pole-positions)).
  - Chassis: [McLaren](https://www.mclaren.com/racing/formula-1/2026/explaining-f1s-new-2026-regulations/) and [Motor Sport](https://www.motorsportmagazine.com/articles/single-seaters/f1/how-the-f1-chassis-is-changing-under-2026-regulations/): minimum mass 800 → 768 kg, about 30% less downforce, tyres 25 mm (front) and 30 mm (rear) narrower.
- **Scaling:**
  - Power uses POWER_SCALE = 347 ÷ 750 kW.
  - Energy uses POWER_SCALE × TIME_SCALE. TIME_SCALE 1.42 is this car's planned lap over the real 2025 pole, the mean over 22 circuits (1.27 to 1.54).
  - Scaling energy by time as well keeps the store and the harvest covering the same share of a lap as in reality. Scaled by power alone, they would cover the same seconds, which is a smaller share of this car's longer laps.
  - The harvest allowance is now the same on every circuit, as the real one is, instead of following the lap length.
- **Power unit:**
  - Engine 185 kW, MGU-K 162 kW, store 2.63 MJ, harvest 5.26 MJ a lap in races and 4.60 MJ in qualifying and Time Trial, Override +0.33 MJ.
  - Race Boost adds at most 69 kW to what the map gives.
  - Not on the real figure: super clipping stays at 60 kW wherever the map says. The real 350 kW is limited to a few seconds a lap, which the maps cannot plan yet.
  - Also not modelled: the 250 kW deployment limit outside the FIA's "key acceleration zones", which have no public definition.
- **Chassis** (car.gd `CHASSIS_MASS`, `CHASSIS_DOWNFORCE`; track.gd `set_chassis`):
  - Hybrid cars weigh 768/800 of today's car and keep 70% of today's Corner Mode downforce.
  - The planning car follows: its mass, and its grip and braking from downforce per unit of weight. So corner speeds, braking points, maps, rivals and the guide all follow the 2026 car.
  - The active aero zones are still found with today's downforce, because the FIA fixes them for the circuit. Built with the 2026 chassis, they shrank at Spa and Jeddah, and race pace there jumped 3 points.
  - Tyres keep today's grip. Pirelli designed the narrower tyres to lose very little, and there is no published figure.
- **Pace against reality** (`.tools/real_pace_probe.gd`; hybrid qualifying lap against the engine-only lap, compared with 2026 pole against 2025 pole):

  | Hybrid | Game qualifying gap | Real gap | Game race pace |
  |---|---|---|---|
  | Phase 6 budget (ICE 210 kW, 2.8 MJ, 6 MJ per 5 km) | −0.8% | +2.9% | +0.5% |
  | Real power unit, today's chassis | −0.2% | +2.9% | +1.6% |
  | Real power unit, 2026 chassis (downforce × 0.70) | +0.8% | +2.9% | +2.4% |

  - The real gap ranges from +1.2% at Mexico to +5.9% in Bahrain.
  - Downforce barely moves this car's laps: each 10% less costs 0.1 to 0.3% of lap time. This car's mechanical grip (17.2 m/s²) is about twice its downforce grip at 200 km/h, where a real F1 car is the other way round. So the real 30% cut cannot reach the real lap-time gap. No level inside the published 15 to 30% range does.
  - The FIA's 30% also follows the real circuit-to-circuit pattern best (correlation 0.25, against −0.10 with no cut).
  - Closing the remaining 2.1% needs a figure with no published source, such as the tyres' grip loss. That is left for the owner to decide.

## Phase 7. Player-facing pieces

1. **HUD in `race_display.gd`:** an energy store bar, the deploy/harvest flow, the mode, and markers for Override armed, Boost and Straight Mode (zone available, flaps open). Add one panel; no per-frame text rebuilds.
2. **Controls:** mode cycle, Boost (hold), Override (press) and Straight Mode (press, when the assist is off). Bind them for keyboard and gamepad alongside the existing controls. Add an "Active aero assist" option next to the other driving aids.
3. **Racing guide:** mark where the active aero zones start and end on the road, the way braking points are already shown.
4. **Race engineer:** add mode orders and calls: "harvest this lap", "store low", "Override available".
5. **Telemetry:** add `ers_kw`, `store_mj`, `ice_kw`, `fuel_flow` and `aero_flap` to `CHANNELS` and `ALL_CHANNELS`.
6. **Audio in `motor_sound.gd`:**
   - An MGU-K whine layer that follows `ers_kw`.
   - A quieter engine note while super-clipping.
   - Turbo spool lag now that there is no MGU-H.
7. **Docs:** update the README's driving and HUD sections.

**Completion check.** A new player can read the store and mode at a glance at speed. Screenshots at 720p show the HUD doesn't cover the mirrors or the gaps.

## Phase 8. Replay, ghost, online and handover

1. Add the store energy, `ers_kw`, mode, boost/override and the active aero flap position to `car.gd`'s `state()` and `apply_state()`. This covers replays and the ghost car, whose wings must open and close as they did live.
2. Interpolate them in `remote_driver.gd`.
3. Extend the online packet in `online.gd`. `read_state()` reads 14 fixed floats today, so this changes the format: bump the protocol version and refuse a mismatched peer with a clear message.
4. When a car is handed over (`tests/remote_handover.gd`), it must keep its store energy and lap counters.

**Completion check.** `replay.gd`, `ghost_car.gd`, `online_lobby.gd` and `remote_handover.gd` tests pass. A replay shows the same deploy and harvest as the live lap.

## Phase 9. Damage and race control

1. Add an ERS failure: heavy hits or overheating can push the car into ICE-only limp mode, and in rare cases retire it with the reason `"ERS"`. Add an `ERS` line to `damage_text()`.
2. Race control: no Override in the first two laps, after a restart, or under yellow flags or the safety car.
3. Active aero:
   - A wing damaged past a threshold, or broken off, stays in Corner Mode.
   - Race control can disable Straight Mode in the wet, under yellow flags and behind the safety car.

**Completion check.** `damage.gd` and `race_control.gd` pass with new cases for ERS limp mode, Override suspension, and Straight Mode being locked out by damage, rain and the safety car.

## Phase 10. Verification and performance

1. Run every test in `tests/` headless with `--quit-after`.
2. Compare against the Phase 0 baseline:
   - Lap times.
   - Rival pace.
   - Fuel margin.
   - Frame time and draw calls with six cars at 720p on the MX150.

   The power unit must add no nodes and no measurable frame time.
3. Playtest on Monza, Monaco, Suzuka and Las Vegas. Check that:
   - Energy choices are readable.
   - Super-clipping feels intentional, not like a bug.
   - Override creates passes without making them automatic.
   - Straight Mode feels stable, and the flaps closing under braking never catches the driver out.

## Milestones

- **M1 – Player car (Phases 0–4, with 2A):** Time Trial with full deployment, harvest, fuel and active aero. Rivals still use the old car model; that is fine for testing, but not for shipping.
- **M2 – Strategy (Phases 5–6):** maps, modes, Boost, Override and rivals on the same rules.
- **M3 – Complete (Phases 7–10):** HUD, controls, audio, replay, online, damage and full verification.

Ship only at M3. M1 and M2 must not be merged into a playable release on their own, because rivals and records would be inconsistent.

## Risks

1. **Recalibration:** the planning car, rivals, school targets and records all assume a fixed 315 kW. Phase 6 is the largest phase.
2. **Regen blending with ABS and stability control** can make the rear unstable under braking. Phase 3 checks it explicitly.
3. **The online protocol changes**, so old builds can't race new ones.
4. **Super-clipping can read as a fault.** The HUD and engineer have to explain it.
5. **The 2026 numbers have been adjusted during the season.** Keep them in one table so later changes are a one-line edit.
6. **Active aero stability:** losing downforce at speed can spin the car if the flaps are still open on entry to a braking zone or a fast kink. Phase 2A closes them on brake, steering and lift, and tests that they are fully closed by peak braking.
