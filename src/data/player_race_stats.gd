extends RefCounted


static func lifetime(totals: Dictionary) -> Dictionary:
	var recorded: int = totals.get("recorded",0)
	var dnf: int = totals.get("dnf",0)
	var wins: int = totals.get("wins",0)
	var podiums: int = totals.get("podiums",0)
	return {"recorded":recorded,"dnf":dnf,"wins":wins,"podiums":podiums,
		"best_finish":totals.get("best_finish",0),"win_pct":_mean(100.0*wins,recorded),
		"podium_pct":_mean(100.0*podiums,recorded),"dnf_pct":_mean(100.0*dnf,recorded),
		"finish_pct":_mean(100.0*(recorded-dnf),recorded)}


# History is already ordered by committed race sequence, newest first.
static func recent(history: Array[Dictionary], circuit := "") -> Dictionary:
	var grid_sum := 0
	var finish_sum := 0
	var gains := 0
	var stops := 0
	var penalty_seconds := 0.0
	var classified := 0
	var form: Array[Dictionary] = []
	var breakdowns := {"difficulty":{},"team":{},"power_unit":{},"conditions":{}}
	for row in history:
		if not circuit.is_empty() and row.circuit!=circuit: continue
		var finish: Variant = row.finish_position
		var gain: Variant = positions_gained(row)
		if finish!=null:
			classified += 1
			finish_sum += finish
			gains += gain
		grid_sum += row.grid_position
		stops += row.pit_stops
		penalty_seconds += row.penalty_seconds
		form.append({"id":row.id,"circuit":row.circuit,"timestamp":row.timestamp,
			"grid_position":row.grid_position,"finish_position":finish,"positions_gained":gain})
		_count_bucket(breakdowns.difficulty,row.difficulty,finish)
		_count_bucket(breakdowns.team,row.team,finish)
		_count_bucket(breakdowns.power_unit,row.power_unit,finish)
		_count_bucket(breakdowns.conditions,conditions(row),finish)
	for groups: Dictionary in breakdowns.values():
		for bucket: Dictionary in groups.values():
			bucket["mean_finish"] = _mean(bucket.finish_sum,bucket.samples-bucket.dnf)
			bucket.erase("finish_sum")
	var samples := form.size()
	return {"samples":samples,"classified":classified,"mean_grid":_mean(grid_sum,samples),
		"mean_finish":_mean(finish_sum,classified),"net_positions_gained":gains if classified>0 else null,
		"mean_stops":_mean(stops,samples),"total_penalty_seconds":penalty_seconds,
		"breakdowns":breakdowns,"form":form}


static func conditions(row: Dictionary) -> String:
	return "%s → %s" % ["Wet" if row.wet_start else "Dry","Wet" if row.wet_end else "Dry"]


static func positions_gained(row: Dictionary) -> Variant:
	var finish: Variant = row.get("finish_position")
	return row.grid_position-finish if finish!=null else null


static func individual(row: Dictionary) -> Dictionary:
	var lap_times: PackedFloat32Array = row.get("lap_times",PackedFloat32Array())
	var lap_valid: Array = row.get("lap_valid",[])
	var lap_sectors: Array = row.get("lap_sectors",[])
	var best_sectors := [null,null,null]
	var clean_laps := 0
	var mean := 0.0
	var squared_deltas := 0.0
	for i in range(lap_times.size()):
		if not lap_valid[i]: continue
		clean_laps += 1
		# Welford's algorithm accumulates the population variance in one pass.
		var delta := lap_times[i]-mean
		mean += delta/clean_laps
		squared_deltas += delta*(lap_times[i]-mean)
		if i>=lap_sectors.size(): continue
		var sectors: PackedFloat32Array = lap_sectors[i]
		for sector in range(3):
			var split := sectors[sector]
			if split>0.0 and (best_sectors[sector]==null or split<best_sectors[sector]):
				best_sectors[sector] = split
	var ideal: Variant = null
	if not best_sectors.has(null): ideal = best_sectors[0]+best_sectors[1]+best_sectors[2]
	return {"positions_gained":positions_gained(row),"clean_laps":clean_laps,
		"consistency_seconds":sqrt(squared_deltas/clean_laps) if clean_laps>=2 else null,
		"best_sectors":best_sectors,"ideal_lap_seconds":ideal}


static func _mean(sum: float, count: int) -> Variant:
	return sum/count if count>0 else null


static func _count_bucket(groups: Dictionary, key: Variant, finish: Variant) -> void:
	if not groups.has(key): groups[key] = {"samples":0,"wins":0,"podiums":0,"dnf":0,"finish_sum":0}
	var bucket: Dictionary = groups[key]
	bucket.samples += 1
	if finish==null:
		bucket.dnf += 1
		return
	bucket.finish_sum += finish
	if finish==1: bucket.wins += 1
	if finish<=3: bucket.podiums += 1
