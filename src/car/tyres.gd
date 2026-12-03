extends RefCounted

enum { SOFT, HARD }
const NAMES: Array[String] = ["Soft","Hard"]
const GRIP: Array[float] = [1.0,0.96]
const WEAR: Array[float] = [1.0,0.50]
const COLOURS := [Color("#ed3649"),Color("#e9e6d9")]
# Observed soft wear on a clean lap. Stint estimates end where the grip drop steepens.
const CLEAN_LAP_WEAR := 0.17
const CLIFF := 0.70

static func estimated_laps(compound: int) -> int:
	return roundi(CLIFF/(CLEAN_LAP_WEAR*WEAR[compound]))

static func description(compound: int) -> String:
	return "%s · %s · about %d laps" % [NAMES[compound],"more grip" if compound==SOFT else "longer life",estimated_laps(compound)]
