extends RefCounted

# Stable team IDs are stored in championship saves. Geometry values are artistic
# approximations: nose width, sidepod width and engine cover height in metres.
const NAMES := ["McLaren","Mercedes","Red Bull Racing","Ferrari","Williams","Racing Bulls","Aston Martin","Haas","Audi","Alpine","Cadillac"]
# Each team's two drivers. A driver's number is the team's, plus the number of teams for the
# second driver, so a save from before teams had two cars names the first driver of each team.
const DRIVERS := [["Norris","Piastri"],["Russell","Antonelli"],["Verstappen","Hadjar"],["Leclerc","Hamilton"],["Albon","Sainz"],["Lawson","Lindblad"],["Alonso","Stroll"],["Ocon","Bearman"],["Hülkenberg","Bortoleto"],["Gasly","Colapinto"],["Pérez","Bottas"]]
# The fields a race can have: one car or both cars of every team.
const FIELDS := [11,22]
const MOST := 22
const BASE := ["#ff8000","#202424","#182746","#d41b32","#174ab4","#e3ebf4","#00665b","#ecebea","#30353a","#237fc4","#343538"]
const ACCENT := ["#181818","#00d2b8","#f5bc35","#f4eded","#59bcff","#3152c3","#ccfa41","#ca2132","#ff492f","#ef8ec3","#c7c9cb"]
const SHAPE := [
	Vector3(0.23,0.45,0.34), Vector3(0.18,0.42,0.36), Vector3(0.19,0.47,0.31),
	Vector3(0.25,0.44,0.32), Vector3(0.21,0.40,0.37), Vector3(0.20,0.44,0.35),
	Vector3(0.22,0.48,0.34), Vector3(0.24,0.42,0.32), Vector3(0.18,0.46,0.38),
	Vector3(0.22,0.41,0.33), Vector3(0.24,0.46,0.36)
]

# Each team's driving style when a rival drives it: share of the road's width their line
# uses, metres later (+) or earlier (-) than the racing line they turn in and apex, share of
# the rivals' braking limit they use (above 1 brakes later and harder, and then carries less
# speed through the bend so the planned lap stays the same), and brake pedal response (brake
# per m/s over the target speed: low squeezes the brake on, high stamps on it).
const STYLE := [
	Vector4(1.00,3.0,1.04,0.50), Vector4(0.96,-2.0,0.96,0.32), Vector4(1.00,5.0,1.07,0.60),
	Vector4(0.98,1.0,1.02,0.45), Vector4(0.92,-3.0,0.95,0.30), Vector4(0.97,4.0,1.05,0.55),
	Vector4(0.94,-1.0,0.97,0.35), Vector4(0.99,2.0,1.06,0.58), Vector4(0.93,0.0,0.94,0.30),
	Vector4(1.00,-4.0,0.98,0.40), Vector4(0.95,6.0,1.03,0.48)
]

# The teams of a field, the player's first: one car each, then the second cars in the same order,
# so the player's team-mate leads those.
static func entrants(player: int, count: int) -> Array:
	var result := [player]
	for team in range(NAMES.size()):
		if result.size() == count: break
		if team != player: result.append(team)
	if result.size()<count: result.append_array(result.slice(0,count-result.size()))
	return result

# The driver number of each car in a field: the first car of a team carries its first driver.
# The player drives the first car, in place of that driver.
static func driver_ids(teams: Array) -> Array:
	var ids := []
	for team: int in teams: ids.append(team if not ids.has(team) else team+NAMES.size())
	return ids

static func driver(id: int) -> String:
	return str(DRIVERS[id%NAMES.size()][floori(float(id)/NAMES.size())])

# The offered field nearest a saved size.
static func field(count: int) -> int:
	return FIELDS[1] if count>FIELDS[0] else FIELDS[0]

# Whether teams lists count cars, at most each to a team.
static func valid(teams: Variant, count: int, each := 1) -> bool:
	if not teams is Array or teams.size() != count: return false
	for team in teams:
		if not team is int or team < 0 or team >= NAMES.size() or teams.count(team) > each:
			return false
	return true
