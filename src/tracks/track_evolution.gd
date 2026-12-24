extends RefCounted

# One row per eight metres along the lap, columns a metre apart across it.
# RGBA holds laid rubber, loose marbles, water displaced and puddle depth.
# The shader samples this same image. Only the lap axis wraps.
const ROW_METRES := 8.0
const UPLOAD_INTERVAL := 0.25
var cells: Image
var texture: ImageTexture
var rows: int
var centre: int
var rows_per_metre: float
var row_edges := PackedVector2Array()
var outside := PackedFloat32Array()
var residue: Image
var residue_texture: ImageTexture
var residue_dirty := false
var has_dirt := false
var dirty := false
var upload_age := 0.0
# Only wheel crossings add displaced water, loose rubber or soil.
# Keep visiting rows in the same order, including rows with nothing to wash.
var wash_rows := PackedByteArray()
var soil_rows := PackedByteArray()
var wash_cursor := 0
var wash_fraction := 0.0
var had_water := false

func _init(course) -> void:
	centre = ceili(course.half_width)+1
	rows = ceili(course.length_m/ROW_METRES)
	rows_per_metre = rows/course.length_m
	wash_rows.resize(rows)
	soil_rows.resize(rows)
	cells = Image.create(centre*2+1,rows,false,Image.FORMAT_RGBA8)
	cells.fill(Color(0,0,0,0))
	# Red holds soil transferred by tyres, green holds shelter from the sun.
	residue = Image.create(centre*2+1,rows,false,Image.FORMAT_RG8)
	var profile = course.pavement_profile if "pavement_profile" in course else null
	# Low points and the lower edge of banked turns collect runoff. On flat
	# circuits use repeatable shallow depressions in the asphalt near the edges.
	for row in range(rows):
		var s := row/rows_per_metre
		var edges := Vector2(-course.edge_at(s,-1),course.edge_at(s,1))
		row_edges.append(edges)
		var bend: float = course.turn_ahead(s-22,44) if profile!=null else 0.0
		outside.append(-clampf(bend*3.0,-1.0,1.0))
		if profile!=null:
			var left: float = profile.shade(course,s,-1)
			var right: float = profile.shade(course,s,1)
			for x in range(centre*2+1):
				var shade := lerpf(left,right,smoothstep(edges.x,edges.y,x-centre))
				residue.set_pixel(x,row,Color(0,shade,0))
		var height: float = course.road(s).y
		var dip := smoothstep(0.01,0.35,0.5*(course.road(s-24).y+course.road(s+24).y)-height)
		var bank: float = course.bank_at(s)
		for side: float in [-1.0,1.0]:
			var hollow := smoothstep(0.68,0.98,sin(s*0.071+side*2.0)*0.6+sin(s*0.13)*0.4)
			var depth := maxf(dip*0.8,maxf(hollow,smoothstep(0.01,0.13,-side*bank)))
			if depth<=0.0: continue
			var lane := (edges.x if side<0 else edges.y)-side*1.5
			for x in range(centre*2+1):
				var pool := depth*(1.0-smoothstep(0.15,2.3,absf(x-centre-lane)))
				if pool>0.0: cells.set_pixel(x,row,Color(0,0,0,pool))
	residue_texture = ImageTexture.create_from_image(residue)
	texture = ImageTexture.create_from_image(cells)
	for material: ShaderMaterial in course.pavement_materials.values():
		material.set_shader_parameter("evolution",texture)
		material.set_shader_parameter("residue",residue_texture)
		material.set_shader_parameter("lap_metres",course.length_m)

func sample_at(s: float, lane: float) -> Color:
	var y := fposmod(s*rows_per_metre,rows)
	var x := clampf(lane+centre,0,2*centre-0.001)
	var left := int(x)
	var first := int(y)
	var second := (first+1)%rows
	var near_row := cells.get_pixel(left,first).lerp(cells.get_pixel(left+1,first),x-left)
	var far_row := cells.get_pixel(left,second).lerp(cells.get_pixel(left+1,second),x-left)
	return near_row.lerp(far_row,y-first)

# Keep these two water terms in sync with road_surface.gdshader.
func residue_at(s: float, lane: float) -> Color:
	var y := fposmod(s*rows_per_metre,rows)
	var x := clampf(lane+centre,0,2*centre-0.001)
	var first := int(y)
	var left := int(x)
	var second := (first+1)%rows
	return residue.get_pixel(left,first).lerp(residue.get_pixel(left+1,first),x-left).lerp(
		residue.get_pixel(left,second).lerp(residue.get_pixel(left+1,second),x-left),y-first)

static func water(state: Color, base: float, off_line: float, shade := 0.0) -> float:
	var pool := state.a*0.36*smoothstep(0.0,0.48,off_line)
	var retained := shade*0.32*(1.0-base)*smoothstep(0.0,0.35,off_line)
	return clampf(base+pool+retained-state.b,0.0,1.0)

static func grip(state: Color, depth: float, soil := 0.0) -> float:
	return 1.0+state.r*0.035*(1.0-smoothstep(0.05,0.55,depth))-state.g*0.12-soil*0.095

# Called once as a wheel crosses a new row. Parked cars and respawns leave no trail.
func cross_row(row: int, lane: float, slip: float, depth: float, speed: float, brake := 0.0, spin := 0.0, soil := 0.0) -> void:
	var limits := row_edges[row]
	if lane<limits.x or lane>limits.y: return
	var x := roundi(lane)+centre
	var patch := cells.get_pixel(x,row)
	var scrub := clampf(slip,0.0,2.0)
	var dry := 1.0-smoothstep(0.04,0.4,depth)
	var laid := (0.010+0.018*scrub+0.026*brake+0.052*spin)*dry
	wash_rows[row] = 1
	if soil>0.0 or soil_rows[row]!=0:
		var film := residue.get_pixel(x,row)
		if soil>0.0 or film.r>0.0:
			film.r = clampf(film.r+soil*0.46-0.04,0.0,1.0)
			residue.set_pixel(x,row,film)
			residue_dirty = true
			has_dirt = true
			soil_rows[row] = 1
	patch.r = minf(1.0,patch.r+laid)
	patch.g = maxf(0.0,patch.g-0.045)
	if depth>0.0:
		patch.b = minf(0.55,patch.b+minf(depth,0.024*smoothstep(1.0,32.0,speed)))
		had_water = true
	cells.set_pixel(x,row,patch)
	# Shed fragments either side of the swept path. Passing cars clean a
	# second line by rolling over the loose rubber.
	if laid>0.0:
		for offset in [-3,3]:
			var edge := clampi(x+int(offset),centre+ceili(limits.x),centre+floori(limits.y))
			if abs(edge-x)<2: continue
			var loose := cells.get_pixel(edge,row)
			loose.g = minf(1.0,loose.g+laid*0.65*(1.0+0.90*signf(offset)*outside[row]))
			cells.set_pixel(edge,row,loose)
	dirty = true

func advance(dt: float, raining: bool, off_line: float) -> void:
	# Spread rain replenishment across a second. No whole-lap scan each tick.
	if raining or (had_water and off_line<=0.0):
		wash_fraction += dt*rows
		var count := mini(rows,int(wash_fraction)) if raining else rows
		wash_fraction -= floorf(wash_fraction)
		var refill := maxf(1.0,dt)/60.0
		for k in range(count):
			var row := wash_cursor
			wash_cursor = (wash_cursor+1)%rows
			if wash_rows[row]==0: continue
			var wash_soil := raining and soil_rows[row]!=0
			if raining:
				wash_rows[row] = 0
				soil_rows[row] = 0
			for x in range(centre*2+1):
				if wash_soil:
					var film := residue.get_pixel(x,row)
					if film.r>0.0:
						film.r = maxf(0.0,film.r-refill)
						residue.set_pixel(x,row,film)
						if film.r>0.0:
							soil_rows[row] = 1
							wash_rows[row] = 1
						residue_dirty = true
				var patch := cells.get_pixel(x,row)
				if patch.b==0 and (not raining or patch.g==0): continue
				patch.b = maxf(0.0,patch.b-refill) if raining else 0.0
				if raining: patch.g = maxf(0.0,patch.g-refill*0.25)
				cells.set_pixel(x,row,patch)
				dirty = true
				if patch.b>0.0 or patch.g>0.0: wash_rows[row] = 1
		if not raining: had_water = false
	upload_age += dt
	if upload_age>=UPLOAD_INTERVAL and (dirty or residue_dirty):
		upload_age = 0.0
		if dirty: texture.update(cells)
		if residue_dirty: residue_texture.update(residue)
		dirty = false
		residue_dirty = false

# Smooth, separated gusts in the session wind. All cars get the same air
# at a given race time, including after joining a shared race.
static func wind_at(base: Vector3, seconds: float) -> Vector3:
	if base.is_zero_approx(): return base
	var cycle := floori(seconds/19.0)
	var age := fposmod(seconds,19.0)-7.0-2.0*sin(cycle*2.7)
	if age<=0 or age>=4.5: return base
	var pulse := smoothstep(0.0,1.6,age)*(1.0-smoothstep(1.6,4.5,age))
	return base+pulse*(base*0.48+Vector3(-base.z,0,base.x)*(0.38*cos(cycle*1.9)))
