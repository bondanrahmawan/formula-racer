extends Node3D

# The podium after a race: the top three drivers (one or two in a small field) on stepped
# blocks with their cars parked in front, set in the showroom bay. The steps rise, the
# drivers step up, confetti falls and the winner lifts the trophy while the camera sweeps in.
# Driver of the Day opens with a close-up of the recipient's car on its own.
# The championship finale uses the same stage for the season's top three: gold trim, their
# points, a bigger trophy and a longer show. It runs while the tree is paused; any key,
# button or click skips it. done fires at the end.
signal done

const Teams := preload("res://src/data/team_grid.gd")
const Body := preload("res://src/car/car_body.gd")
const Car := preload("res://src/car/car.gd")
const DURATION := 6.5
const FINALE_DURATION := 9.0
const AWARD_DURATION := 3.8
# Skipping is ignored this soon after the start, so a key still held from the race does not.
const SKIP_AFTER := 0.45
# Step order across the stage from the left: second, first, third.
const STEP_X := [0.0,-2.05,2.05]
const STEP_HEIGHT := [1.15,0.8,0.55]
const STEP_SIZE := Vector2(2.0,1.7)
const STEP_Z := -6.0
const RISE_AT := [0.7,0.45,0.2]
const RISE_TIME := 0.6
const CHEER_AT := 1.7
const CARS_Z := -1.2
# Metal bands along the top of the steps, first to third: gold, silver, bronze.
const PLACE_COLOURS := [Color("#e8b54a"),Color("#a9b3bc"),Color("#b8733f")]
# Second and third spray champagne at the winner just after the trophy goes up.
const SPRAY_FROM := CHEER_AT+0.4
const SPRAY_TO := CHEER_AT+2.4
# Photographers' flashes at the edges of the stage once the drivers are up, a few a second.
const FLASHES := 5
const FLASH_LENGTH := 0.07
# The camera circles this point while it closes in.
const FOCUS := Vector3(0,1.55,STEP_Z)
# The still behind the results: its field of view, how wide a stage it fits beside the table,
# and the camera's height above the focus and where it aims.
const FOV_STILL := 44.0
const STILL_HALF_WIDTH := 4.6
const STILL_RISE := 3.2
const STILL_AIM := 0.0
const STILL_MAX_REACH := 15.0

var playing := false
var clock := 0.0
var camera: Camera3D
var ceremony: Node3D
var award_car: Node3D
var award_layer: CanvasLayer
var award_name: Label
var award_detail: Label
var steps: Array[Node3D] = []
var figures: Array[Node3D] = []
var arms: Array = []
var trophy: Node3D
var cars: Array[Node3D] = []
var name_tags: Array[Label3D] = []
var title: Label3D
var subtitle: Label3D
var confetti: CPUParticles3D
var cheer: AudioStreamPlayer
var cheer_gain := 1.0
const TrackAudio := preload("res://src/race/track_audio.gd")
var cork: AudioStreamPlayer
var fizz: AudioStreamPlayer
var fade: ColorRect
var fade_layer: CanvasLayer
# Saving a clean picture while the podium plays: F12 or controller Y. The hint in the corner
# names the keys and is hidden for the picture; pad picks the controller's names.
var pad := false
var hint_layer: CanvasLayer
var hint: Label
var note_until := -1.0
var taking := false
# Where pictures go (empty: a Formula Racer folder in Pictures), and the file name's start.
var picture_dir := ""
var picture_name := "podium"
var second_burst := false
var third_burst := false
# Whether this show is the championship finale, and its length.
var finale := false
var duration := DURATION
var board_mat: StandardMaterial3D
var checker: StandardMaterial3D
var gold_strip: StandardMaterial3D
var strips: Array[MeshInstance3D] = []
var party_colours := Gradient.new()
var gold_colours := Gradient.new()
var key: SpotLight3D
var cheer_started := false
var built := false
var prepared_entries: Array = []
var font: Font
var sprays: Array[CPUParticles3D] = []
var spraying := false
var bottle: CylinderMesh
var spray_drop: QuadMesh
var flashes: Array[MeshInstance3D] = []
var flash_ends: Array[float] = []
var next_flash := 0.0
var flash_rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

func build() -> void:
	if built: return
	built = true
	font = load("res://assets/ui_font.tres")
	ceremony = Node3D.new()
	add_child(ceremony)
	var step_mat := material(Color("#e6e9eb"),0.45)
	for place in range(3):
		var step := Node3D.new()
		step.position = Vector3(STEP_X[place],0,STEP_Z)
		ceremony.add_child(step)
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(STEP_SIZE.x,STEP_HEIGHT[place],STEP_SIZE.y)
		box.material = step_mat
		block.mesh = box
		block.position.y = STEP_HEIGHT[place]*0.5
		step.add_child(block)
		var band := MeshInstance3D.new()
		var band_box := BoxMesh.new()
		band_box.size = Vector3(STEP_SIZE.x+0.04,0.14,STEP_SIZE.y+0.04)
		var metal := material(PLACE_COLOURS[place],0.28)
		metal.metallic = 0.85
		band_box.material = metal
		band.mesh = band_box
		band.position.y = STEP_HEIGHT[place]-0.07
		step.add_child(band)
		var number := label(str(place+1),220)
		number.modulate = Color("#132c30")
		number.position = Vector3(0,STEP_HEIGHT[place]*0.5,STEP_SIZE.y*0.5+0.01)
		step.add_child(number)
		steps.append(step)
	# The backdrop: a dark board with a chequered strip along its top and foot.
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(11.0,5.6,0.2)
	board_mat = material(Color("#14262c"),0.7)
	board_mesh.material = board_mat
	board.mesh = board_mesh
	board.position = Vector3(0,3.1,STEP_Z-2.6)
	ceremony.add_child(board)
	var squares := Image.create(44,2,false,Image.FORMAT_RGB8)
	for x in range(44):
		for y in range(2):
			squares.set_pixel(x,y,Color.WHITE if (x+y)%2==0 else Color("#101416"))
	checker = StandardMaterial3D.new()
	checker.albedo_texture = ImageTexture.create_from_image(squares)
	checker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	checker.roughness = 0.6
	for y in [5.68,0.52]:
		var strip := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(11.0,0.5)
		quad.material = checker
		strip.mesh = quad
		strip.position = Vector3(0,y,STEP_Z-2.49)
		ceremony.add_child(strip)
		strips.append(strip)
	gold_strip = material(Color("#e8b54a"),0.25)
	gold_strip.metallic = 0.8
	title = Label3D.new()
	title.font = font
	title.font_size = 150
	title.pixel_size = 0.006
	title.outline_size = 0
	title.modulate = Color("#fff2d2")
	title.position = Vector3(0,4.85,STEP_Z-2.48)
	ceremony.add_child(title)
	subtitle = Label3D.new()
	subtitle.font = font
	subtitle.font_size = 80
	subtitle.pixel_size = 0.006
	subtitle.outline_size = 0
	subtitle.modulate = Color("#ffcb64")
	subtitle.position = Vector3(0,4.2,STEP_Z-2.48)
	ceremony.add_child(subtitle)
	key = SpotLight3D.new()
	ceremony.add_child(key)
	key.position = Vector3(0,7.5,STEP_Z+5.5)
	key.look_at(to_global(Vector3(0,1.2,STEP_Z)))
	key.light_color = Color("#fff3df")
	key.light_energy = 7.0
	key.spot_range = 16
	key.spot_angle = 38
	key.spot_attenuation = 0.5
	key.shadow_enabled = true
	# Enough bias that the flat backdrop, the steps and the car bodies shade without striping.
	key.shadow_bias = 0.12
	key.shadow_normal_bias = 2.0
	# Confetti from above the steps, in a spread of bright colours.
	var paper := QuadMesh.new()
	paper.size = Vector2(0.07,0.04)
	var paper_mat := StandardMaterial3D.new()
	paper_mat.vertex_color_use_as_albedo = true
	paper_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paper_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.material = paper_mat
	confetti = CPUParticles3D.new()
	confetti.mesh = paper
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = 260
	confetti.lifetime = 4.5
	confetti.explosiveness = 0.85
	confetti.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	confetti.emission_box_extents = Vector3(3.2,0.2,0.6)
	confetti.position = Vector3(0,5.2,STEP_Z+0.4)
	confetti.direction = Vector3.UP
	confetti.spread = 70
	confetti.initial_velocity_min = 1.5
	confetti.initial_velocity_max = 4.0
	confetti.gravity = Vector3(0,-2.6,0)
	confetti.damping_min = 0.8
	confetti.damping_max = 1.6
	confetti.angle_min = 0
	confetti.angle_max = 360
	confetti.angular_velocity_min = -540
	confetti.angular_velocity_max = 540
	party_colours.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	party_colours.offsets = PackedFloat32Array([0.0,0.2,0.4,0.6,0.8])
	party_colours.colors = PackedColorArray([Color("#ffcb64"),Color("#ff5a4a"),Color("#59bcff"),Color("#fff2d2"),Color("#7be08c")])
	# The finale's confetti is gold, silver and white.
	gold_colours.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	gold_colours.offsets = PackedFloat32Array([0.0,0.4,0.7])
	gold_colours.colors = PackedColorArray([Color("#ffcb64"),Color("#fff2d2"),Color("#c9ced3")])
	confetti.color_initial_ramp = party_colours
	ceremony.add_child(confetti)
	build_celebration()
	cheer = AudioStreamPlayer.new()
	add_child(cheer)
	cork = AudioStreamPlayer.new()
	add_child(cork)
	fizz = AudioStreamPlayer.new()
	add_child(fizz)
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 2
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_layer.add_child(fade)
	fade_layer.visible = false
	add_child(fade_layer)
	hint_layer = CanvasLayer.new()
	hint_layer.layer = 2
	hint = Label.new()
	hint.add_theme_font_override("font",font)
	hint.add_theme_font_size_override("font_size",17)
	hint.add_theme_color_override("font_color",Color("#fff2d2"))
	hint.add_theme_color_override("font_outline_color",Color("#132c30"))
	hint.add_theme_constant_override("outline_size",6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -28
	hint.offset_bottom = -22
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_layer.add_child(hint)
	hint_layer.visible = false
	add_child(hint_layer)

func material(colour: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = roughness
	return mat

func label(text: String, size: int) -> Label3D:
	var tag := Label3D.new()
	tag.font = font
	tag.text = text
	tag.font_size = size
	tag.pixel_size = 0.004
	tag.outline_size = 0
	return tag

# entries: up to three {team, name} in finishing order, with points for the finale. view is
# the camera the podium moves. An award {team, name, start, finish} opens the race show.
# Stage one place at a time behind the finish camera. A late change of
# order invalidates the prepared figures before the ceremony becomes visible.
func prepare_step(settled: bool, standings: Callable) -> bool:
	if playing: return false
	if not built:
		build()
		return true
	if award_layer==null:
		build_award_card()
		return true
	if not settled: return false
	if prepared_entries.is_empty():
		prepared_entries = standings.call()
		if prepared_entries.is_empty(): return false
		clear_field()
	if figures.size()>=prepared_entries.size(): return false
	add_place(prepared_entries[figures.size()],figures.size())
	return true

func add_place(entry: Dictionary, place: int) -> void:
	var team: int = entry.team
	var figure := driver_figure(team,place==0)
	figure.position = Vector3(STEP_X[place],STEP_HEIGHT[place],STEP_Z)
	figure.scale = Vector3.ONE*0.001
	figure.visible = false
	ceremony.add_child(figure)
	figures.append(figure)
	if place>0:
		var pair: Array = arms[place]
		var outer := 1.0 if place==2 else -1.0
		hand_bottle(pair[0 if outer>0 else 1],outer)
	var caption := str(entry.name)
	if entry.has("points"): caption += "   ·   %d pts" % int(entry.points)
	var tag := label(caption,72)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.outline_size = 14
	tag.modulate = Color("#fff2d2")
	tag.outline_modulate = Color("#132c30")
	# The text grows upward from just above the head, so a second line clears the helmet.
	tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tag.position = tag_spot(place)
	tag.visible = false
	ceremony.add_child(tag)
	name_tags.append(tag)
	var car := parked_car(team)
	# Fanned out in front of the steps, noses toward the camera.
	car.position = Vector3(STEP_X[place]*1.75,0.03,CARS_Z-(0.0 if place==0 else 0.6))
	car.rotation.y = -STEP_X[place]*0.11
	ceremony.add_child(car)
	cars.append(car)

func play(entries: Array, view: Camera3D, heading: String, note: String, cheer_stream: AudioStream, gain: float, is_finale := false, award: Dictionary = {}) -> void:
	build()
	if prepared_entries.is_empty() or entries!=prepared_entries: clear_field()
	finale = is_finale
	picture_name = heading.to_lower().validate_filename().replace(" ","-")
	note_until = -1.0
	taking = false
	hint_layer.visible = true
	confetti.preprocess = 0.0
	duration = FINALE_DURATION if finale else DURATION
	board_mat.albedo_color = Color("#191712") if finale else Color("#14262c")
	for strip in strips: strip.material_override = gold_strip if finale else null
	title.modulate = Color("#ffcb64") if finale else Color("#fff2d2")
	subtitle.modulate = Color("#fff2d2") if finale else Color("#ffcb64")
	key.light_color = Color("#ffe2b0") if finale else Color("#fff3df")
	confetti.color_initial_ramp = gold_colours if finale else party_colours
	confetti.amount = 360 if finale else 260
	# The finale's banner text sits higher and smaller, above the champion's tag.
	title.font_size = 120 if finale else 150
	title.position.y = 5.0 if finale else 4.85
	subtitle.font_size = 64 if finale else 80
	subtitle.position.y = 4.4 if finale else 4.2
	# A second line, for the constructors' champion, takes smaller type to stay clear of the tag.
	if finale and note.contains("\n"):
		title.position.y = 5.1
		subtitle.font_size = 48
		subtitle.position.y = 4.48
	camera = view
	title.text = heading.to_upper()
	subtitle.text = note
	for place in range(3):
		steps[place].visible = place<entries.size()
		steps[place].scale.y = 0.001
	for place in range(figures.size(),entries.size()):
		add_place(entries[place],place)
	prepared_entries = []
	confetti.emitting = false
	spraying = false
	hide_flashes()
	flash_rng.seed = hash(heading+note)
	next_flash = 0.0
	cheer.stream = cheer_stream
	cheer_gain = gain*0.55
	cheer.volume_db = linear_to_db(maxf(cheer_gain,0.00001))
	clock = 0.0
	second_burst = false
	third_burst = false
	cheer_started = false
	playing = true
	fade.modulate.a = 1.0
	fade_layer.visible = true
	show()
	var award_team := int(award.get("team",-1))
	if not finale and award_team>=0 and award_team<Teams.NAMES.size():
		start_award(award_team,award)
	else:
		animate(0.0)
	hint.text = keys_hint()

func build_award_card() -> void:
	award_layer = CanvasLayer.new()
	award_layer.visible = false
	award_layer.layer = 1
	add_child(award_layer)
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0,0.58,1.0])
	shade.gradient.colors = PackedColorArray([Color("#0a111afa"),Color("#0a111ae0"),Color("#0a111a00")])
	shade.fill_to = Vector2.RIGHT
	shade.width = 128
	shade.height = 1
	var scrim := TextureRect.new()
	scrim.texture = shade
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrim.anchor_right = 0.57
	scrim.anchor_bottom = 1.0
	award_layer.add_child(scrim)
	var caption := VBoxContainer.new()
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	caption.grow_vertical = Control.GROW_DIRECTION_BOTH
	caption.offset_left = 64.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_constant_override("separation",10)
	award_layer.add_child(caption)
	var rule := ColorRect.new()
	rule.color = Color("#ffcb64")
	rule.custom_minimum_size = Vector2(54,3)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_child(rule)
	var heading := award_caption(caption,25,Color("#ffcb64"))
	heading.text = "DRIVER OF THE DAY"
	award_name = award_caption(caption,68,Color("#fff2d2"))
	award_detail = award_caption(caption,23,Color("#c6d2df"))

func award_caption(parent: Control, size: int, colour: Color) -> Label:
	var line := Label.new()
	line.add_theme_font_override("font",font)
	line.add_theme_font_size_override("font_size",size)
	line.add_theme_color_override("font_color",colour)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	return line

func start_award(team: int, award: Dictionary) -> void:
	if award_layer==null: build_award_card()
	award_name.text = str(award.name)
	# Leave the space to the right of even a long driver name for the car.
	var width := font.get_string_size(award_name.text,HORIZONTAL_ALIGNMENT_LEFT,-1,68).x
	award_name.add_theme_font_size_override("font_size",floori(68.0*minf(1.0,425.0/maxf(width,1.0))))
	var team_name: String = Teams.NAMES[team]
	var start := int(award.start)
	var finish_place := int(award.finish)
	var progress := "P%d → P%d" % [start,finish_place]
	var gained := start-finish_place
	if award_name.text.nocasecmp_to(team_name)!=0:
		award_detail.text = team_name+"   ·   "+progress
	elif gained>0:
		award_detail.text = progress+"   ·   %d %s gained" % [gained,"place" if gained==1 else "places"]
	else:
		award_detail.text = progress
	award_car = parked_car(team)
	award_car.position.y = 0.03
	add_child(award_car)
	ceremony.hide()
	award_layer.visible = true
	animate_award(0.0)

func clear_award() -> void:
	if award_car==null: return
	award_car.hide()
	award_car.queue_free()
	award_car = null
	award_layer.visible = false
	ceremony.show()

func end_award() -> void:
	clear_award()
	if note_until>=0.0: note_until = maxf(note_until-clock,0.0)
	else: hint.text = keys_hint()
	clock = 0.0
	fade_layer.visible = true
	animate(clock)

func animate_award(t: float) -> void:
	var fade_in := 1.0-smoothstep(0.0,0.35,t)
	var fade_out := smoothstep(AWARD_DURATION-0.25,AWARD_DURATION,t)
	fade.modulate.a = maxf(fade_in,fade_out)
	fade_layer.visible = fade.modulate.a>0.0
	var k := smoothstep(0.0,AWARD_DURATION,t)
	var angle := lerpf(-0.96,-1.24,k)
	var reach := lerpf(7.8,7.2,k)
	var focus := award_car.position+Vector3.UP*0.5
	camera.fov = 42.0
	camera.global_position = to_global(focus+Vector3(sin(angle)*reach,lerpf(2.6,1.85,k),cos(angle)*reach))
	camera.look_at(to_global(focus))
	# Move the car to the right of the caption, leaving the slow sweep centred on it.
	camera.global_position -= camera.global_basis.x*lerpf(2.25,2.08,k)

# Where a driver's name tag sits when they stand still on their step.
func tag_spot(place: int) -> Vector3:
	var above := 1.9
	if place==0: above = 2.55 if finale else 2.3
	return Vector3(STEP_X[place],STEP_HEIGHT[place]+above,STEP_Z)

func clear_field() -> void:
	clear_award()
	for node in figures+cars: node.queue_free()
	for tag in name_tags: tag.queue_free()
	figures.clear()
	cars.clear()
	name_tags.clear()
	sprays.clear()
	spraying = false
	arms.clear()
	trophy = null

# A driver in the team's race suit, with arms on shoulder pivots. The winner holds a trophy.
func driver_figure(team: int, winner: bool) -> Node3D:
	var figure := Node3D.new()
	var suit := material(Color(Teams.BASE[team]),0.55)
	var trim := material(Color(Teams.ACCENT[team]),0.4)
	var torso := CapsuleMesh.new()
	torso.radius = 0.21
	torso.height = 1.38
	torso.material = suit
	part(figure,torso,Vector3(0,0.69,0))
	var belt := CylinderMesh.new()
	belt.top_radius = 0.215
	belt.bottom_radius = 0.215
	belt.height = 0.09
	belt.material = trim
	part(figure,belt,Vector3(0,0.9,0))
	var helmet := SphereMesh.new()
	helmet.radius = 0.17
	helmet.height = 0.32
	helmet.material = trim
	part(figure,helmet,Vector3(0,1.52,0))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.22,0.07,0.06)
	visor.material = material(Color("#101416"),0.15)
	part(figure,visor,Vector3(0,1.53,0.14))
	var limb := CapsuleMesh.new()
	limb.radius = 0.062
	limb.height = 0.64
	limb.material = suit
	var pair := []
	for side: float in [1.0,-1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side*0.25,1.22,0)
		figure.add_child(shoulder)
		part(shoulder,limb,Vector3(0,-0.28,0))
		pair.append(shoulder)
	arms.append(pair)
	if winner:
		trophy = Node3D.new()
		var gold := material(Color("#e8b54a"),0.2)
		gold.metallic = 0.9
		var cup := CylinderMesh.new()
		cup.top_radius = 0.13
		cup.bottom_radius = 0.05
		cup.height = 0.24
		cup.material = gold
		part(trophy,cup,Vector3(0,0.2,0))
		var stem := CylinderMesh.new()
		stem.top_radius = 0.03
		stem.bottom_radius = 0.07
		stem.height = 0.14
		stem.material = gold
		part(trophy,stem,Vector3(0,0.05,0))
		trophy.position = Vector3(0,1.92,0.04)
		if finale: trophy.scale = Vector3.ONE*1.6
		trophy.visible = false
		figure.add_child(trophy)
	return figure

func part(parent: Node3D, mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)

# The team's car as the race shows it: body, wings and four wheels, without the physics.
func parked_car(team: int) -> Node3D:
	var car := Node3D.new()
	var paint := material(Color(Teams.BASE[team]),0.23)
	paint.metallic = 0.27
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.7
	var shell := MeshInstance3D.new()
	shell.mesh = Body.get_mesh(team)
	var steering := Car.Steering.build()
	steering.material_override.set_shader_parameter("trim",Color(Teams.BASE[team]))
	shell.add_child(steering)
	shell.set_surface_override_material(Body.PAINT_SURFACE,paint)
	car.add_child(shell)
	for wing: Array in [[Body.get_front_wing(team),Body.FRONT_WING_AT],[Body.get_rear_wing(team),Body.REAR_WING_AT]]:
		var piece := MeshInstance3D.new()
		piece.mesh = wing[0]
		piece.position = wing[1]
		piece.set_surface_override_material(Body.PAINT_SURFACE,paint)
		car.add_child(piece)
	var rubber := ShaderMaterial.new()
	rubber.shader = preload("res://src/car/tyre_surface.gdshader")
	var tyres: Array[CylinderMesh] = []
	for width: float in Car.TYRE_WIDTH:
		var tyre := CylinderMesh.new()
		tyre.top_radius = Car.WHEEL_RADIUS
		tyre.bottom_radius = Car.WHEEL_RADIUS
		tyre.height = width
		tyre.radial_segments = 32 if Body.detailed else 20
		tyre.rings = 0
		tyre.material = rubber
		tyres.append(tyre)
	var hub := Car.build_rim_mesh(material(Color("#1c2228"),0.65),material(Color("#9aa3ad"),0.28),Body.detailed)
	for mount in Car.MOUNTS:
		var tyre := tyres[0 if mount.z>0.0 else 1]
		var wheel := MeshInstance3D.new()
		wheel.mesh = tyre
		wheel.position = mount-Vector3(0,Car.SPRING_LENGTH,0)
		wheel.rotation.z = PI/2.0
		car.add_child(wheel)
		var rim := MeshInstance3D.new()
		rim.mesh = hub
		rim.position = wheel.position+Vector3(signf(mount.x)*(tyre.height*0.5+0.003),0,0)
		rim.rotation.z = PI/2.0
		car.add_child(rim)
	return car

func _process(dt: float) -> void:
	if not playing: return
	clock += minf(dt,0.1)
	if note_until>=0.0 and clock>=note_until:
		note_until = -1.0
		hint.text = keys_hint()
	if award_car!=null:
		if clock>=AWARD_DURATION: end_award()
		else: animate_award(clock)
		return
	animate(clock)
	if clock>=duration: finish()

func _input(event: InputEvent) -> void:
	if not playing: return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not pressed: return
	get_viewport().set_input_as_handled()
	if is_picture_key(event):
		take_picture()
	elif clock>=SKIP_AFTER:
		if award_car!=null: end_award()
		else: finish()

static func is_picture_key(event: InputEvent) -> bool:
	return (event is InputEventKey and event.physical_keycode==KEY_F12) or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_Y)

func keys_hint() -> String:
	var skip := "Skip award" if award_car!=null else "Skip"
	return ("Y  Save picture      Any other button  " if pad else "F12  Save picture      Any other key  ")+skip

# Hides the hint, waits for a frame drawn without it, then saves that frame.
func take_picture() -> void:
	if taking: return
	taking = true
	hint_layer.visible = false
	get_tree().set_group("hide_in_pictures","picture_hold",true)
	await RenderingServer.frame_post_draw
	var kind := "driver-of-the-day" if award_car!=null else ""
	var path := save_picture(get_viewport().get_texture().get_image(),kind)
	get_tree().set_group("hide_in_pictures","picture_hold",false)
	taking = false
	hint.text = ("Saved  "+path.get_file() if path!="" else "The picture could not be saved")
	note_until = clock+3.0
	hint_layer.visible = playing

# Saves a picture as a PNG named after the show, its kind ("results" for the results picture)
# and the time; returns its path, or "" when it could not be saved.
func save_picture(img: Image, kind := "") -> String:
	if img==null or img.is_empty(): return ""
	var folder := picture_dir
	if folder=="":
		folder = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
		if folder=="": folder = OS.get_user_data_dir()
		folder = folder.path_join("Formula Racer")
	if not DirAccess.dir_exists_absolute(folder) and DirAccess.make_dir_recursive_absolute(folder)!=OK: return ""
	var stamp := Time.get_datetime_string_from_system().replace("-","").replace(":","").replace("T","-")
	var file_name := picture_name+("-"+kind if kind!="" else "")
	var path := folder.path_join("%s-%s.png" % [file_name,stamp])
	var copy := 2
	while FileAccess.file_exists(path):
		path = folder.path_join("%s-%s-%d.png" % [file_name,stamp,copy])
		copy += 1
	var picture := img.duplicate() as Image
	picture.convert(Image.FORMAT_RGB8)
	if picture.save_png(path)!=OK: return ""
	return ProjectSettings.globalize_path(path)

func finish() -> void:
	if not playing: return
	if award_car!=null: end_award()
	playing = false
	hint_layer.visible = false
	done.emit()

# The moment kept for Save podium picture: every driver up, the winner's arms and trophy
# raised, confetti in the air, the camera where the show ends, and no hint or fade.
func pose_for_picture() -> void:
	hint_layer.visible = false
	fade_layer.visible = false
	if not cheer_started:
		# Skipped before the cheer: the confetti starts part-way through its fall, silently.
		cheer_started = true
		confetti.preprocess = 1.4
		confetti.restart()
		confetti.emitting = true
	second_burst = true
	third_burst = true
	animate(CHEER_AT+1.15)
	# The champagne is in the air for the picture; no stray flash in it.
	for spray in sprays:
		spray.preprocess = 0.5
		spray.restart()
		spray.emitting = true
	hide_flashes()
	aim_camera(duration)

# Hides the podium and stops its sound; the caller shows what comes next first.
func stop() -> void:
	prepared_entries = []
	playing = false
	clear_award()
	if hint_layer!=null: hint_layer.visible = false
	if camera!=null: camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	if cheer!=null: cheer.stop()
	if confetti!=null: confetti.emitting = false
	set_spraying(false)
	hide_flashes()
	if fade_layer!=null: fade_layer.visible = false
	hide()

func animate(t: float) -> void:
	fade.modulate.a = clampf(1.0-t/0.35,0.0,1.0)
	if fade.modulate.a<=0.0: fade_layer.visible = false
	for place in range(figures.size()):
		var rise := clampf((t-RISE_AT[place])/RISE_TIME,0.0,1.0)
		steps[place].scale.y = maxf(ease_back(rise),0.001)
		var figure := figures[place]
		var appear := clampf((t-RISE_AT[place]-RISE_TIME)/0.3,0.0,1.0)
		figure.visible = appear>0.0
		figure.scale = Vector3.ONE*maxf(ease_back(appear),0.001)
		name_tags[place].visible = appear>=1.0
		var cheering := t>=CHEER_AT
		var pair: Array = arms[place]
		var base := Vector3(STEP_X[place],STEP_HEIGHT[place],STEP_Z)
		if place==0:
			var lift := smoothstep(CHEER_AT,CHEER_AT+0.35,t)
			var pump := sin((t-CHEER_AT)*9.0)*0.1 if cheering else 0.0
			pair[0].rotation.z = lerpf(0.12,PI-0.32,lift)+pump
			pair[1].rotation.z = -pair[0].rotation.z
			var hop := absf(sin((t-CHEER_AT)*5.5))*0.26 if cheering and t<duration-0.8 else 0.0
			figure.position = base+Vector3.UP*hop
			if trophy!=null: trophy.visible = lift>0.6
		else:
			var wave := smoothstep(CHEER_AT+0.2,CHEER_AT+0.5,t)
			var swing := sin((t-CHEER_AT)*7.0+place)*0.35 if cheering else 0.0
			var outer := 1.0 if place==2 else -1.0
			# The arm on the outside waves; the other hangs by the side.
			pair[0 if outer>0 else 1].rotation.z = outer*lerpf(0.12,2.3+swing,wave)
			pair[1 if outer>0 else 0].rotation.z = -outer*0.12
			figure.position = base
			figure.rotation.y = -outer*0.18
		# The finale's champion holds the bigger trophy and the tags stay still, clear of the banner.
		name_tags[place].position = tag_spot(place)+(Vector3.ZERO if finale else figure.position-base)
	if t>=CHEER_AT and not cheer_started:
		cheer_started = true
		confetti.restart()
		confetti.emitting = true
		if cheer.stream!=null and DisplayServer.get_name()!="headless": cheer.play()
	if t>=CHEER_AT+1.9 and not second_burst:
		second_burst = true
		confetti.restart()
		confetti.emitting = true
	if finale and t>=CHEER_AT+3.8 and not third_burst:
		third_burst = true
		confetti.restart()
		confetti.emitting = true
	set_spraying(t>=SPRAY_FROM and t<SPRAY_TO)
	update_flashes(t)
	# The cheer fades over the last 1.2 s.
	if fizz.playing: fizz.volume_db = linear_to_db(maxf(cheer_gain*0.5*smoothstep(SPRAY_TO,SPRAY_TO-0.8,t),0.00001))
	if cheer.playing: cheer.volume_db = linear_to_db(maxf(cheer_gain*clampf((duration-t)/1.2,0.0,1.0),0.00001))
	if camera!=null: aim_camera(t)

# The camera starts wide and high off to the left, then closes in and drifts round to the right.
func aim_camera(t: float) -> void:
	var k := 1.0-pow(1.0-clampf(t/duration,0.0,1.0),3.0)
	var angle := lerpf(-0.5,0.16,k)
	var reach := lerpf(13.5,9.8 if finale else 10.8,k)
	var height := lerpf(4.8,3.6,k)
	camera.fov = 44
	camera.global_position = to_global(FOCUS+Vector3(sin(angle)*reach,height-FOCUS.y,cos(angle)*reach))
	camera.look_at(to_global(FOCUS+Vector3.UP*lerpf(-0.2,0.55,k)))

# The still behind the results: the camera stands square to the stage and its lens is shifted
# so the whole podium sits in the part of the screen right of the results. covered is the share
# of the screen's width the results take from the left.
func frame_beside(covered: float) -> void:
	if camera==null: return
	var aspect := 16.0/9.0
	var screen := camera.get_viewport().get_visible_rect().size
	if screen.y>0: aspect = screen.x/screen.y
	var half_height := tan(deg_to_rad(FOV_STILL)*0.5)
	# Back far enough that the steps and the name tags fit the width left beside the results;
	# the finale's tags carry points and are wider.
	var share := maxf(1.0-covered,0.2)*aspect
	var half_width := STILL_HALF_WIDTH+(0.5 if finale else 0.0)
	var reach := maxf(half_width/(share*half_height),9.0)
	# The bay's front wall is 16 m from the focus; past STILL_MAX_REACH a wider table or a narrow
	# window widens the lens instead of backing the camera through it.
	if reach>STILL_MAX_REACH:
		reach = STILL_MAX_REACH
		half_height = half_width/(share*reach)
	camera.global_position = to_global(FOCUS+Vector3(0,STILL_RISE,reach))
	camera.look_at(to_global(FOCUS+Vector3.UP*STILL_AIM))
	var size := 2.0*camera.near*half_height
	camera.set_frustum(size,Vector2(-covered*size*aspect*0.5,0),camera.near,camera.far)

# Overshoots a little before settling, for the steps and the drivers popping up.
static func ease_back(x: float) -> float:
	if x<=0.0: return 0.0
	if x>=1.0: return 1.0
	var c := 1.6
	return 1.0+(c+1.0)*pow(x-1.0,3.0)+c*pow(x-1.0,2.0)

# The bottle, the spray's droplet and the pool of photographers' flashes, shared by every show.
func build_celebration() -> void:
	bottle = CylinderMesh.new()
	bottle.top_radius = 0.028
	bottle.bottom_radius = 0.05
	bottle.height = 0.3
	bottle.radial_segments = 10
	bottle.rings = 1
	var glass := material(Color("#1d4a2e"),0.15)
	glass.metallic = 0.3
	bottle.material = glass
	spray_drop = QuadMesh.new()
	spray_drop.size = Vector2(0.09,0.09)
	var foam := StandardMaterial3D.new()
	foam.vertex_color_use_as_albedo = true
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spray_drop.material = foam
	var glow := Gradient.new()
	glow.offsets = PackedFloat32Array([0.0,0.35,1.0])
	glow.colors = PackedColorArray([Color(1,1,1,1),Color(0.92,0.95,1.0,0.55),Color(1,1,1,0)])
	var sprite := GradientTexture2D.new()
	sprite.gradient = glow
	sprite.fill = GradientTexture2D.FILL_RADIAL
	sprite.fill_from = Vector2(0.5,0.5)
	sprite.fill_to = Vector2(1.0,0.5)
	sprite.width = 32
	sprite.height = 32
	foam.albedo_texture = sprite
	var bulb := StandardMaterial3D.new()
	bulb.albedo_texture = sprite
	bulb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bulb.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var flash_quad := QuadMesh.new()
	flash_quad.size = Vector2(0.42,0.42)
	flash_quad.material = bulb
	for k in range(FLASHES):
		var spark := MeshInstance3D.new()
		spark.mesh = flash_quad
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.visible = false
		ceremony.add_child(spark)
		flashes.append(spark)
		flash_ends.append(-1.0)

# A bottle in the hand of the arm that waves, spraying towards the middle of the stage and up.
# outer is 1 for the driver right of the winner, -1 for the one on the left.
func hand_bottle(shoulder: Node3D, outer: float) -> void:
	# The arm swings out about 2.3 rad; in the arm's own frame this aims in and up at the winner.
	var aim := Vector3(outer*0.93,-0.16,0.25).normalized()
	var held := MeshInstance3D.new()
	held.mesh = bottle
	held.basis = Basis(Quaternion(Vector3.UP,aim))
	held.position = Vector3(0,-0.6,0)+aim*0.1
	shoulder.add_child(held)
	var spray := CPUParticles3D.new()
	spray.mesh = spray_drop
	spray.emitting = false
	spray.local_coords = false
	spray.amount = 70
	spray.lifetime = 0.8
	spray.position = Vector3(0,-0.6,0)+aim*0.26
	spray.direction = aim
	spray.spread = 13
	spray.initial_velocity_min = 3.2
	spray.initial_velocity_max = 5.6
	spray.gravity = Vector3(0,-5.5,0)
	spray.scale_amount_min = 0.6
	spray.scale_amount_max = 1.5
	var fade_out := Gradient.new()
	fade_out.colors = PackedColorArray([Color(1.0,0.97,0.86,0.9),Color(1.0,0.95,0.78,0.0)])
	spray.color_ramp = fade_out
	shoulder.add_child(spray)
	sprays.append(spray)

func set_spraying(on: bool) -> void:
	if on==spraying: return
	spraying = on
	for spray in sprays: spray.emitting = on
	# No sound for the still picture, which is posed after the show has stopped.
	if not on: fizz.stop()
	elif playing and cheer_gain>0.0 and DisplayServer.get_name()!="headless":
		for voice in [cork,fizz]:
			voice.stream = TrackAudio.stream("cork" if voice==cork else "fizz")
			voice.volume_db = linear_to_db(maxf(cheer_gain*(0.8 if voice==cork else 0.5),0.00001))
			voice.play()

# A flash now and then from the sides of the stage, from just before the cheer to the end.
func update_flashes(t: float) -> void:
	for k in range(flashes.size()):
		if flashes[k].visible and t>=flash_ends[k]: flashes[k].visible = false
	if t<CHEER_AT-0.4 or t>duration-0.6 or t<next_flash: return
	next_flash = t+flash_rng.randf_range(0.25,0.7)
	for k in range(flashes.size()):
		if flashes[k].visible: continue
		var side := -1.0 if flash_rng.randf()<0.5 else 1.0
		flashes[k].position = Vector3(side*flash_rng.randf_range(4.6,7.4),flash_rng.randf_range(0.9,2.6),STEP_Z+flash_rng.randf_range(1.5,6.5))
		flashes[k].visible = true
		flash_ends[k] = t+FLASH_LENGTH
		return

func hide_flashes() -> void:
	for spark in flashes: spark.visible = false
