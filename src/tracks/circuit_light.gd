extends RefCounted

# Art-directed local race conditions. Elevation and yaw are degrees in the
# mapped scene, visibility is metres. The day and night presets share the air.
# Sun elevation, yaw, sky, horizon, cloud cover, visibility, lamp colour, night mist.
const VENUES := {
	"monza":[31,-58,"407cbc","eed9bd",0.15,2900,"ffe5c6",0.0032],
	"spa":[28,52,"467fad","c4d2d6",0.33,1660,"dbeaff",0.0042],
	"suzuka":[39,-67,"287cc4","cedfdf",0.26,2030,"eef6ff",0.0038],
	"imola":[33,-74,"417dbb","f0dbc1",0.18,2600,"ffe9cd",0.0033],
	"interlagos":[36,128,"487fb3","d7d4ca",0.31,2140,"ffefdb",0.0036],
	"silverstone":[35,33,"3681c3","d6e0e6",0.30,3820,"e5f1ff",0.0030],
	"monaco":[43,-35,"1f79be","dce8e9",0.12,2520,"ffe0b9",0.0035],
	"zandvoort":[34,60,"367fbd","d7e2e4",0.25,2750,"f1f8ff",0.0036],
	"mexico":[48,-53,"3575bc","e7d7c2",0.17,2500,"ffe7cd",0.0031],
	"bahrain":[24,-66,"788fa6","f2d0a3",0.06,1770,"ffdeb1",0.0034],
	"jeddah":[29,-82,"418cc6","efdbbf",0.09,2200,"ecf5ff",0.0030],
	"spielberg":[37,45,"2878bd","d6e2ea",0.22,3260,"f5f9ff",0.0033],
	"austin":[32,-63,"397ec3","efdac2",0.16,3140,"ffe1be",0.0030],
	"hungaroring":[44,-49,"417fbb","e2d7c4",0.19,2480,"fff0d8",0.0034],
	"barcelona":[49,-61,"237cbe","dce4df",0.11,3250,"ffebca",0.0032],
	"montreal":[37,55,"3a85c6","d7e1e4",0.24,3040,"eef6ff",0.0034],
	"melbourne":[30,136,"3c81bc","eadccf",0.19,2840,"ffefda",0.0033],
	"las_vegas":[25,-72,"4177b2","edc8a6",0.07,3520,"cddfff",0.0026],
	"baku":[32,-38,"548bbb","e2ded3",0.14,2410,"ffe7c8",0.0035],
	"singapore":[42,-88,"5695b7","d1d7d1",0.34,1380,"fff2db",0.0054],
	"abu_dhabi":[19,-76,"627fb1","ffcc96",0.08,2000,"ffebd2",0.0031],
	"shanghai":[40,-52,"578db7","d5dbd9",0.29,1720,"e6efff",0.0040],
	"portimao":[35,-43,"2379be","e9dfcc",0.14,3410,"ffebcf",0.0032],
	"sepang":[51,-79,"468eb6","d5dedb",0.32,1500,"fff1de",0.0046],
	"miami":[46,-57,"227fc9","dce6e5",0.22,2320,"ffe7d0",0.0037],
}

static func mood(id: String) -> Dictionary:
	var v: Array = VENUES.get(id,VENUES.monza)
	var warmth := smoothstep(18,50,v[0])
	return {"zenith":Color(v[2]),"horizon":Color(v[3]),"sun_rot":Vector3(-v[0],v[1],0),
		"sun_col":Color("ffdfb9").lerp(Color("fffaf2"),warmth).lerp(Color("fffcf8"),v[4]*1.75),
		"cloud":Color("fff0db").lerp(Color("f3f6fa"),warmth),
		"cover":v[4],"visibility":v[5],"lamp":Color(v[6]),"mist":v[7]}

var shade: ImageTexture
var lights: ImageTexture
var spill: ImageTexture
var projection: Vector2
var origin: Vector2
var metres: float
var buildings: Array[PackedVector2Array] = []
var heights := PackedFloat32Array()
var foundations := PackedVector3Array()
var signs: Array[Vector3] = []
var fixtures: Array[Vector2] = []
var tint: Color
var mask: Image
var bounds: Rect2i

func _init(course) -> void:
	var sky := mood(course.circuit_id)
	tint = sky.lamp
	var solar := Basis.from_euler(sky.sun_rot*PI/180.0).z
	projection = -Vector2(solar.x,solar.z)/maxf(solar.y,0.25)
	var rect := Rect2(flat(course.centres[0]),Vector2.ZERO)
	for p: Vector3 in course.centres: rect = rect.expand(flat(p))
	rect = rect.grow(105.0)
	origin = rect.position
	metres = maxf(0.85,rect.size[rect.size.max_axis_index()]/2048.0)
	bounds = Rect2i(Vector2i.ZERO,Vector2i((rect.size/metres).ceil()))

static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func structure(outline: PackedVector2Array, height: float) -> void:
	buildings.append(outline)
	heights.append(height)

func segment(a: Vector3, b: Vector3, height: float) -> void:
	foundations.append(a)
	foundations.append(b)
	foundations.append(Vector3(0,height,0))

func stamp(p: Vector2, radius: float, value: Color) -> void:
	var pos := (p-origin)/metres
	var r := maxf(0.75,radius/metres)
	var x0 := maxi(0,floori(pos.x-r))
	var y0 := maxi(0,floori(pos.y-r))
	var x1 := mini(bounds.end.x,ceili(pos.x+r)+1)
	var y1 := mini(bounds.end.y,ceili(pos.y+r)+1)
	if x0>=x1 or y0>=y1: return
	var inv_r := 1.0/r
	for y in range(y0,y1):
		var dy := (y+0.5-pos.y)*inv_r
		var dy2 := dy*dy
		if dy2>=1.0: continue
		for x in range(x0,x1):
			var dx := (x+0.5-pos.x)*inv_r
			var d2 := dx*dx+dy2
			if d2>=1.0: continue
			var falloff := 1.0-d2
			var cur := mask.get_pixel(x,y)
			mask.set_pixel(x,y,Color(
				maxf(cur.r,value.r*falloff),
				maxf(cur.g,value.g*falloff),
				maxf(cur.b,value.b*falloff)
			))

# Scan convert the projected convex silhouette once, outside the race loop.
func project(outline: PackedVector2Array, height: float, ink: Color) -> void:
	var cloud := PackedVector2Array()
	var shift := projection*minf(height,55.0)/metres
	for p in outline:
		var v := (p-origin)/metres
		cloud.append(v)
		cloud.append(v+shift)
	var hull := Geometry2D.convex_hull(cloud)
	if hull.size()<4: return
	var box := Rect2(hull[0],Vector2.ZERO)
	for v in hull: box = box.expand(v)
	for y in range(maxi(0,floori(box.position.y)),mini(bounds.end.y,ceili(box.end.y))):
		var lo := INF
		var hi := -INF
		for i in range(1,hull.size()):
			var a := hull[i-1]
			var b := hull[i]
			if (a.y>y+0.5)==(b.y>y+0.5): continue
			var x := lerpf(a.x,b.x,(y+0.5-a.y)/(b.y-a.y))
			lo = minf(lo,x)
			hi = maxf(hi,x)
		if hi<=0 or lo>=bounds.end.x: continue
		var start := maxi(0,floori(lo))
		mask.fill_rect(Rect2i(start,y,mini(bounds.end.x,ceili(hi))-start,1),ink)

func block(pose: Transform3D, width: float, depth: float, height: float) -> void:
	var centre := flat(pose.origin)
	var x := flat(pose.basis.x)*width*0.5
	var z := flat(pose.basis.z)*depth*0.5
	structure(PackedVector2Array([centre-x-z,centre+x-z,centre+x+z,centre-x+z]),height)

# Red is directional shade, green is contact darkening, blue is bounced light.
func bake(course) -> void:
	mask = Image.create(bounds.size.x,bounds.size.y,false,Image.FORMAT_RGB8)
	if "hill_heights" in course and not course.hill_heights.is_empty():
		var step: float = course.grid_spacing
		var toward := -projection.normalized()
		for i in range(0,course.centres.size()-1,4):
			var point: Vector3 = course.centres[i]
			var target: Vector2 = flat(point)+toward*step*1.5
			var index := Vector2i(((target-course.hill_origin)/step).round())
			if index.x<0 or index.y<0 or index.x>=course.hill_columns or index.y>=course.hill_rows: continue
			var rise: float = course.hill_heights[index.y*course.hill_columns+index.x]-point.y
			if rise>0.0:
				stamp(flat(point),12,Color(smoothstep(0.0,step*1.5,rise*projection.length())*0.75,0,0))
	for key: Array in course.scenery.groups:
		if key[1]!=course.tree_material or key[5]>0: continue
		for pose: Transform3D in course.scenery.groups[key][0]:
			var height := pose.basis.y.length()
			if height<0.9: continue
			var base := flat(pose.origin)
			var radius := clampf(pose.basis.x.length()*0.54,1.0,6.5)
			stamp(base,radius*1.18,Color(0.38,0.58,0))
			stamp(base,maxf(1.25,radius*0.48),Color(0.45,1,0))
			if height>=3:
				stamp(base+projection*height*0.68,radius*1.22,Color(0.82,0.09,0))
	for pose: Transform3D in course.scenery.box_poses:
		var size := pose.basis.get_scale().abs()
		if size.y<0.55 or maxf(size.x,size.z)<1.2: continue
		if size.y>3 and minf(size.x,size.z)>2 and maxf(size.x,size.z)<105:
			block(pose,1,1,size.y)
		elif size.y<3.5 and minf(size.x,size.z)>0.85:
			stamp(flat(pose.origin),minf(2.0,size.x*0.55),Color(0.42,0.68,0))
	for i in buildings.size():
		project(buildings[i],heights[i],Color(0.95,0.06,0.32))
	for outline in buildings:
		project(outline,0,Color(0.88,0.9,0.38))
		for j in outline.size():
			var a := outline[j-1]
			var b := outline[j]
			var steps := maxi(1,ceili(a.distance_to(b)/2.0))
			for k in steps:
				stamp(a.lerp(b,float(k)/steps),3.1,Color(0.35,0.82,0.55))
	for i in range(0,foundations.size(),3):
		var a := flat(foundations[i])
		var b := flat(foundations[i+1])
		var cast := projection*foundations[i+2].y
		var n := maxi(1,ceili(a.distance_to(b)/metres))
		for k in n:
			var p := a.lerp(b,float(k)/n)
			stamp(p+cast*0.5,0.72,Color(0.48,0.12,0))
			stamp(p,1.12,Color(0.36,0.84,0.42))
	for span: Vector2 in course.pavement_profile.spans:
		var s := span.x
		var offset: Vector2 = flat(course.direction(s))*span.y
		var a := flat(course.road(s,-17))
		var b := flat(course.road(s,17))
		var cast := projection*7.0
		project(PackedVector2Array([a-offset+cast,a+offset+cast,b+offset+cast,b-offset+cast]),0,Color(0.91,0,0.48))
		project(PackedVector2Array([a-offset,a+offset,b+offset,b-offset]),0,Color(0.36,0.12,1))
	# Preserve RGB shade. Alpha is intact turf, worn down beside service roads.
	mask.convert(Image.FORMAT_RGBA8)
	if course.venue!=null:
		for point: Vector2 in course.venue.paths:
			var centre := (point-origin)/metres
			var reach := ceili(4.8/metres)
			for y in range(maxi(0,int(centre.y)-reach),mini(bounds.end.y,int(centre.y)+reach+1)):
				for x in range(maxi(0,int(centre.x)-reach),mini(bounds.end.x,int(centre.x)+reach+1)):
					var pixel := mask.get_pixel(x,y)
					pixel.a = minf(pixel.a,smoothstep(1.8,4.8,centre.distance_to(Vector2(x+0.5,y+0.5))*metres))
					mask.set_pixel(x,y,pixel)
	mask.generate_mipmaps()
	shade = ImageTexture.create_from_image(mask)
	mask = null
	buildings.clear()
	heights.clear()
	foundations.clear()
	var extent := Vector2(bounds.size)*metres
	for mat: ShaderMaterial in course.ground_materials.values():
		mat.set_shader_parameter("soil_noise",course.Woodland.grain_texture())
		mat.set_shader_parameter("arid",course.circuit_id in ["bahrain","abu_dhabi","jeddah"])
	for mat: ShaderMaterial in course.ground_materials.values()+course.pavement_materials.values()+course.barrier_materials.values()+[course.tree_material]:
		mat.set_shader_parameter("shade_map",shade)
		if course.venue!=null: mat.set_shader_parameter("grass_stress",course.venue.dryness)
		mat.set_shader_parameter("shade_bounds",Vector4(origin.x,origin.y,1.0/extent.x,1.0/extent.y))
		mat.set_shader_parameter("lamp_tint",tint)

# Light only accepted mast sites. Each cone points across the road, with
# the lamp's side brighter. The longitudinal texture wraps at the finish.
func bake_lamps(course) -> void:
	# A coarser world-space field also reaches walls and vegetation outside the road UVs.
	var extent := Vector2(bounds.size)*metres
	var size := Vector2i((extent/4.0).ceil())
	var field := Image.create(size.x,size.y,false,Image.FORMAT_R8)
	var scale := Vector2(size)/extent
	for i in fixtures.size():
		var site := fixtures[i]
		var head := flat(course.mast_heads[i])
		var target := flat(course.road(site.x,signf(site.y)*3.0))
		var axis := (target-head).normalized()
		var reach := clampf(course.mast_height*1.9,24.0,43.0)
		# Sakhir's remote towers need a longer throw without widening the beam along the road.
		var throw_distance := head.distance_to(target)*0.67+6.5
		var falloff := minf(1.65,reach*reach/(throw_distance*throw_distance))
		var centre := head.lerp(target,0.67)
		var pos := (centre-origin)*scale
		var radius := ceili(maxf(reach,throw_distance)*0.25)+1
		for y in range(maxi(0,int(pos.y)-radius),mini(size.y,int(pos.y)+radius+1)):
			for x in range(maxi(0,int(pos.x)-radius),mini(size.x,int(pos.x)+radius+1)):
				var delta := (Vector2(x+0.5,y+0.5)-pos)/scale
				var across := delta.dot(axis)/reach
				var along := delta.cross(axis)/reach
				var strength := 1.0-smoothstep(0.02,1.0,along*along+across*across*falloff)
				if strength<=0: continue
				var previous := field.get_pixel(x,y).r
				field.set_pixel(x,y,Color(previous+(1.0-previous)*strength,0,0))
	spill = ImageTexture.create_from_image(field)
	for mat: ShaderMaterial in course.ground_materials.values()+course.pavement_materials.values()+course.barrier_materials.values()+[course.tree_material]:
		mat.set_shader_parameter("lamp_field",spill)
	var rows := ceili(course.length_m/2.0)
	var data := Image.create(9,rows,false,Image.FORMAT_RGBA8)
	data.fill(Color(0,0,0,0))
	var density: float = rows/course.length_m
	for site in fixtures:
		var reach := clampf(course.mast_height*2.25,27.0,48.0)
		var radius := ceili(reach*density)
		for k in range(-radius,radius+1):
			var row := posmod(roundi(site.x*density)+k,rows)
			var strength := 1.0-smoothstep(0.0,reach,absf(k)/density)
			for x in 9:
				var lane := (x-4)*2.5
				var aim := signf(site.y)*clampf(absf(site.y)*0.20,2.0,5.0)
				var lateral := 1.0-smoothstep(0,clampf(course.mast_height*1.55,18,30),absf(lane-aim))
				var pixel := data.get_pixel(x,row)
				if course.circuit_id=="singapore":
					# Humid air scatters the outer part of each beam.
					pixel.r += (1.0-pixel.r)*strength*(0.35+0.65*lateral)
				elif course.circuit_id=="las_vegas":
					# Cooler temporary lights along the Strip leave room for the signs.
					var strip := smoothstep(course.bends[11].y,course.bends[11].y+80,row/density)*(1.0-smoothstep(course.bends[13].x-80,course.bends[13].x,row/density))
					pixel.r = minf(1.0,pixel.r+strength*lateral*(1.0-0.28*strip))
				elif course.circuit_id=="bahrain":
					# Preserve separate pools under Sakhir's tall paired masts.
					var beam := strength*(0.28+0.72*lateral)*0.82
					pixel.r += (1.0-pixel.r)*beam
				else:
					pixel.r += (1.0-pixel.r)*strength*lateral
				data.set_pixel(x,row,pixel)
	for sign_at in signs:
		for k in range(-4,5):
			var row := posmod(roundi(sign_at.x*density)+k,rows)
			for x in 9:
				var distance := absf(sign_at.y-(x-4)*2.5)
				var pixel := data.get_pixel(x,row)
				var spill := (1.0-smoothstep(2,34,distance))*(1.0-absf(k)/5.0)
				if spill<=pixel.g: continue
				pixel.g = spill
				pixel.b = sign_at.z
				data.set_pixel(x,row,pixel)
	for row in rows:
		var s := row/density
		var roof: float = course.tunnel_cover(s)
		var pit: bool = course.paved_pit_side(s)>0
		if not pit and roof<=0: continue
		for x in 9:
			var pixel := data.get_pixel(x,row)
			if pit: pixel.r = maxf(pixel.r,0.60+0.06*(x-4)*course.pit_side)
			pixel.a = roof
			data.set_pixel(x,row,pixel)
	lights = ImageTexture.create_from_image(data)
	for mat: ShaderMaterial in course.pavement_materials.values():
		mat.set_shader_parameter("fixture_map",lights)
