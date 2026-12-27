extends RefCounted

# A town filling the ground around a street circuit: blocks of flats on plots in a loose grid,
# of varied height, with pastel walls, bands of windows lit at night, and flat roofs or
# terracotta ones. No block stands near the road, on other scenery or on water. The blocks far
# from the road are left out with Low graphics.

const PLOT := 27.0
# No wall nearer the centreline than the road's half width and this many metres.
const ROAD_GAP := 22.0
# Blocks further than this from the road are extras, left out with Low graphics.
const NEAR_TOWN := 150.0
const FLOOR := 3.2
const CELL := 150.0
const WALLS := [Color("#e8cfae"),Color("#f0dcc0"),Color("#e3b99a"),Color("#f2e6cf"),Color("#d9a77f"),Color("#efe4d2"),Color("#e9c9a4"),Color("#dcc2a8")]
const TERRACOTTA := Color("#b5583d")

var track
var rng := RandomNumberGenerator.new()
var walls: StandardMaterial3D
var windows: StandardMaterial3D
var dark_windows: StandardMaterial3D
var towers: StandardMaterial3D
# The town's style, which a circuit may change before build(): wall colours, the share of blocks
# with pitched roofs, the share of plots left empty, floors of an ordinary block, and the share
# and floors of tall ones.
var wall_colours: Array = WALLS
var pitched_share := 0.45
var empty_share := 0.06
var floors := Vector2i(3,8)
var tall_share := 0.12
var tall_floors := Vector2i(10,18)
# The colour of pitched roofs.
var roof_colour := TERRACOTTA

func _init(owner, seed_value: int) -> void:
	track = owner
	rng.seed = seed_value
	walls = track.box_material(Color.WHITE)
	windows = track.night_material(Color("#5d7480"),Color("#ffd99a"))
	dark_windows = track.box_material(Color("#4f636c"))
	# From afar a tower's many lit windows blur into a faint glow over its whole face.
	towers = track.night_material(Color.WHITE,Color("#4a3c28"))

func build() -> void:
	for rect: Rect2 in track.taken_ground: claim(rect)
	var into: Transform3D = track.global_transform.affine_inverse()
	track.scenery.sync_footprints()
	for r: Rect2 in track.scenery.box_footprints:
		if r.size.x<=120.0 and r.size.y<=120.0:
			claim(Rect2(r.position.x-2.0,r.position.y-2.0,r.size.x+4.0,r.size.y+4.0))
	for node in track.find_children("*","VisualInstance3D",true,false):
		if track.is_surface_mesh(node): continue
		var item: VisualInstance3D = node
		take(into*item.global_transform*item.get_aabb())
	var size: Vector3 = track.ground_size
	var corner := Vector2(track.ground_centre.x-size.x*0.5,track.ground_centre.z-size.z*0.5)
	var spin := rng.randf_range(0,PI*0.5)
	for z in range(floori(size.z/PLOT)):
		for x in range(floori(size.x/PLOT)):
			if rng.randf()<empty_share: continue
			var at := corner+(Vector2(x,z)+Vector2(rng.randf_range(0.3,0.7),rng.randf_range(0.3,0.7)))*PLOT
			var width := rng.randf_range(14.0,24.0)
			var depth := rng.randf_range(14.0,24.0)
			var yaw := spin+rng.randf_range(-0.12,0.12)
			plot(at,width,depth,yaw)

func take(box: AABB) -> void:
	if box.size.x>120.0 or box.size.z>120.0: return
	claim(Rect2(box.position.x-2.0,box.position.z-2.0,box.size.x+4.0,box.size.z+4.0))

# Footprints are kept in BUCKET-metre squares, each listing the footprints that reach into it.
const BUCKET := 64.0
var buckets := {}

func claim(rect: Rect2) -> void:
	for z in range(floori(rect.position.y/BUCKET),floori(rect.end.y/BUCKET)+1):
		for x in range(floori(rect.position.x/BUCKET),floori(rect.end.x/BUCKET)+1):
			var key := Vector2i(x,z)
			if not buckets.has(key): buckets[key] = []
			buckets[key].append(rect)

func is_taken(area: Rect2) -> bool:
	for z in range(floori(area.position.y/BUCKET),floori(area.end.y/BUCKET)+1):
		for x in range(floori(area.position.x/BUCKET),floori(area.end.x/BUCKET)+1):
			for rect: Rect2 in buckets.get(Vector2i(x,z),[]):
				if rect.intersects(area): return true
	return false

func plot(at: Vector2, width: float, depth: float, yaw: float) -> void:
	var turn := Basis(Vector3.UP,yaw)
	var half := Vector3(width*0.5,0,depth*0.5)
	var corners: Array[Vector3] = []
	for sx: float in [-1.0,1.0]:
		for sz: float in [-1.0,1.0]:
			var c := Vector3(at.x,0,at.y)+turn*Vector3(sx*half.x,0,sz*half.z)
			corners.append(track.forest_floor(c))
	var reach := maxf(width,depth)*0.71
	var area := Rect2(at.x-reach,at.y-reach,reach*2.0,reach*2.0)
	if not track.town_allowed(Vector3(at.x,0,at.y)) or is_taken(area): return
	if track.ground_cover!=null:
		if track.bare_ground(Vector3(at.x,0,at.y)): return
		for c in corners:
			if track.bare_ground(c): return
	var gap: float = track.half_width+ROAD_GAP+reach
	if not track.clear_of_road(Vector3(at.x,0,at.y),gap): return
	var extra: bool = track.clear_of_road(Vector3(at.x,0,at.y),gap+NEAR_TOWN)
	var low := INF
	var high := -INF
	for c in corners:
		low = minf(low,c.y)
		high = maxf(high,c.y)
	var storeys := rng.randi_range(floors.x,floors.y)
	if rng.randf()<tall_share: storeys = rng.randi_range(tall_floors.x,tall_floors.y)
	var height := storeys*FLOOR+1.0
	var base := low-0.6
	var top := high+height
	var pose := Transform3D(turn,Vector3(at.x,(base+top)*0.5,at.y))
	var colour: Color = wall_colours[rng.randi_range(0,wall_colours.size()-1)]
	var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	track.scenery.add_box(Vector3(width,top-base,depth),pose,walls,shadows,true,colour,extra,CELL)
	# A band of windows round each floor above the slope's highest corner.
	for k in range(storeys):
		var y := high+1.0+k*FLOOR+1.2
		var lit := rng.randf()<0.55
		track.scenery.add_box(Vector3(width+0.12,1.0,depth+0.12),Transform3D(turn,Vector3(at.x,y,at.y)),
			windows if lit else dark_windows,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color.WHITE,extra,CELL)
	if rng.randf()<pitched_share:
		# A pitched roof, terracotta unless the circuit sets roof_colour: two slopes meeting along
		# the block's length.
		for side: float in [-1.0,1.0]:
			var slope := turn*Basis(Vector3.BACK,-side*0.45)
			var at_roof := Vector3(at.x,top+width*0.11,at.y)+turn*Vector3(side*width*0.24,0,0)
			track.scenery.add_box(Vector3(width*0.56,0.3,depth+0.6),Transform3D(slope,at_roof),walls,shadows,false,roof_colour,extra,CELL)
	else:
		track.scenery.add_box(Vector3(width+0.4,0.6,depth+0.4),Transform3D(turn,Vector3(at.x,top+0.3,at.y)),walls,shadows,false,colour.darkened(0.12),extra,CELL)
		if rng.randf()<0.4:
			track.scenery.add_box(Vector3(width*0.3,2.4,depth*0.3),Transform3D(turn,Vector3(at.x,top+1.2,at.y)),walls,shadows,false,colour,extra,CELL)
	claim(Rect2(at.x-reach-2.0,at.y-reach-2.0,reach*2.0+4.0,reach*2.0+4.0))

# Distant towers of a city beyond the circuit's ground, between two bearings in degrees clockwise
# from north, from near to far metres past the ground's edge, thickest about the middle bearing.
# Heights run from lowest to highest metres, few of them tall. They cast no shadows, are drawn at
# any distance, and their faces glow faintly at night. Their feet are sunk below the ground's edge
# so that they meet the low hills beyond it.
const SKYLINE_CELL := 800.0
const GLASS := [Color("#7f95a1"),Color("#62798a"),Color("#93a6b0"),Color("#55697a")]
const STONE := [Color("#d2c9b8"),Color("#bdb6aa"),Color("#ddd5c4"),Color("#a9a49b")]
func skyline(from_bearing: float, to_bearing: float, near: float, far: float, count: int, lowest: float, highest: float) -> void:
	var middle := Vector2(track.ground_centre.x,track.ground_centre.z)
	var half := Vector2(track.ground_size.x,track.ground_size.z)*0.5
	var north: Vector2 = track.north
	var east := Vector2(-north.y,north.x)
	var span := fposmod(to_bearing-from_bearing,360.0)
	var shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var placed := 0
	var tries := 0
	while placed<count and tries<count*8:
		tries += 1
		var bearing := deg_to_rad(from_bearing+clampf(rng.randfn(0.5,0.22),0.0,1.0)*span)
		var out := north*cos(bearing)+east*sin(bearing)
		var rim := minf(half.x/maxf(absf(out.x),0.001),half.y/maxf(absf(out.y),0.001))
		var edge := middle+out*(rim-5.0)
		var level: float = track.forest_floor(Vector3(edge.x,0,edge.y)).y
		var at := middle+out*(rim+rng.randf_range(near,far))
		var width := rng.randf_range(18.0,38.0)
		var depth := rng.randf_range(18.0,38.0)
		var reach := maxf(width,depth)*0.71+6.0
		var area := Rect2(at.x-reach,at.y-reach,reach*2.0,reach*2.0)
		if is_taken(area): continue
		claim(area)
		placed += 1
		var height := lerpf(lowest,highest,pow(rng.randf(),2.2))
		var base := level-20.0
		var turn := Basis(Vector3.UP,atan2(out.x,out.y)+rng.randf_range(-0.2,0.2))
		var glass := rng.randf()<0.55
		var colour: Color = (GLASS if glass else STONE)[rng.randi_range(0,3)]
		var top := level+height
		# Low graphics leaves out every other tower of the shorter half, and every plant room.
		var extra := placed%2==0 and height<(lowest+highest)*0.5
		track.scenery.add_box(Vector3(width,top-base,depth),Transform3D(turn,Vector3(at.x,(base+top)*0.5,at.y)),towers,shadows,false,colour,extra,SKYLINE_CELL)
		# A narrower crown on some, and a plant room on the roof of the rest.
		if rng.randf()<0.35:
			var crown := height*rng.randf_range(0.12,0.25)
			track.scenery.add_box(Vector3(width*0.6,crown,depth*0.6),Transform3D(turn,Vector3(at.x,top+crown*0.5,at.y)),towers,shadows,false,colour.darkened(0.08),extra,SKYLINE_CELL)
		else:
			track.scenery.add_box(Vector3(width*0.4,4.0,depth*0.4),Transform3D(turn,Vector3(at.x,top+2.0,at.y)),walls,shadows,false,Color("#6d7378"),true,SKYLINE_CELL)
