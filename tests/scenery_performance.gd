extends SceneTree

# Run rendered at 1280x720. Keep the game window focused and use the same settings in both runs.
# godot --path . --quit-after 5000 -s tests/scenery_performance.gd -- baseline-only frames=60
# Omit baseline-only to measure each scenery group. Add vsync for a paced run, or
# screenshots=D:/existing/output to save the first pose of each sector in the full pass.
const Race := preload("res://src/race/race.gd")
const Grandstand := preload("res://src/tracks/grandstand.gd")
const SECTORS := {"dense":[3100.0,3450.0,3800.0],"lighter":[4200.0,4500.0,4800.0]}
const PASSES := ["full","near_trees","far_trees","stands","static_boxes","scenery_shadows","all_scenery"]

var race: Race
var batches: Array[MultiMeshInstance3D] = []
var categories: Array[String] = []
var original_visibility: Array[bool] = []
var original_shadows: Array[int] = []
var frames_per_pose := 36
var warmup_per_pose := 18
var baseline_only := false
var use_vsync := false
var screenshot_dir := ""

func _initialize() -> void:
	run.call_deferred()

func read_args() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=",1)
		if arg=="baseline-only": baseline_only = true
		elif arg=="vsync": use_vsync = true
		elif arg.begins_with("frames=") and value.is_valid_int() and int(value)>0:
			frames_per_pose = int(value)
		elif arg.begins_with("warmup=") and value.is_valid_int() and int(value)>0:
			warmup_per_pose = int(value)
		elif arg.begins_with("screenshots="):
			screenshot_dir = arg.trim_prefix("screenshots=")
		else:
			printerr("Unknown or invalid argument: ",arg)
			return false
	if not screenshot_dir.is_empty() and not DirAccess.dir_exists_absolute(screenshot_dir):
		printerr("Screenshot directory must already exist: ",screenshot_dir)
		return false
	return true

func run() -> void:
	if DisplayServer.get_name()=="headless" or not read_args():
		printerr("Run this benchmark with rendering enabled.")
		quit(1)
		return
	seed(1)
	root.size = Vector2i(1280,720)
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://scenery_benchmark_%d_%d/driver.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	race.profile.persist = false
	race.profile.circuit = "spa"
	race.profile.options.grid_size = 6
	race.profile.options.detail = 1
	race.profile.options.weather = 0
	race.profile.options.time_of_day = 1
	race.profile.options.frame_limit = 0 if use_vsync else 3
	race.rival_mistakes = false
	root.add_child(race)
	race.start_rng.seed = 1
	race.qualifying_rng.seed = 1
	race.menu_command("watch_race")
	if race.cars.size()!=6 or race.wet or not race.spectate:
		printerr("Expected six cars in the dry Spa spectator race.")
		quit(1)
		return
	# Keep the regular scene and spectator camera, while the harness controls every pose.
	paused = true
	race.grid_intro = 0.0
	race.camera.fov = 73.0
	race.camera.near = 0.35
	var counts := collect_batches()
	print("SCENERY_SETUP|engine=%s|gpu=%s|size=%s|vsync=%s|frames_per_pose=%d|warmup_per_pose=%d" % [
		Engine.get_version_info().string,RenderingServer.get_video_adapter_name(),root.size,DisplayServer.window_get_vsync_mode(),frames_per_pose,warmup_per_pose])
	print("SCENERY_POSES_M_FROM_LINE|",JSON.stringify(SECTORS))
	print("SCENERY_GROUPS|",JSON.stringify(counts))
	for pass_name: String in (["full"] if baseline_only else PASSES):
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
		counts[category] += 1
		if batch.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: counts.shadow_casters += 1
	return counts

func apply_pass(pass_name: String) -> void:
	race.track.scenery.visible = pass_name!="all_scenery"
	for i in range(batches.size()):
		batches[i].visible = original_visibility[i] and categories[i]!=pass_name
		batches[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if pass_name=="scenery_shadows" else original_shadows[i]

func place_view(distance_from_line: float) -> void:
	var station: float = race.Track.LINE+distance_from_line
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

func measure_sector(pass_name: String, sector: String) -> bool:
	var intervals := PackedFloat64Array()
	var draw_calls := 0
	var primitives := 0
	for distance: float in SECTORS[sector]:
		place_view(distance)
		if pass_name=="full" and distance==SECTORS[sector][0] and not screenshot_dir.is_empty():
			await RenderingServer.frame_post_draw
			var path := screenshot_dir.path_join("spa_%s.png" % sector)
			if root.get_texture().get_image().save_png(path)!=OK:
				printerr("Could not save screenshot: ",path)
				return false
		for frame in range(warmup_per_pose):
			await process_frame
		var previous := Time.get_ticks_usec()
		for frame in range(frames_per_pose):
			await process_frame
			var now := Time.get_ticks_usec()
			if not root.has_focus() or race.menu.visible or root.size!=Vector2i(1280,720):
				printerr("Benchmark interrupted. Keep the 1280x720 game window focused.")
				return false
			intervals.append(float(now-previous)/1000.0)
			previous = now
			draw_calls += int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			primitives += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	report(pass_name,sector,intervals,draw_calls,primitives)
	return true

func percentile(sorted: PackedFloat64Array, fraction: float) -> float:
	return sorted[ceili(sorted.size()*fraction)-1]

func report(pass_name: String, sector: String, intervals: PackedFloat64Array, draw_calls: int, primitives: int) -> void:
	intervals.sort()
	var count := intervals.size()
	var total := 0.0
	for interval: float in intervals: total += interval
	var slow_count := ceili(count*0.01)
	var slow_sum := 0.0
	for i in range(count-slow_count,count): slow_sum += intervals[i]
	print("SCENERY|pass=%s|sector=%s|frames=%d|mean_ms=%.3f|p50_ms=%.3f|p95_ms=%.3f|p99_ms=%.3f|low_1pct_fps=%.2f|calls=%.1f|primitives=%.1f" % [
		pass_name,sector,count,total/count,percentile(intervals,0.50),percentile(intervals,0.95),
		percentile(intervals,0.99),1000.0*slow_count/slow_sum,float(draw_calls)/count,float(primitives)/count])
