extends SceneTree

# Deployment maps (Phase 5 of docs/HYBRID_POWER_UNIT_PLAN.md), on every circuit: the maps build
# quickly at session load; each mode's planning lap ends with its change in the store; the modes
# are ordered by pace (Qualifying fastest, Harvest slowest); deployment goes where the car is slow
# and clipping to the ends of straights; and every circuit has at least one Manual Override
# detection point before a long straight. Optional circuit ids after "--" run only those.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
# Most milliseconds the maps may take to build on the test machine.
const MOST_BUILD_MS := 1500
var failures := 0

func _initialize() -> void:
	go.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func go() -> void:
	var circuits: Array = Profile.CIRCUITS.keys()
	if not OS.get_cmdline_user_args().is_empty(): circuits = Array(OS.get_cmdline_user_args())
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	var window := PowerUnit.STORE_WINDOW
	var slowest_build := 0
	for id in circuits:
		race.select_circuit(id,false)
		var track: Track = race.track
		# Hybrids race the 2026 chassis, which the maps are planned for.
		track.set_chassis(true)
		track.build_aero_zones()
		var started := Time.get_ticks_msec()
		track.build_ers_maps()
		var took := Time.get_ticks_msec()-started
		slowest_build = maxi(slowest_build,took)
		var ends := []
		for mode in range(4): ends.append(track.ers_lap_change(mode))
		print("== %s  built in %d ms  laps: harvest %.2f s, balanced %.2f s, push %.2f s, qualifying %.2f s  store change: %+.2f %+.2f %+.2f %+.2f MJ  override at %s" % [id,took,track.ers_lap[0],track.ers_lap[1],track.ers_lap[2],track.ers_lap[3],ends[0]/1e6,ends[1]/1e6,ends[2]/1e6,ends[3]/1e6,str(track.override_points)])
		# A race plan that keeps over 1 MJ for the main straight starts below that reserve: its lap
		# first fills the store, and it gives up lap time for top speed, so its modes' laps are not in
		# order of energy spent.
		var saving: bool = track.energy_plan.race[2]>1.0
		if saving: check(ends[PowerUnit.Mode.BALANCED]>-window*0.02,"%s a Balanced lap keeps its reserve" % id)
		else: check(absf(ends[PowerUnit.Mode.BALANCED])<window*0.02,"%s a Balanced lap ends level" % id)
		check(ends[PowerUnit.Mode.HARVEST]>window*0.1,"%s a Harvest lap ends fuller" % id)
		if saving: check(ends[PowerUnit.Mode.PUSH]<ends[PowerUnit.Mode.BALANCED],"%s a Push lap ends emptier than a Balanced one" % id)
		else: check(ends[PowerUnit.Mode.PUSH]<-window*0.1,"%s a Push lap ends emptier" % id)
		# Where braking puts back more than the straights can use, a lap cannot empty the store: then
		# Qualifying must spend about what a lap deploying at every chance does.
		var unit := PowerUnit.new()
		unit.configure(true)
		var unused := PackedFloat32Array()
		unused.resize(track.ers_value.size())
		var entry := track.ers_entry
		var most := track.ers_run(1e-12,window,unit,unused,unused,true).y-window
		track.ers_entry = entry
		print("  deploying at every chance from a full store: %+.2f MJ" % [most/1e6])
		# With an ease speed it stops spending above that speed, so energy is left over.
		if track.energy_plan.qualifying[1]>0.0: check(ends[PowerUnit.Mode.QUALIFYING]<-window*0.1,"%s a Qualifying lap ends emptier" % id)
		else: check(ends[PowerUnit.Mode.QUALIFYING]<-window*0.9 or ends[PowerUnit.Mode.QUALIFYING]<most+window*0.05,"%s a Qualifying lap nearly empties a full store, or spends as much as it can" % id)
		if saving: check(track.ers_lap[3]<minf(track.ers_lap[0],minf(track.ers_lap[1],track.ers_lap[2])),"%s Qualifying is the fastest mode" % id)
		else: check(track.ers_lap[3]<track.ers_lap[2] and track.ers_lap[2]<track.ers_lap[1] and track.ers_lap[1]<track.ers_lap[0],"%s Qualifying is the fastest mode and Harvest the slowest" % id)
		check(not track.override_points.is_empty(),"%s has a Manual Override detection point" % id)
	print("slowest map build %d ms" % slowest_build)
	check(slowest_build<=MOST_BUILD_MS,"the maps build within %d ms" % MOST_BUILD_MS)
	print("FAILURES ",failures)
	quit(1 if failures else 0)
