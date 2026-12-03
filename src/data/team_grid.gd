extends RefCounted

# Stable team IDs are stored in championship saves. Geometry values are artistic
# approximations: nose width, sidepod width and engine cover height in metres.
const NAMES := ["McLaren","Mercedes","Red Bull Racing","Ferrari","Williams","Racing Bulls","Aston Martin","Haas","Audi","Alpine","Cadillac"]
const BASE := ["#ff8000","#202424","#182746","#d41b32","#174ab4","#e3ebf4","#00665b","#ecebea","#30353a","#237fc4","#343538"]
const ACCENT := ["#181818","#00d2b8","#f5bc35","#f4eded","#59bcff","#3152c3","#ccfa41","#ca2132","#ff492f","#ef8ec3","#c7c9cb"]
const SHAPE := [
	Vector3(0.23,0.45,0.34), Vector3(0.18,0.42,0.36), Vector3(0.19,0.47,0.31),
	Vector3(0.25,0.44,0.32), Vector3(0.21,0.40,0.37), Vector3(0.20,0.44,0.35),
	Vector3(0.22,0.48,0.34), Vector3(0.24,0.42,0.32), Vector3(0.18,0.46,0.38),
	Vector3(0.22,0.41,0.33), Vector3(0.24,0.46,0.36)
]

static func entrants(player: int, count: int) -> Array:
	var result := [player]
	for team in range(NAMES.size()):
		if result.size() == count: break
		if team != player: result.append(team)
	return result

static func valid(teams: Variant, count: int) -> bool:
	if not teams is Array or teams.size() != count: return false
	for team in teams:
		if not team is int or team < 0 or team >= NAMES.size() or teams.count(team) != 1:
			return false
	return true
