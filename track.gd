extends Node3D

# Coordinates are measured in metres along the road and to the driver's right.
const HALF_WIDTH := 8.5
const START := 34.0
const TURN_IN := 174.0
const FINISH := 400.0
const LINE := 63.0
const STEP := 2.0
var length_m := 0.0
var speed_limits := PackedFloat32Array()
var centres := PackedVector3Array()
var headings := PackedFloat32Array()
var batches := {}
var materials := {}

func _ready() -> void:
	var point := Vector3.ZERO
	var heading := 0.0
	for i in range(235):
		centres.append(point)
		headings.append(heading)
		var s := i * STEP
		var curve := 0.0
		if s >= TURN_IN and s < 212.0:
			curve = 1.0 / 25.0
		elif s >= 265.0 and s < 321.0:
			curve = -1.0 / 77.0
		var mid := heading + curve * STEP * 0.5
		point += Vector3(sin(mid), 0, -cos(mid)) * STEP
		heading += curve * STEP
	close_loop()
	build_road()
	build_scenery()

func close_loop() -> void:
	var path := Curve3D.new()
	var last := centres[centres.size()-1]
	var h := headings[headings.size()-1]
	path.add_point(last, Vector3.ZERO, Vector3(sin(h),0,-cos(h))*48)
	path.add_point(Vector3(292,0,-380),Vector3(-45,0,-12),Vector3(44,0,12))
	path.add_point(Vector3(342,0,-253),Vector3(0,0,-45),Vector3(0,0,49))
	path.add_point(Vector3(314,0,-152),Vector3(29,0,-27),Vector3(-11,0,11))
	path.add_point(Vector3(285,0,-106),Vector3(0,0,-20),Vector3(0,0,20))
	path.add_point(Vector3(300,0,-62),Vector3(0,0,-18),Vector3(0,0,24))
	path.add_point(Vector3(227,0,56),Vector3(26,0,-30),Vector3(-34,0,38))
	path.add_point(Vector3(83,0,113),Vector3(43,0,0),Vector3(-49,0,0))
	path.add_point(Vector3.ZERO,Vector3(0,0,53),Vector3.ZERO)
	var metres := path.get_baked_length()
	var count := ceili(metres/STEP)
	for i in range(1,count+1):
		var station := metres*i/count
		centres.append(path.sample_baked(station,true))
		var heading := path.sample_baked(minf(station+0.5,metres))-path.sample_baked(maxf(station-0.5,0))
		headings.append(atan2(heading.x,-heading.z))
	headings[headings.size()-1] = 0.0
	length_m = (centres.size()-1)*STEP
	# Braking begins before each bend according to the grip needed at its apex.
	var segments := centres.size()-1
	speed_limits.resize(segments)
	for i in range(segments):
		var bend := absf(angle_difference(headings[posmod(i-2,segments)],headings[(i+2)%segments]))/(4*STEP)
		speed_limits[i] = clampf(sqrt(6.4/maxf(bend,0.001)),10,41)
	for i in range(segments*2-1,-1,-1):
		var j := i%segments
		var next := speed_limits[(j+1)%segments]
		speed_limits[j] = minf(speed_limits[j],sqrt(next*next+2*5.8*STEP))

func has_curb(station: float) -> bool:
	var s := fposmod(station,length_m)
	return (s>=156 and s<224) or (s>=264 and s<326) or (s>460 and target_speed(s)<20)

func target_speed(s: float) -> float:
	return speed_limits[floori(fposmod(s,length_m)/STEP)]

func road(s: float, lane := 0.0) -> Vector3:
	var t := fposmod(s,length_m)/STEP
	var i := int(t)
	var h := lerp_angle(headings[i], headings[i+1], t-i)
	return centres[i].lerp(centres[i+1], t-i) + Vector3(cos(h), 0, sin(h)) * lane

func direction(s: float) -> Vector3:
	return (road(s + 0.5) - road(s - 0.5)).normalized()

func progress(position_3d: Vector3, previous: float) -> float:
	var p := Vector2(position_3d.x, position_3d.z)
	var centre_index := floori(previous / STEP)
	var best := INF
	var result := previous
	for raw in range(centre_index-6,centre_index+7):
		var i := posmod(raw,centres.size()-1)
		var a := Vector2(centres[i].x, centres[i].z)
		var delta := Vector2(centres[i+1].x, centres[i+1].z) - a
		var f := clampf((p-a).dot(delta) / delta.length_squared(), 0, 1)
		var d := p.distance_squared_to(a + delta*f)
		if d < best:
			best = d
			result = (raw+f)*STEP
	return result

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.87
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[color] = m
	return materials[color]

func ribbon(s: float, end: float, left: float, right: float, height: float, color: Color) -> void:
	if not batches.has(color):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material(color))
		batches[color] = surface
	var st: SurfaceTool = batches[color]
	var lift := Vector3.UP * height
	var a := road(s,left) + lift
	var b := road(s,right) + lift
	var c := road(end,left) + lift
	var d := road(end,right) + lift
	for v in [a,b,c,b,d,c]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)

func block(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material(color)
	item.mesh = mesh
	item.position = pos
	add_child(item)
	return item

func build_road() -> void:
	block(Vector3(1050, 1, 1050), Vector3(0,-0.535,-100), Color("#939b66"))
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1050,1,1050)
	shape.shape = box
	shape.position = Vector3(0,-0.5,-100)
	ground.add_child(shape)
	add_child(ground)
	var chalk := Color("#f2f0d8")
	for i in range(centres.size()-1):
		var s := i * STEP
		ribbon(s,s+STEP,-HALF_WIDTH,HALF_WIDTH,0.012,Color("#454953"))
		for side in [-1.0, 1.0]:
			ribbon(s,s+STEP,side*(HALF_WIDTH-0.18),side*HALF_WIDTH,0.022,chalk)
			if has_curb(s):
				var curb := chalk if i % 4 < 2 else Color("#e66c4e")
				ribbon(s,s+STEP,side*HALF_WIDTH,side*(HALF_WIDTH+1.05),0.024,curb)
		if s >= 148 and s < 228:
			ribbon(s,s+STEP,-19,-HALF_WIDTH-1.1,0.006,Color("#c5ac85"))
	for i in range(6):
		var s := START + (i/2)*8.0
		var lane := -2.4 if i%2==0 else 2.4
		if i%2==1:
			s += 2.8
		ribbon(s+1.9,s+2.05,lane-1.2,lane+1.2,0.028,chalk)
		for side in [-1.0,1.0]:
			ribbon(s+0.9,s+2.0,lane+side*1.2,lane+side*1.2+0.1,0.028,chalk)
	ribbon(FINISH,FINISH+0.35,-HALF_WIDTH,HALF_WIDTH,0.027,Color("#dfac60"))
	for k in range(24):
		for row in range(2):
			var s := LINE + row*0.7
			var x := -HALF_WIDTH + k*HALF_WIDTH/12.0
			var color := chalk if (k+row)%2==0 else Color("#20232b")
			ribbon(s,s+0.7,x,x+HALF_WIDTH/12.0,0.03,color)
	for surface: SurfaceTool in batches.values():
		var strip := MeshInstance3D.new()
		surface.index()
		strip.mesh = surface.commit()
		add_child(strip)
	batches.clear()
	var start := -1
	for i in range(centres.size()):
		var station := roundi(i*STEP)
		if i<centres.size()-1 and has_curb(station):
			if start<0: start = station
		elif start>=0:
			curb_collision(start,station,-1.0)
			curb_collision(start,station,1.0)
			start = -1

func curb_collision(start: int, end: int, side: float) -> void:
	# The bevel rises 4 cm across the painted strip. One mesh covers each
	# continuous curb so wheel rays cross the joins without hitting end caps.
	var triangles := PackedVector3Array()
	for s in range(start,end,2):
		var near_h := 0.0 if s==start else 0.04
		var far_h := 0.0 if s+2==end else 0.04
		for strip in range(2):
			var left := side*(HALF_WIDTH+strip*0.52)
			var right := side*(HALF_WIDTH+(strip+1)*0.52)
			var a := road(s,left)+Vector3.UP*(near_h if strip==1 else 0.001)
			var b := road(s,right)+Vector3.UP*(near_h if strip==0 else 0.001)
			var c := road(s+2,left)+Vector3.UP*(far_h if strip==1 else 0.001)
			var d := road(s+2,right)+Vector3.UP*(far_h if strip==0 else 0.001)
			triangles.append_array(PackedVector3Array([a,c,b,b,c,d] if side>0 else [a,b,c,b,d,c]))
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(triangles)
	var shape := CollisionShape3D.new()
	shape.shape = mesh
	var body := StaticBody3D.new()
	body.add_child(shape)
	add_child(body)

func sign_at(s: float, lane: float, caption: String, width: float, height: float) -> void:
	var sign_root := Node3D.new()
	add_child(sign_root)
	sign_root.position = road(s,lane)
	sign_root.rotation.y = atan2(-direction(s).x,-direction(s).z)
	var plate := block(Vector3(width,height,0.20),Vector3.ZERO,Color("#193436"))
	plate.reparent(sign_root,false)
	plate.position.y = 1.1+height*0.5
	var post := block(Vector3(0.16,1.3,0.18),Vector3.ZERO,Color("#717974"))
	post.reparent(sign_root,false)
	post.position.y = 0.6
	var label := Label3D.new()
	label.text = caption
	label.font_size = 68
	label.pixel_size = height/100.0
	label.modulate = Color("#fff4ce")
	label.outline_size = 0
	plate.add_child(label)
	label.position.z = 0.12

func build_scenery() -> void:
	build_start_bridge()
	for distance in [100, 50, 25]:
		sign_at(TURN_IN-distance, -10.4, str(distance), 3.2, 1.55)
	sign_at(149, 14, "CIMA   /   01", 11, 2.1)
	sign_at(FINISH, -11, "S1", 3.0, 1.4)
	sign_at(length_m*0.53, -12, "PINE RIDGE", 8, 1.55)
	sign_at(length_m*0.69, 12, "THE ESSES", 7, 1.55)
	sign_at(length_m-102, 12, "HOME TURN", 8, 1.55)
	for i in range(7):
		var garage := block(Vector3(7.5,3.6,5.0),road(23+i*8,19)+Vector3.UP*1.8,Color("#d3c4a4"))
		garage.rotation.y = PI*0.5
		block(Vector3(5.6,0.23,7.8),garage.position+Vector3.UP*1.92,Color("#356f69"))
		block(Vector3(0.15,2.5,5.6),garage.position+Vector3(-2.52,-0.60,0),Color("#475d59"))
	# A stepped spectator stand marks the outside of the first turn.
	for i in range(5):
		block(Vector3(27,1.0+i*0.65,2.2),road(184,-24-i*2.1)+Vector3.UP*(0.5+i*0.325),Color("#bec5ae"))
	for i in range(12):
		var p := road(156+i*5.0,-20)
		var fence := block(Vector3(0.8,0.95,4.8),p+Vector3.UP*0.475,Color("#f0dfb5") if i%2==0 else Color("#387670"))
		fence.rotation.y = atan2(-direction(156+i*5.0).x,-direction(156+i*5.0).z)
		fence.create_convex_collision()
	var rng := RandomNumberGenerator.new()
	rng.seed = 831
	var trees: Array[Transform3D] = []
	for i in range(360):
		var s := rng.randf_range(3,length_m)
		var side := -1.0 if i%2==0 else 1.0
		var offset := side*rng.randf_range(23,91)
		if s>150 and s<231 and side<0 or s>120 and s<240 and side>0:
			continue
		var height := rng.randf_range(4.0,10.0)
		var location := road(s,offset)
		var too_close := false
		for j in range(0,centres.size(),5):
			if centres[j].distance_squared_to(location)<24.0*24.0:
				too_close = true
				break
		if too_close:
			continue
		var tree_scale := Vector3(height*0.42,height,height*0.42)
		trees.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(tree_scale),road(s,offset)+Vector3.UP*(height*0.48)))
	var pine := CylinderMesh.new()
	pine.top_radius = 0
	pine.bottom_radius = 0.49
	pine.height = 1
	pine.radial_segments = 7
	pine.rings = 0
	pine.material = material(Color("#426e5d"))
	var grove := MultiMesh.new()
	grove.transform_format = MultiMesh.TRANSFORM_3D
	grove.use_colors = true
	grove.mesh = pine
	grove.instance_count = trees.size()
	for i in range(trees.size()):
		grove.set_instance_transform(i,trees[i])
		var tint := rng.randf_range(0.74,1)
		grove.set_instance_color(i,Color(tint,tint,0.94))
	pine.material.vertex_color_use_as_albedo = true
	var forest := MultiMeshInstance3D.new()
	forest.multimesh = grove
	add_child(forest)
	for i in range(46):
		var angle := TAU*i/46
		var peak := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.radial_segments = 6
		cone.rings = 0
		cone.top_radius = 0
		cone.bottom_radius = rng.randf_range(65,145)
		cone.height = rng.randf_range(50,118)
		cone.material = material(Color("#738b80") if i%2==0 else Color("#91a297"))
		peak.mesh = cone
		peak.position = Vector3(140+sin(angle)*650,cone.height*0.42,-125+cos(angle)*650)
		add_child(peak)

func build_start_bridge() -> void:
	var s := 63.0
	var ink := Color("#224843")
	for side in [-1.0,1.0]:
		block(Vector3(0.65,6.0,0.8),road(s,side*9.9)+Vector3.UP*3.0,ink)
		block(Vector3(1.05,0.9,1.2),road(s,side*9.9)+Vector3.UP*0.45,Color("#c7c5ab"))
	block(Vector3(20.5,1.3,1.0),road(s)+Vector3.UP*6.0,ink)
	block(Vector3(20.5,0.12,1.04),road(s)+Vector3.UP*5.35,Color("#e6af51"))
	var title := Label3D.new()
	title.text = "C I M A     /     G R A N D   P R I X"
	title.font_size = 60
	title.pixel_size = 0.0105
	title.outline_size = 0
	title.modulate = Color("#fff4d3")
	title.position = road(s)+Vector3(0,6.05,0.52)
	add_child(title)
