extends RefCounted

# One row per eight metres along the lap, columns a metre apart across it.
# RGBA holds laid rubber, loose marbles, water displaced and puddle depth.
# The shader samples this same image. Only the lap axis wraps.
const ROW_METRES := 8.0
const UPLOAD_INTERVAL := 0.25
const INV_255 := 1.0/255.0
var cells: Image
var cell_bytes := PackedByteArray()
var texture: ImageTexture
var rows: int
var width: int
var centre: int
var rows_per_metre: float
var row_edges := PackedVector2Array()
var outside := PackedFloat32Array()
var residue: Image
var residue_bytes := PackedByteArray()
var residue_texture: ImageTexture
var residue_dirty := false
var _road_materials: Array[ShaderMaterial] = []
var _soil_visible := false
var dirty_cells := 0
var has_dirt: bool:
	get: return dirty_cells>0
# Filled alongside sample_at when the caller needs both texture layers.
var sampled_residue := Color.BLACK
var dirty := false
var _upload_pending := false
var upload_age := 0.0
# Only wheel crossings add displaced water, loose rubber or soil.
# Keep visiting rows in the same order, including rows with nothing to wash.
# A row can gain rubber only from a crossing on a sufficiently dry road.
# Once marked, keep sampling it even after rain washes loose fragments away.
var rubber_rows := PackedByteArray()
var wash_rows := PackedByteArray()
var soil_rows := PackedByteArray()
var wash_cursor := 0
var wash_fraction := 0.0
var had_water := false

func _init(course) -> void:
	centre = ceili(course.half_width)+1
	width = centre*2+1
	rows = ceili(course.length_m/ROW_METRES)
	rows_per_metre = rows/course.length_m
	rubber_rows.resize(rows)
	wash_rows.resize(rows)
	soil_rows.resize(rows)
	cells = Image.create(width,rows,false,Image.FORMAT_RGBA8)
	cells.fill(Color(0,0,0,0))
	# Red holds soil transferred by tyres, green holds shelter from the sun.
	residue = Image.create(width,rows,false,Image.FORMAT_RG8)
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
				if pool>0.0: cells.set_pixel(x,row,Color(0,0,0,maxf(cells.get_pixel(x,row).a,pool)))
	cell_bytes = cells.get_data()
	residue_bytes = residue.get_data()
	residue_texture = ImageTexture.create_from_image(residue)
	texture = ImageTexture.create_from_image(cells)
	for material: ShaderMaterial in course.pavement_materials.values():
		_road_materials.append(material)
		material.set_shader_parameter("has_soil",false)
		material.set_shader_parameter("evolution",texture)
		material.set_shader_parameter("residue",residue_texture)
		material.set_shader_parameter("lap_metres",course.length_m)

# Dry tyre contact needs only rubber, fragments and any transferred soil.
func sample_at(s: float, lane: float, with_residue := false, dry_contact := false) -> Color:
	var y := fposmod(s*rows_per_metre,rows)
	var x := clampf(lane+centre,0,2*centre-0.001)
	var left := int(x)
	var first := int(y)
	var second := (first+1)%rows
	var rubber := rubber_rows[first]!=0 or rubber_rows[second]!=0
	var soil := with_residue and (soil_rows[first]!=0 or soil_rows[second]!=0)
	if dry_contact and not rubber and not soil:
		if with_residue: sampled_residue = Color.BLACK
		return Color(0,0,0,0)
	var tx := x-left
	var ty := y-first
	var i00 := (first*width+left)*4
	var i10 := i00+4
	var i01 := (second*width+left)*4
	var i11 := i01+4
	var w00 := (1.0-tx)*(1.0-ty)*INV_255
	var w10 := tx*(1.0-ty)*INV_255
	var w01 := (1.0-tx)*ty*INV_255
	var w11 := tx*ty*INV_255
	if with_residue:
		sampled_residue = Color(
			residue_bytes[(i00>>1)]*w00+residue_bytes[(i10>>1)]*w10+residue_bytes[(i01>>1)]*w01+residue_bytes[(i11>>1)]*w11 if soil else 0.0,
			residue_bytes[(i00>>1)+1]*w00+residue_bytes[(i10>>1)+1]*w10+residue_bytes[(i01>>1)+1]*w01+residue_bytes[(i11>>1)+1]*w11 if not dry_contact else 0.0,
			0.0,1.0
		)
	return Color(
		cell_bytes[i00]*w00+cell_bytes[i10]*w10+cell_bytes[i01]*w01+cell_bytes[i11]*w11 if rubber else 0.0,
		cell_bytes[i00+1]*w00+cell_bytes[i10+1]*w10+cell_bytes[i01+1]*w01+cell_bytes[i11+1]*w11 if rubber else 0.0,
		cell_bytes[i00+2]*w00+cell_bytes[i10+2]*w10+cell_bytes[i01+2]*w01+cell_bytes[i11+2]*w11 if not dry_contact else 0.0,
		cell_bytes[i00+3]*w00+cell_bytes[i10+3]*w10+cell_bytes[i01+3]*w01+cell_bytes[i11+3]*w11 if not dry_contact else 0.0
	)

func sample_dry_grip(s: float, lane: float) -> float:
	var y := fposmod(s*rows_per_metre,rows)
	var first := int(y)
	var second := (first+1)%rows
	if rubber_rows[first]==0 and rubber_rows[second]==0: return 1.0
	var x := clampf(lane+centre,0,2*centre-0.001)
	var left := int(x)
	var tx := x-left
	var ty := y-first
	var i00 := (first*width+left)*4
	var i10 := i00+4
	var i01 := (second*width+left)*4
	var i11 := i01+4
	var w00 := (1.0-tx)*(1.0-ty)*INV_255
	var w10 := tx*(1.0-ty)*INV_255
	var w01 := (1.0-tx)*ty*INV_255
	var w11 := tx*ty*INV_255
	var rg := Vector2(
		cell_bytes[i00]*w00+cell_bytes[i10]*w10+cell_bytes[i01]*w01+cell_bytes[i11]*w11,
		cell_bytes[i00+1]*w00+cell_bytes[i10+1]*w10+cell_bytes[i01+1]*w01+cell_bytes[i11+1]*w11
	)
	return 1.0+rg.x*0.035-rg.y*0.12

func residue_at(s: float, lane: float) -> Color:
	sample_at(s,lane,true)
	return sampled_residue

static func water(state: Color, base: float, off_line: float, shade := 0.0) -> float:
	var pool := state.a*0.36*smoothstep(0.0,0.48,off_line)
	var retained := shade*0.32*(1.0-base)*smoothstep(0.0,0.35,off_line)
	return clampf(base+pool+retained-state.b,0.0,1.0)

static func grip(state: Color, depth: float, soil := 0.0) -> float:
	return 1.0+state.r*0.035*(1.0-smoothstep(0.05,0.55,depth))-state.g*0.12-soil*0.095

const MARK_OFFSETS := [-3,3]

func set_soil(ri: int, value: int, x: int, row: int) -> void:
	var previous := residue_bytes[ri]
	if previous==value: return
	if previous==0: dirty_cells += 1
	elif value==0: dirty_cells -= 1
	residue_bytes[ri] = value
	residue_dirty = true

# Called once as a wheel crosses a new row. Parked cars and respawns leave no trail.
func cross_row(row: int, lane: float, slip: float, depth: float, speed: float, brake := 0.0, spin := 0.0, soil := 0.0) -> void:
	var limits := row_edges[row]
	if lane<limits.x or lane>limits.y: return
	var x := roundi(lane)+centre
	var ci := (row*width+x)*4
	var scrub := clampf(slip,0.0,2.0)
	var dry := 1.0-smoothstep(0.04,0.4,depth)
	var laid := (0.010+0.018*scrub+0.026*brake+0.052*spin)*dry
	wash_rows[row] = 1
	if soil>0.0 or soil_rows[row]!=0:
		var ri := (row*width+x)*2
		var film_r := residue_bytes[ri]*INV_255
		if soil>0.0 or film_r>0.0:
			var next_r := clampf(film_r+soil*0.46-0.04,0.0,1.0)
			set_soil(ri,clampi(roundi(next_r*255.0),0,255),x,row)
			if residue_bytes[ri]>0: soil_rows[row] = 1
	var old_r := cell_bytes[ci]
	var old_g := cell_bytes[ci+1]
	var old_b := cell_bytes[ci+2]
	cell_bytes[ci] = clampi(roundi(minf(1.0,cell_bytes[ci]*INV_255+laid)*255.0),0,255)
	cell_bytes[ci+1] = clampi(roundi(maxf(0.0,cell_bytes[ci+1]*INV_255-0.045)*255.0),0,255)
	if depth>0.0:
		cell_bytes[ci+2] = clampi(roundi(minf(0.55,cell_bytes[ci+2]*INV_255+minf(depth,0.024*smoothstep(1.0,32.0,speed)))*255.0),0,255)
		had_water = true
	if old_r!=cell_bytes[ci] or old_g!=cell_bytes[ci+1] or old_b!=cell_bytes[ci+2]:
		dirty = true
	# Shed fragments either side of the swept path. Passing cars clean a
	# second line by rolling over the loose rubber.
	if laid>0.0:
		rubber_rows[row] = 1
		var min_edge := centre+ceili(limits.x)
		var max_edge := centre+floori(limits.y)
		var out_row := outside[row]
		for offset in MARK_OFFSETS:
			var edge := clampi(x+int(offset),min_edge,max_edge)
			if abs(edge-x)<2: continue
			var li := (row*width+edge)*4
			var loose := clampi(roundi(minf(1.0,cell_bytes[li+1]*INV_255+laid*0.65*(1.0+0.90*signf(offset)*out_row))*255.0),0,255)
			if loose==cell_bytes[li+1]: continue
			cell_bytes[li+1] = loose
			dirty = true

func advance(dt: float, raining: bool, off_line: float, defer_upload := false) -> void:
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
			var row_c := row*width*4
			var row_r := row*width*2
			for x in range(width):
				if wash_soil:
					var ri := row_r+x*2
					if residue_bytes[ri]>0:
						var next_r := maxf(0.0,residue_bytes[ri]*INV_255-refill)
						set_soil(ri,clampi(roundi(next_r*255.0),0,255),x,row)
						if residue_bytes[ri]>0:
							soil_rows[row] = 1
							wash_rows[row] = 1
				var ci := row_c+x*4
				var b_byte := cell_bytes[ci+2]
				var g_byte := cell_bytes[ci+1]
				if b_byte==0 and (not raining or g_byte==0): continue
				var next_b := maxf(0.0,b_byte*INV_255-refill) if raining else 0.0
				cell_bytes[ci+2] = clampi(roundi(next_b*255.0),0,255)
				if raining:
					cell_bytes[ci+1] = clampi(roundi(maxf(0.0,g_byte*INV_255-refill*0.25)*255.0),0,255)
				dirty = true
				if cell_bytes[ci+2]>0 or cell_bytes[ci+1]>0: wash_rows[row] = 1
		if not raining: had_water = false
	upload_age += dt
	if upload_age>=UPLOAD_INTERVAL and (dirty or residue_dirty):
		upload_age = 0.0
		if defer_upload:
			_upload_pending = true
		else:
			flush_textures(true)

func flush_textures(force := false) -> void:
	if not force and not _upload_pending: return
	_upload_pending = false
	if dirty:
		cells.set_data(width,rows,false,Image.FORMAT_RGBA8,cell_bytes)
		texture.update(cells)
	if residue_dirty:
		residue.set_data(width,rows,false,Image.FORMAT_RG8,residue_bytes)
		residue_texture.update(residue)
		# Switch the shader with the uploaded image, including the last wash.
		if _soil_visible!=has_dirt:
			_soil_visible = has_dirt
			for material in _road_materials: material.set_shader_parameter("has_soil",_soil_visible)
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
