extends RefCounted

const Timing := preload("res://src/race/lap_timing.gd")

const POINTS_PER_PLACE_GAINED := 7.5
const MAX_GAIN_POINTS := 30.0
const MAX_FINISH_POINTS := 25.0
const MAX_PACE_POINTS := 20.0
const MAX_CONSISTENCY_POINTS := 15.0
const MAX_CLEAN_POINTS := 10.0
const PACE_GAP_LIMIT := 0.06
const LAP_VARIATION_LIMIT := 0.03

# The input order is the final classification, and starting places are one-based by car index.
static func select(order: Array, starts: Array, clocks: Array) -> int:
	var finishers: Array[Dictionary] = []
	var fastest := INF
	var most_laps := 0
	for place in range(order.size()):
		var car: int = order[place]
		if car < 0 or car >= clocks.size():
			continue
		var clock: Timing = clocks[car]
		if clock.finished_at < 0.0 or clock.projected or not clock.retired.is_empty():
			continue
		var driver := _lap_scores(clock)
		driver.car = car
		driver.start = starts[car] if car < starts.size() else 0
		driver.finish = place + 1
		driver.penalty = clock.penalty
		finishers.append(driver)
		fastest = minf(fastest, driver.best_lap)
		most_laps = maxi(most_laps, clock.lap_times.size())

	var winner := -1
	var best_score := -INF
	var pace_samples := 1.0 if most_laps <= 1 else 2.0
	for driver in finishers:
		var gain := minf(MAX_GAIN_POINTS, POINTS_PER_PLACE_GAINED * _places_gained(driver, finishers))
		var finish := MAX_FINISH_POINTS * (1.0 - float(driver.finish - 1) / maxi(1, order.size() - 1))
		var pace := 0.0
		if is_finite(driver.best_lap):
			var gap := float(driver.best_lap) / fastest - 1.0
			var confidence := minf(1.0, float(driver.pace_laps) / pace_samples)
			pace = MAX_PACE_POINTS * confidence * (1.0 - clampf(gap / PACE_GAP_LIMIT, 0.0, 1.0))
		var score := gain + finish + pace + float(driver.consistency) + float(driver.clean) - float(driver.penalty)
		# The first driver at a given score already has the better classification.
		if winner < 0 or (score > best_score and not is_equal_approx(score, best_score)):
			winner = driver.car
			best_score = score
	return winner

# Net places gained against other actual finishers. Retirements and projections can't gift gains.
static func _places_gained(driver: Dictionary, finishers: Array[Dictionary]) -> int:
	if driver.start <= 0:
		return 0
	var gained := 0
	for other in finishers:
		if other.start <= 0:
			continue
		if driver.start > other.start and driver.finish < other.finish:
			gained += 1
		elif driver.start < other.start and driver.finish > other.finish:
			gained -= 1
	return maxi(0, gained)

static func _lap_scores(clock: Timing) -> Dictionary:
	var clean_laps := 0
	var pace_laps := 0
	var best_lap := INF
	var mean := 0.0
	var squared_deviation := 0.0
	for i in range(mini(clock.lap_times.size(), clock.lap_clean.size())):
		var time := clock.lap_times[i]
		if not clock.lap_clean[i] or time <= 0.0 or not is_finite(time):
			continue
		clean_laps += 1
		# Pit lanes straddle the timing line, so the entry lap and the next lap include pit driving.
		if clock.pit_entry_laps.has(i + 1) or clock.pit_entry_laps.has(i):
			continue
		pace_laps += 1
		best_lap = minf(best_lap, time)
		var delta := time - mean
		mean += delta / pace_laps
		squared_deviation += delta * (time - mean)
	var consistency := 0.0
	if pace_laps >= 2:
		var variation := sqrt(maxf(0.0, squared_deviation) / pace_laps) / mean
		var confidence := minf(1.0, (pace_laps - 1) / 2.0)
		consistency = MAX_CONSISTENCY_POINTS * confidence * (1.0 - clampf(variation / LAP_VARIATION_LIMIT, 0.0, 1.0))
	var clean_share := float(clean_laps) / maxi(1, clock.lap_times.size())
	var clean := MAX_CLEAN_POINTS * clampf(clean_share - 0.1 * clock.strikes - 0.25 * clock.recoveries, 0.0, 1.0)
	return {"best_lap": best_lap, "pace_laps": pace_laps, "consistency": consistency, "clean": clean}
