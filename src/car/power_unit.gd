extends RefCounted

# A 2026-style hybrid power unit: a turbo engine (ICE) and a motor-generator on the crankshaft
# (MGU-K), with no exhaust generator (no MGU-H), feeding a small energy store. The real figures
# are scaled to this car, then the engine and the energy were raised (Phase 6) so a hybrid lap is
# within 3% of the engine-only car's on every circuit: on the real figures it was up to 5.4%
# slower, as the real 2026 cars are expected to be. Peak power is 375 kW (44% electric) against
# the engine-only car's 315 kW; the store and harvest allowance hold about 1.5 times the real
# number of seconds at full MGU-K power. See docs/HYBRID_POWER_UNIT_PLAN.md for the real values and the scaling.
#
# The MGU-K works at the crankshaft: positive torque drives the car (deployment), negative
# torque brakes it and charges the store (harvest). Energy is in joules, power in watts,
# torque in newton-metres, speeds in m/s and shaft speeds in rad/s. This is plain arithmetic
# with no nodes, so every car can carry one at no rendering or physics cost.

# Peak power of the engine and of the MGU-K, and the MGU-K's most torque at the crankshaft.
const ICE_POWER := 210000.0
const K_POWER := 165000.0
const K_TORQUE := 250.0
# Efficiency of the MGU-K and of the store, each way: a joule harvested and deployed again
# returns about 0.81 J.
const K_EFFICIENCY := 0.95
const STORE_EFFICIENCY := 0.95
# Usable energy window of the store (real 2026: about 4 MJ at 350 kW, about 11.5 s of full power;
# here 17 s).
const STORE_WINDOW := 2.8e6
# Most energy the store may take in one lap, per REFERENCE_LAP_M metres of lap (real 2026: about
# 8.5 MJ at 350 kW, about 24 s of full power; here 36 s). Very short and very long laps are capped.
const HARVEST_PER_REFERENCE_LAP := 6.0e6
const REFERENCE_LAP_M := 5000.0
const LAP_SCALE_RANGE := Vector2(0.6,1.5)
# Deployment tapers with road speed: full MGU-K power up to TAPER_FULL, falling linearly to none
# at TAPER_ZERO (real 2026: about 290 and 355 km/h, scaled by this car's top speed, 248 of 340
# km/h). Manual Override keeps full power up to OVERRIDE_FULL instead (real: about 337 km/h).
const TAPER_FULL := 212.0/3.6
const TAPER_ZERO := 259.0/3.6
const OVERRIDE_FULL := 246.0/3.6
# Extra energy the store may take in a lap with Manual Override (real: about 0.5 MJ).
const OVERRIDE_HARVEST := 0.25e6
# Fuel: the engine turns ICE_EFFICIENCY of the fuel's energy (FUEL_HEAT joules a kilogram, the
# lower heating value) into work, so each kilogram gives FUEL_ENERGY joules at the crankshaft.
const ICE_EFFICIENCY := 0.50
const FUEL_HEAT := 43.0e6
const FUEL_ENERGY := ICE_EFFICIENCY*FUEL_HEAT
# Below this crankshaft speed (about 500 rpm) the MGU-K cannot harvest.
const HARVEST_MIN_OMEGA := 50.0

# Deployment modes, each with its own deployment map (track.gd build_ers_maps): Harvest ends a lap
# fuller, Balanced level, Push emptier (down to a floor), and Qualifying empties the store in one
# flying lap.
enum Mode { HARVEST, BALANCED, PUSH, QUALIFYING }

# Energy in the store, from 0 to STORE_WINDOW.
var stored := STORE_WINDOW
# Energy the store has taken this lap, and the mechanical energy deployed this lap.
var harvested_lap := 0.0
var deployed_lap := 0.0
# Most energy the store may take this lap, set from the lap length.
var harvest_cap := HARVEST_PER_REFERENCE_LAP
# Energy in the store when the car last crossed the line: the maps plan the lap from it.
var lap_start := STORE_WINDOW
var mode := Mode.BALANCED
# Boost: full deployment on demand, ignoring the map, until released or the store is empty.
# Override: Manual Override armed, from a detection point to the end of the straight after it
# (which may cross the line); override_used: armed at some point this lap, which gives the
# lap its extra harvest allowance.
var boost := false
var override_armed := false
var override_used := false
# Mechanical power of the latest MGU-K call: positive deploying, negative harvesting.
var power := 0.0

# Sets the lap's harvest allowance from the lap length in metres.
func configure(lap_length_m: float) -> void:
	harvest_cap = HARVEST_PER_REFERENCE_LAP*clampf(lap_length_m/REFERENCE_LAP_M,LAP_SCALE_RANGE.x,LAP_SCALE_RANGE.y)

# A new session: the store full or empty, the lap's counters clear, Balanced mode.
func reset(full := true) -> void:
	stored = STORE_WINDOW if full else 0.0
	mode = Mode.BALANCED
	boost = false
	override_armed = false
	override_used = false
	power = 0.0
	new_lap()

# The car crossed the line: the lap's counters and its Override allowance start again. An armed
# Override runs on to the end of its straight.
func new_lap() -> void:
	harvested_lap = 0.0
	deployed_lap = 0.0
	lap_start = stored
	override_used = override_armed

# Arms or ends Manual Override.
func set_override(on: bool) -> void:
	override_armed = on
	if on: override_used = true

# Share of MGU-K power the regulations allow at a road speed.
func taper(speed: float) -> float:
	var full := OVERRIDE_FULL if override_armed else TAPER_FULL
	if speed<=full: return 1.0
	return clampf((TAPER_ZERO-speed)/(TAPER_ZERO-full),0.0,1.0)

# Energy the store may still take this lap.
func harvest_room() -> float:
	var cap := harvest_cap+(OVERRIDE_HARVEST if override_used else 0.0)
	return maxf(0.0,minf(STORE_WINDOW-stored,cap-harvested_lap))

# Most driving torque at the crankshaft now, before the store's energy runs out.
func deploy_limit(crank_omega: float, speed: float) -> float:
	if stored<=0.0: return 0.0
	return minf(K_TORQUE,K_POWER*taper(speed)/maxf(crank_omega,1.0))

# Most braking torque at the crankshaft now, before the store's room runs out.
func harvest_limit(crank_omega: float) -> float:
	if crank_omega<HARVEST_MIN_OMEGA or harvest_room()<=0.0: return 0.0
	return minf(K_TORQUE,K_POWER/crank_omega)

# Runs the MGU-K for dt seconds. request is the torque wanted at the crankshaft: positive to
# drive, negative to brake and harvest. Returns the torque delivered, which never exceeds the
# request, the power, the torque, the taper, the store's energy or this lap's harvest room.
func run(request: float, crank_omega: float, speed: float, dt: float) -> float:
	power = 0.0
	if dt<=0.0 or request==0.0: return 0.0
	var omega := absf(crank_omega)
	var torque := 0.0
	if request>0.0:
		torque = minf(request,deploy_limit(omega,speed))
		var drawn := torque*omega*dt/(K_EFFICIENCY*STORE_EFFICIENCY)
		if drawn>stored:
			torque *= stored/drawn
			drawn = stored
		stored -= drawn
		deployed_lap += torque*omega*dt
		power = torque*omega
		return torque
	torque = minf(-request,harvest_limit(omega))
	var gained := torque*omega*dt*K_EFFICIENCY*STORE_EFFICIENCY
	var room := harvest_room()
	if gained>room:
		torque *= room/gained
		gained = room
	stored += gained
	harvested_lap += gained
	power = -torque*omega
	return -torque

# Share of the usable window in the store, 0 to 1.
func charge() -> float:
	return stored/STORE_WINDOW

func state() -> Dictionary:
	return {"stored":stored,"harvested":harvested_lap,"deployed":deployed_lap,"lap_start":lap_start,"mode":mode,"boost":boost,"override":override_armed,"override_used":override_used,"power":power}

func apply_state(values: Dictionary) -> void:
	stored = clampf(float(values.get("stored",stored)),0.0,STORE_WINDOW)
	harvested_lap = maxf(0.0,float(values.get("harvested",harvested_lap)))
	deployed_lap = maxf(0.0,float(values.get("deployed",deployed_lap)))
	mode = clampi(int(values.get("mode",mode)),0,Mode.size()-1) as Mode
	boost = bool(values.get("boost",boost))
	override_armed = bool(values.get("override",override_armed))
	override_used = bool(values.get("override_used",override_used))
	lap_start = clampf(float(values.get("lap_start",lap_start)),0.0,STORE_WINDOW)
	power = float(values.get("power",power))
