extends RefCounted

const GATES := 20
var lap := 0
var next_gate := 0
var last_legal := 0.0
var lap_start := 0.0
var last_lap := 0.0
var session_best := 0.0
var finished_at := -1.0
var valid := true
var last_was_valid := true
var off_time := 0.0
var stalled := 0.0
var recoveries := 0
# Race penalties: seconds added to the finishing time, and times off the track.
var penalty := 0.0
var strikes := 0
var was_outside := false

func total_time() -> float:
	return finished_at+penalty if finished_at>=0 else -1.0

func advance(previous: float, current: float, line: float, length_m: float, time: float, dt: float) -> bool:
	var gate := line+next_gate*(length_m/GATES)
	if previous>=gate or current<gate or current<=previous:
		return false
	var crossing := time-dt+dt*(gate-previous)/(current-previous)
	next_gate += 1
	if (next_gate-1)%GATES!=0:
		return false
	if lap>0:
		last_lap = crossing-lap_start
		last_was_valid = valid
		if valid and (session_best<=0 or last_lap<session_best):
			session_best = last_lap
	lap += 1
	lap_start = crossing
	valid = true
	return true

func classified_distance(station: float, line: float, length_m: float) -> float:
	return minf(minf(station,last_legal),line+next_gate*length_m/GATES)
