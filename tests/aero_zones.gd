extends SceneTree

# Active aero zones on every circuit (Phase 2A of docs/HYBRID_POWER_UNIT_PLAN.md): each circuit
# has at least one zone where the flaps may open; every zone is long enough to use, can be taken
# flat out with Straight Mode's reduced grip, and ends before the braking point. Prints each
# circuit's zones for review against the real ones.
# Optional circuit ids after "--" check only those circuits.
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Car := preload("res://src/car/car.gd")
const Profile := preload("res://src/data/driver_profile.gd")
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	var circuits: Array = Profile.CIRCUITS.keys()
	if not OS.get_cmdline_user_args().is_empty(): circuits = Array(OS.get_cmdline_user_args())
	race = preload("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist = false
	race.profile.options = Profile.DEFAULTS.duplicate()
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	race.profile.options.grid_size = 2
	race.apply_options()
	race.set_weather(false)
	for id in circuits:
		race.select_circuit(id,false)
		await physics_frame
		zones(id)
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func zones(id: String) -> void:
	var track := race.track
	var list := track.aero_zone_list()
	var shown := PackedStringArray()
	var total := 0.0
	var shortest := INF
	for zone in list:
		shown.append("%d-%d m" % [roundi(zone.x),roundi(zone.y)])
		total += zone.y-zone.x
		shortest = minf(shortest,zone.y-zone.x)
	print("%s: %d zones, %.0f m of %.0f m (%.0f%%): %s" % [id,list.size(),total,track.length_m,total/track.length_m*100.0,", ".join(shown)])
	check(not list.is_empty(),"%s has at least one active aero zone" % id)
	check(list.is_empty() or shortest>=Track.AERO_ZONE_MIN-Track.STEP,"%s zones are each at least %d m long" % [id,roundi(Track.AERO_ZONE_MIN)])
	# Every zone station: flat out at the top speed with Straight Mode's grip, and no braking
	# within the gap after it.
	var plan := track.speed_plan(1.0,1.0)
	var n := plan.size()
	var gap := ceili(Track.AERO_ZONE_BRAKE_GAP/Track.STEP)
	var too_tight := 0
	var near_braking := 0
	for i in range(n):
		if track.aero_zones[i]!=1: continue
		var v := track.top_at(i)
		var grip := Track.CAR_LATERAL+Track.CAR_LATERAL_AERO*track.downforce_scale*Car.STRAIGHT_DOWNFORCE*track.air_density*v*v
		if v*v*absf(track.line_curvature[i])>grip*Track.AERO_ZONE_GRIP: too_tight += 1
		for k in range(gap+1):
			var j := (i+k)%n
			if plan[(j+1)%n]<plan[j]-Track.AERO_ZONE_BRAKING:
				near_braking += 1
				break
	check(too_tight==0,"%s zones only cover bends taken flat out in Straight Mode" % id)
	check(near_braking==0,"%s zones end at least %d m before a braking point" % [id,roundi(Track.AERO_ZONE_BRAKE_GAP)])
	if not list.is_empty():
		var middle := (list[0].x+list[0].y)*0.5
		check(track.aero_zone_at(middle) and not track.aero_zone_at(list[0].x-Track.STEP*2.0),"%s aero_zone_at follows the zone list" % id)
