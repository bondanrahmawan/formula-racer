extends SceneTree

# Run with rendering enabled. Keep the game window focused and use the same settings in both runs.
# godot --path . --quit-after 30000 -s tests/scenery_performance.gd -- baseline-only frames=60
# Omit baseline-only to measure each scenery group. Add vsync for a paced run, or
# screenshots=D:/existing/output to save the first pose of each sector in the full pass.
# Other settings: circuit=spa, cars=22, wet, night, detail=1 (0 Low through 3 Ultra), size=1280x720 (the
# screen's own size runs fullscreen), passes=full,msaa4,... (any of PASSES and CANDIDATES), and
# live=SECONDS, which times a running spectator race instead of the fixed poses.
# Add rolling to start the warm-up at lights out, cap60 for the game's 60 FPS limiter.
# Use script-wheels or native-wheels
# to compare solvers on the same build. The native pass requires the traffic batch.
const Race := preload("res://src/race/race.gd")
const Grandstand := preload("res://src/tracks/grandstand.gd")
const SECTORS := {"dense":[3100.0,3450.0,3800.0],"lighter":[4200.0,4500.0,4800.0]}
const PASSES := ["full","near_trees","far_trees","stands","static_boxes","scenery_shadows","all_scenery"]
# Possible additions for a graphics level above High, each added alone to the chosen level, and
# all of them together. car_detail is a stand-in: about 16,000 extra triangles hidden in each car.
const CANDIDATES := ["msaa4","ssao","shadows_far","trees_far","small_far","car_detail","ultra_all"]
const FAR_TREES := 900.0
const FAR_SHADOW := 350.0
const SHADOW_ATLAS := 8192

var race: Race
var batches: Array[MultiMeshInstance3D] = []
var categories: Array[String] = []
var original_visibility: Array[bool] = []
var original_shadows: Array[int] = []
var original_begin := PackedFloat32Array()
var original_end := PackedFloat32Array()
var original_msaa := Viewport.MSAA_DISABLED
var original_shadow_mode := DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
var original_shadow_distance := 140.0
var car_proxies: Array[MeshInstance3D] = []
var frames_per_pose := 36
var warmup_per_pose := 18
var baseline_only := false
var use_vsync := false
var cap60 := false
var screenshot_dir := ""
var circuit := "spa"
var car_count := 22
var wet := false
var night := false
var detail := 1
var size := Vector2i(1280,720)
var pass_list: Array[String] = []
var live_seconds := 0.0
var rolling := false
var solver := ""
var viewport_rid: RID

func _initialize() -> void:
	run.call_deferred()

func read_args() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=",1)
		if arg=="baseline-only": baseline_only = true
		elif arg=="wet": wet = true
		elif arg=="night": night = true
		elif arg=="vsync": use_vsync = true
		elif arg=="cap60": cap60 = true
		elif arg=="rolling": rolling = true
		elif arg in ["script-wheels","native-wheels"]: solver = arg
		elif arg.begins_with("frames=") and value.is_valid_int() and int(value)>0:
			frames_per_pose = int(value)
		elif arg.begins_with("warmup=") and value.is_valid_int() and int(value)>0:
			warmup_per_pose = int(value)
		elif arg.begins_with("screenshots="):
			screenshot_dir = arg.trim_prefix("screenshots=")
		elif arg.begins_with("circuit=") and Race.Profile.CIRCUITS.has(value):
			circuit = value
		elif arg.begins_with("cars=") and value.is_valid_int() and int(value)>=2:
			car_count = int(value)
		elif arg.begins_with("detail=") and value.is_valid_int() and int(value)>=0 and int(value)<Race.Profile.DETAIL_NAMES.size():
			detail = int(value)
		elif arg.begins_with("size=") and value.get_slice("x",0).is_valid_int() and value.get_slice("x",1).is_valid_int():
			size = Vector2i(int(value.get_slice("x",0)),int(value.get_slice("x",1)))
		elif arg.begins_with("live=") and value.is_valid_float() and float(value)>0.0:
			live_seconds = float(value)
		elif arg.begins_with("passes="):
			for name: String in value.split(",",false):
				if not (name in PASSES or name in CANDIDATES):
					printerr("Unknown pass: ",name)
					return false
				pass_list.append(name)
		else:
			printerr("Unknown or invalid argument: ",arg)
			return false
	if cap60 and use_vsync:
		printerr("Choose cap60 or vsync.")
		return false
	if not screenshot_dir.is_empty() and not DirAccess.dir_exists_absolute(screenshot_dir):
		printerr("Screenshot directory must already exist: ",screenshot_dir)
		return false
	if pass_list.is_empty():
		pass_list.assign(["full"] if baseline_only else PASSES)
	return true

func run() -> void:
	if DisplayServer.get_name()=="headless" or not read_args():
		printerr("Run this benchmark with rendering enabled.")
		quit(1)
		return
	seed(1)
	var fullscreen := size==DisplayServer.screen_get_size()
	if not fullscreen: root.size = size
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://scenery_benchmark_%d_%d/driver.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	race.profile.persist = false
	race.profile.circuit = circuit
	race.profile.options.grid_size = car_count
	race.profile.options.detail = detail
	race.profile.options.fullscreen = fullscreen
	race.profile.options.weather = 1 if wet else 0
	race.profile.options.time_of_day = 2 if night else 1
	race.profile.options.frame_limit = 0 if use_vsync else (2 if cap60 else 3)
	race.rival_mistakes = false
	race.random_faults = false
	root.add_child(race)
	race.start_rng.seed = 1
	race.qualifying_rng.seed = 1
	race.menu_command("watch_race")
	if solver=="script-wheels":
		for car in race.cars: car.native_wheels = false
	if solver=="native-wheels" and (not race.cars.all(func(c): return c.native_wheels) or not ClassDB.class_has_method(&"FormulaWheels",&"traffic")):
		printerr("Build the native wheel and traffic extension before benchmarking.")
		quit(1)
		return
	if race.cars.size()!=car_count or race.wet!=wet or race.night!=night or not race.spectate:
		printerr("Expected %d cars at %s wet=%s night=%s" % [car_count,circuit,wet,night])
		quit(1)
		return
	viewport_rid = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid,true)
	while race.warmup.busy: await process_frame
	for frame in range(30): await process_frame
	if root.size!=size:
		printerr("Window is %s, not the requested %s." % [root.size,size])
		quit(1)
		return
	await RenderingServer.frame_post_draw
	# The viewport texture reports a scaled size when stretched; the frame itself is the truth.
	var rendered := root.get_texture().get_image().get_size()
	original_msaa = root.msaa_3d
	original_shadow_mode = race.sun.directional_shadow_mode
	original_shadow_distance = race.sun.directional_shadow_max_distance
	var counts := collect_batches()
	print("SCENERY_SETUP|engine=%s|gpu=%s|circuit=%s|cars=%d|detail=%s|size=%s|render=%s|fullscreen=%s|vsync=%s|frames_per_pose=%d|warmup_per_pose=%d" % [
		Engine.get_version_info().string,RenderingServer.get_video_adapter_name(),circuit,car_count,
		Race.Profile.DETAIL_NAMES[detail],root.size,rendered,fullscreen,
		DisplayServer.window_get_vsync_mode(),frames_per_pose,warmup_per_pose])
	print("SCENERY_GROUPS|",JSON.stringify(counts))
	if live_seconds>0.0:
		print("LIMIT|fps=",Engine.max_fps)
		# A live run times one pass: the first one named.
		apply_pass(pass_list[0])
		if not await measure_live():
			quit(1)
			return
		quit()
		return
	print("SCENERY_POSES_M_FROM_LINE|",JSON.stringify(SECTORS))
	# Keep the regular scene and spectator camera, while the harness controls every pose.
	paused = true
	race.grid_intro = 0.0
	race.camera.fov = 73.0
	race.camera.near = 0.35
	for pass_name: String in pass_list:
		apply_pass(pass_name)
		for sector: String in SECTORS:
			if not await measure_sector(pass_name,sector):
				quit(1)
				return
	quit()

func collect_batches() -> Dictionary:
	var scenery: Node3D = race.track.scenery
	var counts := {"near_trees":0,"far_trees":0,"stands":0,"static_boxes":0,"other":0,"shadow_casters":0}
	var stack: Array[Node] = [scenery]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if not node is MultiMeshInstance3D: continue
		var batch := node as MultiMeshInstance3D
		var mesh := batch.multimesh.mesh
		var category := "other"
		if batch.material_override==race.track.tree_material:
			category = "far_trees" if batch.visibility_range_begin>0.0 else "near_trees"
		elif mesh==Grandstand._get_shared_boxes() or mesh==Grandstand._get_shared_seated():
			category = "stands"
		elif mesh in [race.track.scenery.unit_box,race.track.scenery.low_box,race.track.scenery.tall_box]:
			category = "static_boxes"
		batches.append(batch)
		categories.append(category)
		original_visibility.append(batch.visible)
		original_shadows.append(batch.cast_shadow)
		original_begin.append(batch.visibility_range_begin)
		original_end.append(batch.visibility_range_end)
		counts[category] += 1
		if batch.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: counts.shadow_casters += 1
	return counts

func apply_pass(pass_name: String) -> void:
	race.track.scenery.visible = pass_name!="all_scenery"
	for i in range(batches.size()):
		batches[i].visible = original_visibility[i] and categories[i]!=pass_name
		batches[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if pass_name=="scenery_shadows" else original_shadows[i]
		batches[i].visibility_range_begin = original_begin[i]
		batches[i].visibility_range_end = original_end[i]
	root.msaa_3d = original_msaa
	race.env.ssao_enabled = false
	race.sun.directional_shadow_mode = original_shadow_mode
	race.sun.directional_shadow_max_distance = original_shadow_distance
	RenderingServer.directional_shadow_atlas_set_size(Race.ULTRA_SHADOW_MAP if detail>=Race.ULTRA else Race.SHADOW_MAP,true)
	for proxy in car_proxies: proxy.visible = false
	var all := pass_name=="ultra_all"
	if all or pass_name=="msaa4": root.msaa_3d = Viewport.MSAA_4X
	if all or pass_name=="ssao": race.env.ssao_enabled = true
	if all or pass_name=="shadows_far":
		race.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		race.sun.directional_shadow_max_distance = FAR_SHADOW
		RenderingServer.directional_shadow_atlas_set_size(SHADOW_ATLAS,true)
	if all or pass_name=="trees_far":
		# Faceted trees out to FAR_TREES; the stand-ins take over beyond.
		for i in range(batches.size()):
			if categories[i]=="near_trees" and original_end[i]>0.0 and original_end[i]<FAR_TREES:
				batches[i].visibility_range_end = FAR_TREES
			elif categories[i]=="far_trees":
				batches[i].visibility_range_begin = FAR_TREES
	if all or pass_name=="small_far":
		# Small pieces and crowds drawn twice as far.
		for i in range(batches.size()):
			if categories[i] in ["near_trees","far_trees"] or original_end[i]<=0.0: continue
			batches[i].visibility_range_end = original_end[i]*2.0
	if all or pass_name=="car_detail":
		if car_proxies.is_empty(): build_car_proxies()
		for proxy in car_proxies: proxy.visible = true

# A dense sphere inside each car's body, painted and casting a shadow, so the renderer does the
# vertex and shadow work of a far more detailed car model.
func build_car_proxies() -> void:
	var dense := SphereMesh.new()
	dense.radius = 0.18
	dense.height = 0.36
	dense.radial_segments = 128
	dense.rings = 64
	for car in race.cars:
		var proxy := MeshInstance3D.new()
		proxy.mesh = dense
		proxy.material_override = car.paint_material
		proxy.position = Vector3(0,0.5,-0.5)
		car.add_child(proxy)
		car_proxies.append(proxy)

func place_view(distance_from_line: float) -> void:
	var length: float = race.track.length_m
	var station: float = race.Track.LINE+fposmod(distance_from_line,length)
	for i in range(race.cars.size()):
		var s := station+float(i/2)*9.0
		var lane := -2.0 if i%2==0 else 2.0
		var car := race.cars[i]
		car.place(race.track.road(s,lane),race.track.direction(s),s,lane,race.track.surface_up(s))
	var centre := race.cars[0].global_position
	var ahead: Vector3 = race.track.direction(station)
	ahead.y = 0.0
	ahead = ahead.normalized()
	race.camera.global_position = centre-ahead*7.6+Vector3.UP*3.1
	race.camera.look_at(centre+ahead*10.0+Vector3.UP*0.75)
	race.track.update_lights(race.camera.global_position)
	race.update_ultra_night_lights()

func still_valid() -> bool:
	if not root.has_focus() or race.menu.visible or root.size!=size:
		printerr("Benchmark interrupted. Keep the %s game window focused." % size)
		return false
	return true

func measure_sector(pass_name: String, sector: String) -> bool:
	var sample := Sample.new()
	for distance: float in SECTORS[sector]:
		place_view(distance)
		for frame in range(warmup_per_pose):
			await process_frame
		if pass_name=="full" and distance==SECTORS[sector][0] and not screenshot_dir.is_empty():
			await RenderingServer.frame_post_draw
			var path := screenshot_dir.path_join("%s_%s.png" % [circuit,sector])
			if root.get_texture().get_image().save_png(path)!=OK:
				printerr("Could not save screenshot: ",path)
				return false
		var previous := Time.get_ticks_usec()
		for frame in range(frames_per_pose):
			await process_frame
			var now := Time.get_ticks_usec()
			if not still_valid(): return false
			sample.add(float(now-previous)/1000.0,viewport_rid)
			previous = now
	sample.report(pass_name,sector)
	return true

# Times the spectator race as it runs from the start: physics, rivals and camera included.
func measure_live() -> bool:
	if rolling:
		while race.elapsed<=0.0:
			await process_frame
			if not still_valid(): return false
	var sample := Sample.new()
	var started := Time.get_ticks_usec()
	var previous := started
	var first_tick := Engine.get_physics_frames()
	while true:
		await process_frame
		var now := Time.get_ticks_usec()
		if not still_valid(): return false
		# The first three seconds settle shaders and the grid shot.
		if now-started>3000000:
			sample.add(float(now-previous)/1000.0,viewport_rid)
		else:
			first_tick = Engine.get_physics_frames()
		previous = now
		if now-started>int((live_seconds+3.0)*1000000.0): break
	sample.report(pass_list[0],"live")
	print("LIVE|cars=%d|native=%s|batch=%s|scan=%s|projection=%s|physics_thread=%s|ticks=%d|race_seconds=%.3f" % [
		race.cars.size(),race.cars[0].native_wheels,race._batched_traffic,race._scan_ready,not race._projection.is_empty(),
		ProjectSettings.get_setting("physics/3d/run_on_separate_thread"),Engine.get_physics_frames()-first_tick,race.elapsed])
	return true

class Sample:
	var intervals := PackedFloat64Array()
	var cpu := PackedFloat64Array()
	var gpu := PackedFloat64Array()
	var physics := PackedFloat64Array()
	var draw_calls := 0
	var primitives := 0

	func add(interval: float, viewport: RID) -> void:
		intervals.append(interval)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport)+RenderingServer.get_frame_setup_time_cpu())
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
		draw_calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

	static func percentile(values: PackedFloat64Array, fraction: float) -> float:
		var sorted := values.duplicate()
		sorted.sort()
		return sorted[ceili(sorted.size()*fraction)-1]

	func report(pass_name: String, sector: String) -> void:
		var count := intervals.size()
		var total := 0.0
		for interval: float in intervals: total += interval
		var sorted := intervals.duplicate()
		sorted.sort()
		var slow_count := ceili(count*0.01)
		var slow_sum := 0.0
		for i in range(count-slow_count,count): slow_sum += sorted[i]
		if sector=="live":
			var over := 0
			for interval in intervals:
				if interval>1000.0/60.0: over += 1
			print("PACING|fps=%.2f|over_16_67_ms=%d/%d|worst_ms=%.3f" % [1000.0*count/total,over,count,sorted[-1]])
		print("SCENERY|pass=%s|sector=%s|frames=%d|mean_ms=%.3f|p50_ms=%.3f|p95_ms=%.3f|p99_ms=%.3f|low_1pct_fps=%.2f|render_cpu_p50_ms=%.3f|gpu_p50_ms=%.3f|gpu_p99_ms=%.3f|physics_p50_ms=%.3f|calls=%.1f|primitives=%.1f" % [
			pass_name,sector,count,total/count,percentile(intervals,0.50),percentile(intervals,0.95),
			percentile(intervals,0.99),1000.0*slow_count/slow_sum,percentile(cpu,0.50),percentile(gpu,0.50),
			percentile(gpu,0.99),percentile(physics,0.50),float(draw_calls)/count,float(primitives)/count])
