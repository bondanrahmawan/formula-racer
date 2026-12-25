extends RefCounted

# A car's setup for a circuit: wing level, gearing and brake balance, kept as a dictionary
# {"wing": int, "gearing": int, "brake": float} in the driver's profile.
# Wing level BASE_WING, Medium gearing and BASE_BALANCE are the car whose limits the speed
# plan (track.gd) was measured on; every other setup scales those limits.

# Wing level 1 (least) to WINGS (most). Each level above BASE_WING adds DOWNFORCE_STEP of the
# base car's downforce and DRAG_STEP of its air drag; each level below takes them away. Level 1
# is a low-drag circuit like Monza, level 9 a street circuit like Monaco: about 0.61 times the
# downforce and 0.75 times the drag of level 9.
const WINGS := 9
const BASE_WING := 5
const DOWNFORCE_STEP := 0.06
const DRAG_STEP := 0.035
# Gearing: every gear ratio scaled by GEARING_SCALE. Long gears let the car run on to a higher
# speed before the rev limiter, in a slipstream or in thin air, but the engine sits lower in
# its range: measured on the car, 15 to 55 m/s takes 1.8% longer (GEARING_PULL is the plan's
# share of drive left). Shorter gears than Standard were measured too: they were slower
# everywhere on this car, so they are not offered.
enum { STANDARD, LONG }
const GEARING_NAMES := ["Standard","Long"]
const GEARING_SCALE := [1.0,0.94]
const GEARING_PULL := [1.0,0.982]
# Brake balance: the front axle's share of the brake torque. With ABS, the brakes stop the car
# soonest at 52 to 56% front: further forward the front wheels reach the ABS first. Further
# back the rears lock first, which can spin a car without ABS. The circuits' usual setups use
# USUAL_BALANCE.
const BALANCES := [0.52,0.54,0.56,0.58,0.60,0.62,0.64,0.66,0.68]
const BASE_BALANCE := 0.60
const USUAL_BALANCE := 0.56

# The wing levels and gearing whose top speeds, with the circuit's energy plan (energy_plan.gd), come
# closest to the FIA's 2026 sheets; without a sheet, the ones the speed plan found quickest.
# The garage reads these values without loading a track.
const CIRCUIT_WINGS := {
	"monza":1,"spa":2,"suzuka":5,"imola":1,"interlagos":1,"silverstone":1,
	"monaco":9,"zandvoort":1,"mexico":1,"bahrain":5,"jeddah":1,"spielberg":1,
	"austin":4,"hungaroring":1,"barcelona":5,"montreal":1,"melbourne":1,"las_vegas":8,
	"baku":5,"singapore":5,"abu_dhabi":1,"shanghai":1,"portimao":9,"sepang":8,"miami":1,
}
const CIRCUIT_GEARS := {"mexico":LONG}

static func make(wing: int, gearing := STANDARD, brake := BASE_BALANCE) -> Dictionary:
	return {"wing":wing,"gearing":gearing,"brake":brake}

static func base() -> Dictionary:
	return make(BASE_WING)

static func circuit_default(circuit: String) -> Dictionary:
	return make(CIRCUIT_WINGS.get(circuit,BASE_WING),CIRCUIT_GEARS.get(circuit,STANDARD),USUAL_BALANCE)

# A setup read from a save file, or fallback when it is not a valid one.
static func checked(value: Variant, fallback: Dictionary) -> Dictionary:
	if not value is Dictionary: return fallback.duplicate()
	var wing: Variant = value.get("wing")
	var gearing: Variant = value.get("gearing")
	var brake: Variant = value.get("brake")
	if not (wing is int and wing>=1 and wing<=WINGS): return fallback.duplicate()
	if not (gearing is int and gearing>=STANDARD and gearing<=LONG): return fallback.duplicate()
	if not ((brake is float or brake is int) and is_finite(float(brake))): return fallback.duplicate()
	var nearest: float = BALANCES[0]
	for b: float in BALANCES:
		if absf(b-float(brake))<absf(nearest-float(brake)): nearest = b
	return make(wing,gearing,nearest)

# Downforce and air drag as shares of the base car's.
static func downforce(setup: Dictionary) -> float:
	return 1.0+DOWNFORCE_STEP*(int(setup.wing)-BASE_WING)

static func drag(setup: Dictionary) -> float:
	return 1.0+DRAG_STEP*(int(setup.wing)-BASE_WING)

static func gear_scale(setup: Dictionary) -> float:
	return GEARING_SCALE[int(setup.gearing)]

static func pull(setup: Dictionary) -> float:
	return GEARING_PULL[int(setup.gearing)]

static func describe(setup: Dictionary) -> String:
	return "Wing %d  ·  %s gears  ·  brakes %d%% front" % [int(setup.wing),GEARING_NAMES[int(setup.gearing)],roundi(float(setup.brake)*100.0)]

# Share of the base car's braking the plan assumes at each brake balance: the base car's
# braking time over this balance's, averaged over stops from 68 and 30 m/s on the car. 52, 56,
# 64 and 68% were measured; the steps between are interpolated. Downforce barely changes the
# braking: at speed the brakes, not the tyres, limit it, so the plan's braking does not scale
# with the wing.
const BRAKE_KEEP := [1.016,1.016,1.016,1.008,1.0,0.98,0.96,0.94,0.918]

static func brake_keep(setup: Dictionary) -> float:
	var k := BALANCES.find(float(setup.brake))
	return BRAKE_KEEP[k] if k>=0 else 1.0
