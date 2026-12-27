extends SceneTree

# Pit lane traffic with the full field. Twenty-two cars, two to a box, are all called in on the
# same lap, so team-mates arrive together and the lane is full. Every car must make its stop and
# leave within a time limit, and no two cars may touch while either is in the pit lane.
# godot --headless --path . --quit-after 400000 -s tests/pit_lane_traffic.gd -- [circuit ...]
const Race := preload("res://src/race/race.gd")
const Track := preload("res://src/tracks/track.gd")
const Profile := preload("res://src/data/driver_profile.gd")
# Seconds a car may spend from pit entry to pit exit beyond driving the lane at the limit,
# waiting for its team-mate included, and seconds it may stand still on its way in or out.
const PIT_SPARE := 70.0
const STILL_LIMIT := 30.0
var race: Race
var circuits: Array = []
var index := -1
var failures := 0
var running := false
var called := false
var time_in_pit := PackedFloat32Array()
var worst_in_pit := PackedFloat32Array()
var still := PackedFloat32Array()
var worst_still := 0.0
var held := PackedFloat32Array()
var contacts := []
var barrier_hits := []
var stuck := {}
var wall_started := 0

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	circuits = OS.get_cmdline_user_args()
	if circuits.is_empty(): circuits = Profile.CIRCUITS.keys()
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = "user://pit_lane_traffic_disposable_%d.cfg" % Time.get_ticks_usec()
	race.profile.persist = false
	race.profile.options.grid_size = 22
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.music = 0.0
	root.add_child(race)
	race.rival_mistakes = false
	race.random_faults = false
	race.set_weather(false)
	race.start_rng.seed = 1
	physics_frame.connect(step)
	next_circuit()

func next_circuit() -> void:
	index += 1
	if index>=circuits.size():
		print("Pit lane traffic finished with %d failures" % failures)
		quit(1 if failures else 0)
		return
	var id: String = circuits[index]
	race.select_circuit(id,false)
	race.profile.options.laps = 4
	race.menu_command("watch_race")
	var track := race.track
	print("== %s: %d cars, pit lane %d m, boxes %.1f m apart" % [id,race.cars.size(),roundi(track.pit_length()),track.pit_box_at(1)-track.pit_box_at(0)])
	check(race.cars.size()==22,"%s 22 cars on the grid" % id)
	for k in range(race.cars.size()):
		var car := race.cars[k]
		if not car.struck.is_connected(on_struck): car.struck.connect(on_struck.bind(k))
	time_in_pit.resize(race.cars.size())
	time_in_pit.fill(0.0)
	worst_in_pit.resize(race.cars.size())
	worst_in_pit.fill(0.0)
	still.resize(race.cars.size())
	still.fill(0.0)
	held.resize(race.cars.size())
	held.fill(0.0)
	worst_still = 0.0
	contacts = []
	barrier_hits = []
	stuck = {}
	called = false
	running = true
	wall_started = Time.get_ticks_msec()

func on_struck(other: Node, closing: float, k: int) -> void:
	if not running or race.mode!="race": return
	var d := race.track.pit_approach(race.cars[k].s)
	if other is Race.Car:
		var j := race.cars.find(other)
		if race.pit_phase[k]==0 and race.pit_phase[j]==0: return
		if j<k and race.pit_phase[j]>0 and race.pit_phase[k]>0: return
		contacts.append("%s (phase %d) and %s (phase %d) at %.0f m into the lane, closing %.1f m/s" % [race.driver_name(k),race.pit_phase[k],race.driver_name(j),race.pit_phase[j],d,closing])
		if contacts.size()<=8: print("  contact %.1f s: %s | %s" % [race.elapsed,describe(k),describe(j)])
	elif other is StaticBody3D and race.pit_phase[k]>0:
		barrier_hits.append("%s (phase %d) at %.0f m into the lane" % [race.driver_name(k),race.pit_phase[k],d])
		if barrier_hits.size()<=4: print("  wall %.1f s: %s %s" % [race.elapsed,describe(k),other.name])

func describe(i: int) -> String:
	var car := race.cars[i]
	var heading := rad_to_deg(car.global_transform.basis.z.signed_angle_to(race.track.direction(car.s),Vector3.UP))
	return "%s phase %d d %.1f box %.0f out %.2f speed %.1f heading %.0f" % [race.driver_name(i),race.pit_phase[i],race.track.pit_approach(car.s),race.box_of(i),car.lane*race.track.pit_side,car.speed,heading]

func step() -> void:
	if not running or race.track==null or race.countdown>0: return
	var dt := 1.0/Engine.physics_ticks_per_second
	var n := race.cars.size()
	# Call every car in at once after the start, when the field has spread round the lap.
	if not called and race.elapsed>25.0:
		called = true
		for i in range(n):
			if race.clocks[i].out_of_race(): continue
			race.pit_called[i] = true
	var limit := race.track.pit_length()/Track.PIT_SPEED+PIT_SPARE
	for i in range(n):
		if race.pit_phase[i]>0:
			time_in_pit[i] += dt
			worst_in_pit[i] = maxf(worst_in_pit[i],time_in_pit[i])
			still[i] = still[i]+dt if race.pit_phase[i]!=2 and race.cars[i].speed<0.5 else 0.0
			if race.pit_phase[i]==2 and race.pit_timer[i]<0.0: held[i] = -race.pit_timer[i]
			worst_still = maxf(worst_still,still[i])
			if (time_in_pit[i]>limit or still[i]>STILL_LIMIT) and not stuck.has(i):
				var car := race.cars[i]
				stuck[i] = "%s phase %d at %.1f m into the lane (box at %.1f m), lane %.1f, speed %.1f m/s" % [race.driver_name(i),race.pit_phase[i],race.track.pit_approach(car.s),race.box_of(i),car.lane,car.speed]
				if stuck.size()==1:
					print("  stuck at %.1f s; cars in the pit lane:" % race.elapsed)
					for k in range(n):
						if race.pit_phase[k]>0: print("    ",describe(k)," input ",race.pit_input(k))
		else:
			time_in_pit[i] = 0.0
			still[i] = 0.0
	var done := called
	for i in range(n):
		if race.clocks[i].out_of_race(): continue
		if race.clocks[i].stops<1 or race.pit_phase[i]>0 or race.pit_called[i]: done = false
	var timed_out := race.elapsed>400.0
	if done or timed_out:
		finish(timed_out)

func finish(timed_out: bool) -> void:
	running = false
	var id: String = circuits[index]
	var missing := []
	for i in range(race.cars.size()):
		if race.clocks[i].out_of_race(): missing.append("%s out of the race" % race.driver_name(i))
		elif race.clocks[i].stops<1 or race.pit_phase[i]>0: missing.append("%s stops %d phase %d" % [race.driver_name(i),race.clocks[i].stops,race.pit_phase[i]])
	var longest := 0.0
	for t in worst_in_pit: longest = maxf(longest,t)
	var longest_hold := 0.0
	for t in held: longest_hold = maxf(longest_hold,t)
	print("  %.0f s of racing in %.0f s; longest time in the pit lane %.1f s (driving it at the limit %.1f s), longest standing still on the way %.1f s, longest held at the box for traffic %.1f s" % [race.elapsed,(Time.get_ticks_msec()-wall_started)/1000.0,longest,race.track.pit_length()/Track.PIT_SPEED,worst_still,longest_hold])
	check(not timed_out and missing.is_empty(),"%s every car makes its stop and leaves %s" % [id,str(missing.slice(0,4))])
	check(stuck.is_empty(),"%s no car stands still over %d s or stays in the pit lane over %d s %s" % [id,roundi(STILL_LIMIT),roundi(race.track.pit_length()/Track.PIT_SPEED+PIT_SPARE),str(stuck.values().slice(0,4))])
	check(contacts.is_empty(),"%s no cars touch in the pit lane (%d) %s" % [id,contacts.size(),str(contacts.slice(0,4))])
	check(barrier_hits.is_empty(),"%s no car in the pit lane hits a wall (%d) %s" % [id,barrier_hits.size(),str(barrier_hits.slice(0,4))])
	race.menu_command("home")
	next_circuit.call_deferred()
