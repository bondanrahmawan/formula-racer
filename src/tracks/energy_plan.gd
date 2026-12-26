extends RefCounted

# How each circuit's deployment maps (track.gd build_ers_maps) treat its main straight, set so the
# hybrid's top speed there matches the FIA's 2026 "maximum speeds" sheets. The plan that gives the
# quickest lap spends the store out of slow corners and reaches the end of the straight empty.
#
# Each entry holds two maps' values, "qualifying" (Qualifying mode) and "race" (the other modes):
# - priority: how many times its own worth a joule on the main straight counts for. Above 1 the
#   car saves energy for that straight, which costs a little lap time.
# - reserve: the MJ the rest of the lap leaves in the store for the main straight.
# - ease: the speed in km/h above which the plan spends nothing and charges the store instead, on
#   every straight; 0 for no such speed. A rival also ends Override there (race.gd rival_energy).
# Qualifying's plan starts from the speeds of the race plan, so a new "race" value also moves the
# top speed of a solo lap, and Qualifying's ease compares with the race plan's speeds.
# "clip" is the power in watts of the hard super-clipping at the start of a lap's allowance
# ("clip_seconds" a lap, car.gd CLIP_FAST_SECONDS if not given); it falls back to car.gd
# CLIP_POWER after that.
const NEUTRAL := {"qualifying":[1.0,0.0,0.0],"race":[1.0,0.0,0.0],"clip":350000.0}
const CIRCUITS := {
	"abu_dhabi":{"qualifying":[0.4,0.0,0.0],"race":[1.0,0.0,0.0],"clip":350000.0},
	"austin":{"qualifying":[3.0,0.0,2.0],"race":[4.0,0.0,2.5],"clip":350000.0},
	"bahrain":{"qualifying":[1.5,0.0,1.0],"race":[1.5,0.0,1.0],"clip":350000.0},
	"baku":{"qualifying":[0.4,320.0,0.0],"race":[4.0,0.0,2.5],"clip":350000.0},
	"barcelona":{"qualifying":[2.5,0.0,1.7],"race":[10.0,0.0,3.5],"clip":350000.0},
	"hungaroring":{"qualifying":[10.0,0.0,3.3],"race":[10.0,0.0,3.5],"clip":350000.0},
	"imola":{"qualifying":[1.5,0.0,1.0],"race":[1.5,0.0,1.0],"clip":350000.0},
	"interlagos":{"qualifying":[0.5,280.0,0.0],"race":[10.0,0.0,3.5],"clip":350000.0,"clip_seconds":12.0},
	"jeddah":{"qualifying":[1.5,0.0,1.0],"race":[1.5,0.0,1.0],"clip":350000.0},
	"las_vegas":{"qualifying":[0.6,315.0,0.0],"race":[0.6,315.0,0.0],"clip":350000.0},
	"melbourne":{"qualifying":[0.6,275.0,0.0],"race":[0.5,285.0,0.0],"clip":350000.0},
	"mexico":{"qualifying":[1.3,0.0,0.7],"race":[1.5,0.0,1.0],"clip":350000.0},
	"miami":{"qualifying":[0.6,0.0,0.0],"race":[0.5,320.0,0.0],"clip":350000.0},
	"monaco":{"qualifying":[0.5,231.0,0.0],"race":[0.5,235.0,0.0],"clip":350000.0},
	"montreal":{"qualifying":[1.7,0.0,1.2],"race":[3.0,0.0,2.0],"clip":350000.0},
	"monza":{"qualifying":[1.5,0.0,1.0],"race":[0.8,0.0,0.0],"clip":350000.0},
	"portimao":{"qualifying":[1.5,0.0,1.0],"race":[1.5,0.0,1.0],"clip":350000.0},
	"sepang":{"qualifying":[1.5,0.0,1.0],"race":[1.5,0.0,1.0],"clip":350000.0},
	"shanghai":{"qualifying":[0.6,0.0,0.0],"race":[4.0,0.0,2.5],"clip":350000.0},
	"silverstone":{"qualifying":[1.5,0.0,1.0],"race":[10.0,0.0,3.5],"clip":350000.0},
	"singapore":{"qualifying":[1.0,0.0,0.0],"race":[1.5,0.0,1.0],"clip":350000.0},
	"spa":{"qualifying":[0.6,307.0,0.0],"race":[1.5,0.0,0.8],"clip":350000.0},
	"spielberg":{"qualifying":[2.0,0.0,1.5],"race":[4.0,0.0,2.5],"clip":350000.0},
	"suzuka":{"qualifying":[3.0,0.0,2.0],"race":[4.0,0.0,2.5],"clip":350000.0},
	"zandvoort":{"qualifying":[4.0,0.0,2.5],"race":[10.0,0.0,3.5],"clip":350000.0},
}

static func of(circuit: String) -> Dictionary:
	return CIRCUITS.get(circuit,NEUTRAL)
