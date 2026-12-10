extends Node3D

var lighting := Environment.new()

func _ready() -> void:
	# A studio reflection card gives curved paint a long highlight as the camera moves.
	var panorama := Image.create_empty(256,128,false,Image.FORMAT_RGB8)
	panorama.fill(Color("#414a51"))
	panorama.fill_rect(Rect2i(24,32,90,7),Color("#fff0d8"))
	panorama.fill_rect(Rect2i(158,38,62,5),Color("#c4e4ef"))
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = ImageTexture.create_from_image(panorama)
	lighting.sky = Sky.new()
	lighting.sky.sky_material = sky_mat
	lighting.background_mode = Environment.BG_COLOR
	lighting.background_color = Color("#293036")
	lighting.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color("#b7c4ce")
	lighting.ambient_light_energy = 0.8
	# A soft bloom round the light bars on High graphics (race.gd apply_grade() turns it on).
	# The threshold was set by eye in the Compatibility renderer: the bars get a soft halo and
	# the paint only a faint lift.
	lighting.glow_enabled = false
	lighting.glow_normalized = true
	lighting.glow_intensity = 0.6
	lighting.glow_strength = 0.9
	lighting.glow_bloom = 0.0
	lighting.glow_hdr_threshold = 0.12
	lighting.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	lighting.set_glow_level(0,0.0)
	lighting.set_glow_level(1,0.6)
	lighting.set_glow_level(2,1.0)
	lighting.set_glow_level(3,0.6)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = preload("res://src/race/showroom_floor.gdshader")
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(46,46)
	floor_mesh.material = floor_mat
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	add_child(floor_node)
	var fade := Gradient.new()
	fade.set_color(0,Color(0,0,0,0.84))
	fade.set_color(1,Color(0,0,0,0))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1.0,0.5)
	var shade := StandardMaterial3D.new()
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_texture = texture
	var patch := PlaneMesh.new()
	patch.size = Vector2(3.6,6.3)
	patch.material = shade
	var shadow := MeshInstance3D.new()
	shadow.mesh = patch
	shadow.position.y = 0.008
	add_child(shadow)
	for wall in range(4):
		var section := Node3D.new()
		add_child(section)
		section.rotation.y = wall*PI*0.5
		panel(section,Vector3(0,3,-10),Vector3(20,6,0.20),Color("#333d44"))
		panel(section,Vector3(0,0.36,-9.84),Vector3(20,0.68,0.16),Color("#20282e"))
		panel(section,Vector3(0,3.85,-9.82),Vector3(16,0.10,0.12),Color("#b9cbd1"),true)
		for joint in [-6,-2,2,6]:
			panel(section,Vector3(joint,2.15,-9.85),Vector3(0.035,3.0,0.06),Color("#20282e"))
	for side: float in [-1,1]:
		var light := SpotLight3D.new()
		add_child(light)
		light.position = Vector3(side*3.1,4.5,side*1.5)
		light.look_at(to_global(Vector3.UP*0.5))
		light.light_color = Color("#fff0d5") if side>0 else Color("#cfebff")
		light.light_energy = 4.0
		light.spot_attenuation = 0.65
		light.spot_range = 12
		light.spot_angle = 55
	hide()

func panel(parent: Node3D,at: Vector3,dimensions: Vector3,color: Color,lit := false) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if lit: material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var box := BoxMesh.new()
	box.size = dimensions
	box.material = material
	var item := MeshInstance3D.new()
	item.mesh = box
	item.position = at
	parent.add_child(item)
