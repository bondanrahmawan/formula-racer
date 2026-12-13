extends SceneTree

const Award := preload("res://src/race/driver_of_the_day.gd")
const Timing := preload("res://src/race/lap_timing.gd")
const GRID := [1, 2, 3, 4, 5, 6]
const FINISH := [0, 1, 2, 3, 4, 5]

var failures := 0

func _initialize() -> void:
	var clocks := fresh_field([100.0, 100.0, 100.0])
	check(Award.select([1, 2, 3, 4, 0, 5], [6, 1, 2, 3, 4, 5], clocks) == 1,
		"one place gained from the back row leaves a comparable race winner ahead")
	check(Award.select([2, 0, 3, 1, 4, 5], [6, 3, 1, 2, 4, 5], clocks) == 0,
		"the player can earn the award with a strong comeback")
	check(Award.select([2, 5, 3, 1, 4, 0], [5, 3, 1, 2, 4, 6], clocks) == 5,
		"an AI driver earns the same award on an equivalent comeback")

	for i in [2, 3, 4, 5]:
		set_laps(clocks[i], [80.0, 80.0, 80.0])
	clocks[2].projected = true
	clocks[3].retired = "engine"
	clocks[4].finished_at = -1.0
	clocks[5].projected = true
	check(Award.select(FINISH, [1, 6, 2, 3, 4, 5], clocks) == 0,
		"projected, retired and unfinished entries are ineligible and award no gain points")
	clocks[0].projected = true
	clocks[1].finished_at = -1.0
	check(Award.select(FINISH, GRID, clocks) == -1, "no eligible finish produces no award")

	clocks = fresh_field([120.0, 131.0, 135.0])
	set_laps(clocks[0], [104.0, 116.0, 104.0])
	set_laps(clocks[1], [90.0, 105.0, 105.0], [false, true, true])
	check(Award.select(FINISH, GRID, clocks) == 0, "an invalid flyer contributes no pace credit")

	clocks = fresh_field([102.2])
	set_laps(clocks[1], [100.0])
	check(Award.select(FINISH, GRID, clocks) == 1, "one-lap races award full pace credit")
	clocks = fresh_field([105.0, 110.0])
	set_laps(clocks[0], [100.0])
	set_laps(clocks[1], [101.1, 108.0])
	check(Award.select(FINISH, GRID, clocks) == 1, "sparse timing in a longer race earns reduced pace credit")

	clocks = fresh_field([100.0, 100.0, 100.0, 100.0, 100.0])
	set_laps(clocks[0], [100.0, 125.0, 118.0, 100.0, 100.0])
	check(Award.select(FINISH, GRID, clocks) == 1, "consistent pace outranks a more variable winner")
	clocks[0].pit_entry_laps.append(2)
	check(Award.select(FINISH, GRID, clocks) == 0, "the pit entry lap and outlap are excluded from consistency")
	clocks = fresh_field([120.0, 125.0, 131.0, 133.0, 140.0])
	set_laps(clocks[0], [100.0, 114.0, 100.0, 114.0, 100.0])
	set_laps(clocks[1], [90.0, 93.0, 104.0, 115.0, 104.0])
	clocks[1].pit_entry_laps.append(1)
	check(Award.select(FINISH, GRID, clocks) == 0, "the pit entry lap and outlap cannot set the pace benchmark")

	clocks = fresh_field([100.0, 100.0, 100.0])
	clocks[0].penalty = 5.0
	check(Award.select(FINISH, GRID, clocks) == 0, "an exact score tie follows the final classification")
	clocks[0].penalty = 10.0
	check(Award.select(FINISH, GRID, clocks) == 1, "time penalties reduce the award score")
	clocks[0].penalty = 0.0
	clocks[0].strikes = 3
	clocks[0].recoveries = 2
	check(Award.select(FINISH, GRID, clocks) == 1, "track-limit strikes and recoveries reduce clean-driving points")
	print("FAILURES ", failures)
	quit(1 if failures else 0)

func fresh_field(laps: Array) -> Array[Timing]:
	var clocks: Array[Timing] = []
	for i in range(GRID.size()):
		var clock := Timing.new()
		clock.finished_at = 400.0 + 6.0 * i
		set_laps(clock, laps)
		clocks.append(clock)
	return clocks

func set_laps(clock: Timing, laps: Array, clean: Array = []) -> void:
	clock.lap_times = PackedFloat32Array(laps)
	clock.lap_clean.resize(laps.size())
	if clean.is_empty():
		clock.lap_clean.fill(true)
	else:
		clock.lap_clean.assign(clean)

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ", description)
	else:
		push_error(description)
		failures += 1
