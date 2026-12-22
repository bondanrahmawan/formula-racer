extends RefCounted

const GATES := 20
const RETIRE_REASONS := {"accident":"accident damage","suspension":"broken suspension","brakes":"brake failure","engine":"engine failure","ERS":"ERS failure","beached":"stuck in the gravel"}
var lap := 0
var next_gate := 0
var last_legal := 0.0
var lap_start := 0.0
var last_lap := 0.0
var session_best := 0.0
var finished_at := -1.0
# Whether finished_at was estimated from the car's pace rather than driven: the results were
# made final while it still ran.
var projected := false
var valid := true
var last_was_valid := true
var off_time := 0.0
# Metres driven since leaving the track.
var off_travel := 0.0
var stalled := 0.0
# Seconds stopped in a gravel trap; long enough and the car is stuck there.
var beached := 0.0
var recoveries := 0
# Race penalties: seconds added to the finishing time, and times off the track.
var penalty := 0.0
var strikes := 0
# Pit stops made in this race.
var stops := 0
# The highest forward speed in this session, in metres a second.
var top_speed := 0.0
# Why the car retired ("accident", "suspension", "engine"), empty while it runs, and when.
var retired := ""
var retired_at := -1.0
var was_outside := false
# Every completed lap's time, and whether it was clean.
var lap_times := PackedFloat32Array()
var lap_clean: Array[bool] = []
# The places in lap_times of laps a red flag cut short: they say nothing about the car's pace.
var cut_laps := PackedInt32Array()
# The best clean lap on a dry and on a wet road, for the championship's lap records; 0 for none.
var road_best: Array[float] = [0.0,0.0]
var lap_began_wet := false
var capture_lap_details := false
var lap_sectors: Array[PackedFloat32Array] = []
var pit_laps := PackedInt32Array()
# The lap on approach to the pit entry, before the pit lane crosses the timing line.
var pit_entry_laps := PackedInt32Array()
# Sectors end at these gates: about the first 35%, the next 35% and the last 30% of the lap.
var sector_splits := Vector2(0.35,0.70)
const SECTOR_GATES := [0,7,14]
# The current lap's sector times so far, the best clean time for each sector this session,
# the sectors of the session's best lap, and the sector finished at the last gate (-1 when
# none) with its difference from the best before it.
var sectors := PackedFloat32Array([0,0,0])
var best_sectors := PackedFloat32Array([0,0,0])
var best_lap_sectors := PackedFloat32Array([0,0,0])
var sector_done := -1
var sector_delta := NAN
var sector_mark := 0.0

func total_time() -> float:
	return finished_at+penalty if finished_at>=0 else -1.0

# Whether the car has stopped racing, finished or retired, and when; -1 while it races.
func out_of_race() -> bool:
	return finished_at>=0 or not retired.is_empty()

func left_at() -> float:
	return finished_at if finished_at>=0 else retired_at

func next_station(line: float,length_m: float) -> float:
	var local := next_gate%GATES
	var fraction: float
	if local<=7: fraction = sector_splits.x*local/7.0
	elif local<=14: fraction = lerpf(sector_splits.x,sector_splits.y,(local-7)/7.0)
	else: fraction = lerpf(sector_splits.y,1.0,(local-14)/6.0)
	return line+(floorf(float(next_gate)/GATES)+fraction)*length_m

func advance(previous: float, current: float, line: float, length_m: float, time: float, dt: float) -> bool:
	var gate := next_station(line,length_m)
	if previous>=gate or current<gate or current<=previous:
		return false
	var crossing := time-dt+dt*(gate-previous)/(current-previous)
	next_gate += 1
	var local := (next_gate-1)%GATES
	sector_done = -1
	sector_delta = NAN
	if lap>0 and SECTOR_GATES.has(local):
		var k := (SECTOR_GATES.find(local)+2)%3
		sectors[k] = crossing-sector_mark
		sector_mark = crossing
		sector_done = k
		if best_sectors[k]>0: sector_delta = sectors[k]-best_sectors[k]
		if valid and (best_sectors[k]<=0 or sectors[k]<best_sectors[k]): best_sectors[k] = sectors[k]
	if local!=0:
		return false
	if lap>0:
		last_lap = crossing-lap_start
		last_was_valid = valid
		lap_times.append(last_lap)
		lap_clean.append(valid)
		if capture_lap_details: lap_sectors.append(sectors.duplicate())
		if valid and (session_best<=0 or last_lap<session_best):
			session_best = last_lap
			best_lap_sectors = sectors.duplicate()
	lap += 1
	lap_start = crossing
	sector_mark = crossing
	sectors.fill(0.0)
	valid = true
	return true

# After a red flag the car restarts at the end of lap target, from station s on the grid. The
# rest of that lap counts as driven, and so does any lap between: the car keeps only the laps
# it was behind the car in front.
func restart_in_lap(target: int, s: float, time: float) -> void:
	while lap<target:
		if lap>0:
			cut_laps.append(lap_times.size())
			lap_times.append(maxf(0.001,time-lap_start))
			lap_clean.append(false)
			if capture_lap_details: lap_sectors.append(sectors.duplicate())
		lap += 1
		lap_start = time
		sector_mark = time
		sectors.fill(0.0)
	if lap>0 and not cut_laps.has(lap_times.size()): cut_laps.append(lap_times.size())
	next_gate = lap*GATES
	last_legal = s
	valid = false
	off_time = 0.0
	off_travel = 0.0
	stalled = 0.0
	beached = 0.0
	was_outside = false

# Call when advance() reports the line, with whether the road there is wet. A lap is wet when
# the road was at both its start and its end: one that caught only some rain counts as dry, so
# it cannot stand as a wet record that a properly wet lap could never reach.
func note_road(wet: bool) -> void:
	if lap>1 and last_was_valid:
		var road := int(lap_began_wet and wet)
		if road_best[road]<=0 or last_lap<road_best[road]: road_best[road] = last_lap
	lap_began_wet = wet

# Average speed over the completed laps, in metres a second; 0 before the first.
func average_speed(length_m: float) -> float:
	var driven := 0.0
	for t in lap_times: driven += t
	return lap_times.size()*length_m/driven if driven>0 else 0.0

# Only confirmed clean laps qualify for fastest lap.
func fastest_lap() -> float:
	var best := 0.0
	for i in range(mini(lap_times.size(),lap_clean.size())):
		if not lap_clean[i]: continue
		var t := lap_times[i]
		if t<=0.0: continue
		if best<=0 or t<best: best = t
	return best

# The sum of the best clean sectors: the lap this session's driving could make.
func ideal_lap() -> float:
	if best_sectors[0]<=0 or best_sectors[1]<=0 or best_sectors[2]<=0: return 0.0
	return best_sectors[0]+best_sectors[1]+best_sectors[2]

func classified_distance(station: float, line: float, length_m: float) -> float:
	return minf(minf(station,last_legal),next_station(line,length_m))
