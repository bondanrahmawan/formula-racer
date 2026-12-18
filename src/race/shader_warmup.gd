extends Node

# The Compatibility renderer compiles a shader the first time something is drawn with it, and the
# frame waits: with an empty shader cache on a GTX 1050 Ti that froze the race for 0.1 to 1.1 s at
# a time at Monaco and Singapore (December 2026). Before the lights go out, the race camera looks
# at one of each driving effect and then around the lap from a station every STEP metres, behind
# the loading screen, so what the race will draw is compiled while the cars wait on the grid.
# race.gd holds the start and leaves the camera alone until it is done. A circuit seen with the
# same graphics level, time of day and weather is not looked at again. An online race keeps a
# shared clock that cannot wait, so it starts without.
#
# It must be the race's own camera and screen: a separate hidden view was tried, and the race then
# compiled every scene shader again, because Godot builds a shader once for each kind of target.

const STEP := 150.0
# Frames the camera watches the effects for: the particles are thrown, then drawn.
const EFFECT_FRAMES := 4
const Track := preload("res://src/tracks/track.gd")
const Car := preload("res://src/car/car.gd")

var busy := false
var done_key := ""

# What the shaders depend on: the circuit, the graphics level, night and rain.
static func key_for(race) -> String:
	return "%d %d %s %s %s" % [race.track.get_instance_id(),int(race.profile.options.detail),race.night,race.wet,race.rain_change_at>=0.0]

func run(race) -> void:
	if busy or DisplayServer.get_name()=="headless" or not is_instance_valid(race.track) or race.online.shared_race(): return
	var key := key_for(race)
	if key==done_key: return
	busy = true
	var track: Track = race.track
	var eye: Camera3D = race.camera
	var fov := eye.fov
	race.circuit_loading_label.text = "Preparing the circuit"
	race.circuit_cancel.visible = false
	race.circuit_loading_layer.show()
	eye.fov = 65
	# The effects first, halfway round the lap from the grid.
	var far := fposmod(Track.LINE+track.length_m*0.5,track.length_m)
	look_from(eye,track,far)
	var ahead := eye.global_position-eye.global_basis.z*8.0
	var samples := effect_samples(race,ahead)
	# A lamp like Monaco's tunnel lights and the wet floodlights: what one lights needs its own
	# shader versions. Without it Monaco froze twice for about 0.18 s when the field reached the tunnel.
	var lamp := OmniLight3D.new()
	lamp.light_energy = 1.3
	lamp.omni_range = 19.0
	lamp.omni_attenuation = 0.75
	race.effects.add_child(lamp)
	lamp.global_position = ahead+Vector3.UP*3.0
	samples.append(lamp)
	var rain_was_visible: bool = race.rain.visible
	var rain_was_emitting: bool = race.rain.emitting
	if not race.wet:
		race.rain.global_position = ahead+Vector3.UP*12.0
		race.rain.visible = true
		race.rain.emitting = true
	# The camera is set again each frame: the caller may still place it on the grid.
	for k in range(EFFECT_FRAMES):
		look_from(eye,track,far)
		await get_tree().process_frame
	if not race.wet:
		race.rain.visible = rain_was_visible
		race.rain.emitting = rain_was_emitting
	# The grid under the lamp, so the cars are drawn lit by one.
	var grid_from := Track.LINE-120.0
	lamp.omni_range = 90.0
	lamp.global_position = track.road(Track.LINE-45.0)+Vector3.UP*6.0
	for k in range(2):
		var from := track.road(fposmod(grid_from,track.length_m))+Vector3.UP*4.0
		eye.look_at_from_position(from,track.road(Track.LINE)+Vector3.UP*0.5)
		await get_tree().process_frame
	for node: Node in samples: node.queue_free()
	var s := 0.0
	while is_instance_valid(track) and track==race.track and race.session_active and s<track.length_m:
		# The paused menu hides the world: wait until it is back.
		if race.world_frozen:
			await get_tree().process_frame
			continue
		look_from(eye,track,s)
		await get_tree().process_frame
		s += STEP
	race.circuit_loading_layer.hide()
	race.circuit_cancel.visible = true
	eye.fov = fov
	if is_instance_valid(track) and track==race.track and race.session_active: done_key = key
	busy = false
	if race.session_active: race.update_camera(1.0,true)

# Chase-camera height above the road, looking along it.
static func look_from(eye: Camera3D, track: Track, s: float) -> void:
	var from := track.road(s)+Vector3.UP*3.0
	var to := track.road(fposmod(s+60.0,track.length_m))+Vector3.UP*1.0
	if from.is_equal_approx(to): to = from+track.direction(s)
	eye.look_at_from_position(from,to)

# One of each driving effect, thrown at a point: sparks, carbon pieces, a dust or spray puff and
# a skid mark, built the way driving_effects.gd builds its own.
static func effect_samples(race, at: Vector3) -> Array[Node]:
	var effects = race.effects
	var sparks: GPUParticles3D = effects.new_sparks()
	var pieces: GPUParticles3D = effects.new_debris()
	var puff: GPUParticles3D = effects.new_puff(48,0.9)
	effects.add_child(puff)
	for node: GPUParticles3D in [sparks,pieces,puff]:
		node.global_position = at
		node.restart()
		node.emitting = true
	var marks := MultiMesh.new()
	marks.transform_format = MultiMesh.TRANSFORM_3D
	marks.use_colors = true
	marks.mesh = effects.mark_pools[0].multimesh.mesh
	marks.instance_count = 1
	marks.set_instance_transform(0,Transform3D(Basis.IDENTITY,at-Vector3.UP*2.0))
	marks.set_instance_color(0,Color.WHITE)
	var mark := MultiMeshInstance3D.new()
	mark.multimesh = marks
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(mark)
	# The exhaust flame shown on a sharp lift, and a rear lamp lit under braking.
	var flame := MeshInstance3D.new()
	flame.mesh = Car.exhaust_flash_mesh()
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.add_child(flame)
	flame.global_position = at+Vector3(0.6,0.0,0.0)
	var brake_lamp := MeshInstance3D.new()
	brake_lamp.mesh = BoxMesh.new()
	brake_lamp.scale = Vector3(0.3,0.1,0.05)
	if not race.cars.is_empty(): brake_lamp.material_override = race.cars[0].lamp_on
	effects.add_child(brake_lamp)
	brake_lamp.global_position = at+Vector3(-0.6,0.0,0.0)
	return [sparks,pieces,puff,mark,flame,brake_lamp]
