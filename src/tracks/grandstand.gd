extends Node3D

const STEEL := Color("#455460")
const CONCRETE := Color("#aaa99e")
const SHIRTS := [Color("#e7ded1"),Color("#474f60"),Color("#b94038"),Color("#447c9c"),Color("#d9a74f"),Color("#1e3949"),Color("#228c83"),Color("#f28538"),Color("#774b6d"),Color("#c3d5dd")]
const CROWD_SHADER := preload("res://src/tracks/crowd.gdshader")
const Trackside := preload("res://src/tracks/trackside.gd")

static var _shared_boxes: BoxMesh = null
static var _shared_seated: ArrayMesh = null

static func _get_shared_boxes() -> BoxMesh:
	if _shared_boxes == null:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.9
		mat.cull_mode = BaseMaterial3D.CULL_BACK
		_shared_boxes = BoxMesh.new()
		_shared_boxes.material = mat
	return _shared_boxes

static func _get_shared_seated() -> ArrayMesh:
	if _shared_seated == null:
		var crowd := ShaderMaterial.new()
		crowd.shader = CROWD_SHADER
		_shared_seated = Trackside.person_mesh(0.5)
		_shared_seated.surface_set_material(0,crowd)
	return _shared_seated

var parts: Array[Transform3D] = []
var colors: Array[Color] = []
var people: Array[Transform3D] = []
var shirts: Array[Color] = []

func piece(at: Vector3,size: Vector3,color: Color) -> void:
	parts.append(Transform3D(Basis.from_scale(size),at))
	colors.append(color)

# Local +X goes away from the track and +Z runs along the seating rows.
func populate(length_m: float,rows: int,accent: Color,covered: bool,seed_value: int,scenery: Node = null,venue = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var depth := rows*1.45
	var columns := floori((length_m-1.0)/0.86)
	var fascia: Color = accent if venue==null else accent.lerp(venue.accent,0.32)
	var occupancy: float = 0.85 if venue==null else venue.occupancy
	var seat_tones := [accent,fascia.darkened(0.20),Color("#3a434c")]
	var bays := maxi(2,ceili(length_m/8.5))
	var bay := length_m/bays
	var sections := maxi(1,ceili(length_m/24.0))
	var aisle_width := length_m/sections
	var open := rows>=5 and posmod(seed_value,4)!=0
	for row in range(rows):
		var x := row*1.45
		var y := 1.05+row*0.72
		# Covered upper rows sit in roof shade for stronger architectural depth.
		var roof_shade := 0.78 if covered and row>=rows/2 else (0.88 if covered else 1.0)
		if open and row>1:
			piece(Vector3(x,y-0.39,0),Vector3(1.45,0.78,length_m),CONCRETE.darkened(1.0-roof_shade))
			if row%3==2 or row==rows-1:
				for k in range(bays+1):
					var z := (k-bays*0.5)*(bay-0.36/bays)
					piece(Vector3(x,y*0.5-0.65,z),Vector3(0.34,y-0.1,0.34),STEEL)
		else:
			piece(Vector3(x,y/2.0-0.5,0),Vector3(1.45,y+1,length_m),CONCRETE.darkened(1.0-roof_shade))
		for col in range(columns):
			var z := (col-(columns-1)*0.5)*0.86
			var aisle := floori((z+length_m*0.5)/aisle_width)
			if absf(z+length_m*0.5-(aisle+0.5)*aisle_width)<0.98: continue
			var block_id := int(floori(float(col)/8.0)+row/3)%seat_tones.size()
			piece(Vector3(x,y+0.11,z),Vector3(0.50,0.22,0.66),seat_tones[block_id].darkened(1.0-roof_shade))
			var section := floorf((z+length_m*0.5)/bay)
			var group := sin(section*2.21+seed_value+floorf(row/3.0)*0.94)
			if rng.randf()>occupancy-0.21*maxf(0.0,group): continue
			var h := rng.randf_range(0.44,0.61)
			var shirt: Color = accent if rng.randf()<0.32 else SHIRTS[rng.randi_range(0,SHIRTS.size()-1)]
			piece(Vector3(x-0.23,y+0.20,z),Vector3(0.47,0.20,0.35),Color("#424955").darkened(1.0-roof_shade))
			# Seated, facing the track: the person mesh turned so its shoulders run along the row.
			people.append(Transform3D(Basis(Vector3.UP,PI*0.5+rng.randf_range(-0.23,0.23)).scaled_local(Vector3(1.1,h/0.5,1.05)),Vector3(x,y+0.27,z)))
			shirts.append(shirt)
		for aisle in sections:
			var z := (aisle+0.5)*aisle_width-length_m*0.5
			for step in 4:
				var tread := Vector3(x-0.54+step*0.36,y+step*0.09+0.09,z)
				piece(tread,Vector3(0.37,0.18+step*0.18,1.46),Color("#c8bf9d").darkened(1.0-roof_shade))
			piece(Vector3(x,y+0.92,z),Vector3(0.055,1.1,0.055),STEEL)
			var slope := Basis(Vector3.BACK,atan2(0.72,1.45))
			parts.append(Transform3D(slope.scaled_local(Vector3(1.62,0.06,0.06)),Vector3(x,y+1.45,z)))
			colors.append(STEEL)
	var back := depth-0.9
	var top := 1.05+(rows-1)*0.72
	piece(Vector3(back,0.035,0),Vector3(1.58,0.07,length_m),CONCRETE.darkened(0.4))
	for k in range(bays+1):
		var z := (k-bays*0.5)*bay*0.97
		var rail_height := top+3.0 if covered else top+1.0
		piece(Vector3(back,rail_height/2,z),Vector3(0.14,rail_height,0.14),STEEL)
		if covered:
			piece(Vector3((back-1.1)/2.0,top+2.84,z),Vector3(back+1.1,0.23,0.16),STEEL)
			var brace := Basis(Vector3.BACK,deg_to_rad(32.0)).scaled_local(Vector3(2.6,0.16,0.15))
			parts.append(Transform3D(brace,Vector3(back-1.0,top+2.11,z)))
			colors.append(STEEL)
		if open and k<bays:
			var run := bay*0.97
			var diagonal := Basis(Vector3.RIGHT,-atan2(top-0.5,run))
			parts.append(Transform3D(diagonal.scaled_local(Vector3(0.12,0.12,Vector2(run,top-0.5).length())),Vector3(back,top*0.5,z+run*0.5)))
			colors.append(STEEL)
		piece(Vector3(-0.67,1.55,z),Vector3(0.08,1.0,0.08),STEEL)
	piece(Vector3(-0.67,2.03,0),Vector3(0.09,0.09,length_m),STEEL)
	piece(Vector3(back,top+1.0,0),Vector3(0.10,0.10,length_m),STEEL)
	if covered:
		piece(Vector3(depth*0.5-0.8,top+3.03,0),Vector3(depth+0.7,0.18,length_m),Color("#d9d8ce"))
		piece(Vector3(depth*0.5-0.8,top+2.91,0),Vector3(depth+0.4,0.06,length_m-0.2),Color("#4f575e"))
		piece(Vector3(-1.02,top+2.71,0),Vector3(0.19,0.16,length_m),STEEL)
		piece(Vector3(back,top+2.83,0),Vector3(0.25,0.38,length_m),STEEL)
		piece(Vector3(-1.10,top+2.94,0),Vector3(0.16,0.34,length_m),fascia)
	if scenery!=null:
		var stand_mesh := _get_shared_boxes()
		var stand_mat: Material = stand_mesh.material
		for i in range(parts.size()):
			scenery.add(stand_mesh,transform*parts[i],stand_mat,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,colors[i],0.0,-1.0,false)
		var seated_mesh := _get_shared_seated()
		var crowd_mat: Material = seated_mesh.surface_get_material(0)
		for i in range(people.size()):
			scenery.add(seated_mesh,transform*people[i],crowd_mat,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,shirts[i],0.0,420.0,false)
	else:
		add_batch(_get_shared_boxes(),parts,colors,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,0.0,0.0)
		add_batch(_get_shared_seated(),people,shirts,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,420.0,30.0)
	parts.clear()
	colors.clear()
	people.clear()
	shirts.clear()

func add_batch(mesh: Mesh,poses: Array[Transform3D],tints: Array[Color],shadows := GeometryInstance3D.SHADOW_CASTING_SETTING_ON,range_end := 0.0,range_margin := 0.0) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in range(poses.size()):
		batch.set_instance_transform(i,poses[i])
		batch.set_instance_color(i,tints[i])
	var item := MultiMeshInstance3D.new()
	item.multimesh = batch
	item.cast_shadow = shadows
	if range_end>0.0:
		item.visibility_range_end = range_end
		item.visibility_range_end_margin = range_margin
	add_child(item)
