extends SceneTree

# The recorded frame rates: the figures, adding sessions together, which corner a frame counts
# for, what is left out, the file and the menu pages.
const Profile := preload("res://src/data/driver_profile.gd")
const FrameStats := preload("res://src/race/frame_stats.gd")
const Track := preload("res://src/tracks/track.gd")
const FILE := "user://frame_stats_disposable.cfg"
var race: Node
var failures := 0

func check(ok: bool, description: String) -> void:
	if ok: print("PASS ",description)
	else:
		failures += 1
		push_error("FAIL "+description)

func near(value: float, wanted: float, share := 0.006) -> bool:
	return absf(value-wanted)<=wanted*share

func _initialize() -> void:
	run.call_deferred()

func setting(circuit: String, detail := 1) -> Dictionary:
	return {"circuit":circuit,"detail":detail,"gpu":"Test card","size":Vector2i(1280,720),"limit":3,"cars":22,"night":false,"wet":false}

func remove_files() -> void:
	for ending in [".cfg",".cfg.bak",".cfg.new","_frames.bin","_frames.bin.bak","_frames.bin.new"]:
		var path := FILE.get_basename()+str(ending)
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func run() -> void:
	check_figures()
	check_file()
	await check_race()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func check_figures() -> void:
	var stats := FrameStats.new()
	# Corners at 100 m and 500 m of a 1000 m lap whose start line is at 60 m.
	var marks := [[100.0,"One"],[500.0,"Two"]]
	stats.open(setting("monza"),marks,1000.0,60.0,Vector2(0.44,0.70))
	stats.record(499.0)
	stats.last_frame = Engine.get_process_frames()-1
	stats.settled_at = 0
	stats.last_usec -= 20000
	stats.record(501.0)
	check(stats.late[0]==1 and stats.late[2]==1,"the frame crossing a corner and sector belongs to its starting position")
	stats.open(setting("monza"),marks,1000.0,60.0,Vector2(0.35,0.70))
	# 900 frames of 10 ms, 90 of 20 ms and 10 of 50 ms.
	for k in range(1000): stats.add(200.0,10000 if k<900 else (20000 if k<990 else 50000))
	var first := stats.take()
	var row := FrameStats.figures(first.parts[0])
	check(row.frames==1000 and near(row.average,1000.0/11.3,0.0001),"the average is frames over time, %.2f FPS" % row.average)
	check(near(row.p90,100.0) and near(row.p99,50.0),"90%% and 99%% of frames reach %.1f and %.1f FPS" % [row.p90,row.p99])
	check(near(row.lowest,20.0,0.0001) and near(row.highest,100.0,0.0001),"the slowest and fastest frames are exact")
	check(near(row.late,0.1,0.0001),"a tenth of the frames are too slow for 60 FPS")
	check(FrameStats.figures(first.parts[1]).is_empty(),"a corner not driven has no figures")
	# Every bin gives back a rate within 0.6% of the frame put in.
	var worst := 0.0
	for usec in range(600,900000,997):
		worst = maxf(worst,absf(FrameStats.FIRST_USEC*pow(FrameStats.BIN_STEP,FrameStats.bin_of(usec)+0.5)/usec-1.0))
	check(worst<0.006,"the bins are within %.2f%% of the frame time" % (worst*100.0))

	# Adding two sessions gives the figures of all their frames.
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var together := FrameStats.new()
	together.open(setting("monza"),marks,1000.0,60.0,Vector2(0.35,0.70))
	var records := {}
	for session in range(2):
		stats.open(setting("monza"),marks,1000.0,60.0,Vector2(0.35,0.70))
		for k in range(500+session*2500):
			var usec := random.randi_range(8000,14000+session*20000)
			var station := random.randf_range(0.0,1000.0)
			stats.add(station,usec)
			together.add(station,usec)
		FrameStats.keep(records,stats.take())
	var all := together.take()
	check(records.size()==1 and var_to_str(FrameStats.figures(FrameStats.whole_lap(records.values()[0])))==var_to_str(FrameStats.figures(FrameStats.whole_lap(all))),"two sessions added together match one long one")
	check(FrameStats.whole_lap(all).frames==3500,"the sectors hold every frame once")

	# Where frames count.
	stats.open(setting("monza"),marks,1000.0,60.0,Vector2(0.35,0.70))
	for station: float in [50.0,102.0,498.0,502.0,990.0,1050.0]: stats.add(station,10000)
	var placed := stats.take()
	check(placed.parts[0].frames==2 and placed.parts[1].frames==4,"the road up to the first corner belongs to the last")
	# From the line: 990 m, 42 m, 438 m, 442 m, 930 m and 990 m, with sectors ending at 350 and 700 m.
	check(placed.parts[2].frames==1 and placed.parts[3].frames==2 and placed.parts[4].frames==3,"the sectors run from the start line")

	# Order, and corners with few frames.
	stats.open(setting("monza"),[[0.0,"Quick"],[250.0,"Slow"],[500.0,"Few"]],1000.0,0.0,Vector2(0.35,0.70))
	for k in range(1200):
		stats.add(100.0,10000)
		stats.add(300.0,25000)
	stats.add(600.0,90000)
	var order := FrameStats.slowest_corners(stats.take())
	check(order.map(func(item): return item[0])==["Slow","Quick","Few"],"the slowest corner comes first and those with few frames last")

	# A circuit whose corners changed starts again.
	stats.open(setting("monza"),[[0.0,"New"]],1000.0,0.0,Vector2(0.35,0.70))
	stats.add(1.0,10000)
	FrameStats.keep(records,stats.take())
	check(FrameStats.whole_lap(records.values()[0]).frames==1,"changed corners start a new record")
	stats.open(setting("monza"),marks,1000.0,60.0,Vector2(0.35,0.70))
	check(stats.take().is_empty() and stats.take().is_empty(),"nothing recorded gives nothing to keep")

func check_file() -> void:
	remove_files()
	var profile := Profile.new()
	profile.file = FILE
	var stats := FrameStats.new()
	for detail in range(2):
		stats.open(setting("spa",detail),[[100.0,"One"]],1000.0,60.0,Vector2(0.35,0.70))
		for k in range(10): stats.add(200.0,10000+k)
		profile.add_frames(stats.take())
	var kept: Dictionary = profile.frame_records().values()[0]
	stats.open(setting("spa",0),[[100.0,"One"]],1000.0,60.0,Vector2(0.35,0.70))
	stats.add(200.0,10000)
	profile.add_frames(stats.take())
	check(kept.parts[0].frames==10 and profile.frame_records().values()[0].parts[0].frames==11,"adding frames leaves a record being saved alone")
	check(profile.save_frames_async()>0,"new frames are saved")
	check(profile.save_frames_async()==0,"nothing new is not saved again")
	profile.flush_io()
	check(not profile.save_error and FileAccess.file_exists(profile.frames_file()),"the file is written")
	var again := Profile.new()
	again.file = FILE
	check(var_to_str(again.frame_records())==var_to_str(profile.frame_records()) and again.frame_records().size()==2,"both graphics levels are read back")
	# Broken records are dropped and the rest are kept.
	var broken: Dictionary = profile.frame_records().duplicate(true)
	broken[broken.keys()[0]].parts[0].frames = 3
	broken["other"] = {"circuit":"spa"}
	profile._enqueue_save("frames",profile.frames_file(),broken)
	profile.flush_io()
	var checked := Profile.new()
	checked.file = FILE
	check(checked.frame_records().size()==1,"broken records are dropped and the others kept")
	var unsaved := Profile.new()
	unsaved.file = FILE
	unsaved.persist = false
	stats.open(setting("spa"),[[100.0,"One"]],1000.0,60.0,Vector2(0.35,0.70))
	stats.add(200.0,10000)
	unsaved.add_frames(stats.take())
	check(unsaved.save_frames_async()==0 and unsaved.frame_records().size()==1,"a profile that is not saved keeps them in memory")
	remove_files()

func frames_now() -> int:
	var total := 0
	if race.frame_stats.is_open:
		for part in range(race.frame_stats.names.size()): total += race.frame_stats.frames[part]
	return total

# Waits by the clock, as the settling time does. The delay keeps empty frames from using up the
# run's --quit-after frames.
func drive(seconds: float) -> void:
	var until := Time.get_ticks_msec()+int(seconds*1000.0)
	while Time.get_ticks_msec()<until:
		OS.delay_msec(4)
		await process_frame

func check_race() -> void:
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile = Profile.new()
	race.profile.file = FILE
	race.profile.persist = false
	race.profile.options.engine = 0.0
	race.profile.options.effects = 0.0
	race.profile.options.detail = 1
	race.profile.options.grid_size = 22
	root.add_child(race)
	await process_frame
	check(not race.frame_stats.enabled,"nothing is recorded without a display")
	race.frame_stats.enabled = true
	var problems := []
	for circuit: String in Profile.CIRCUITS:
		var course: Track = load("res://src/tracks/%s.gd" % circuit).new()
		if course.has_method("build_layout"): course.build_layout()
		var starts := course.corner_starts()
		for k in range(starts.size()):
			if starts[k][0]<0.0 or starts[k][0]>=course.length_m or (k>0 and starts[k][0]<=starts[k-1][0]): problems.append(circuit)
		course.free()
	check(problems.is_empty(),"corners are in lap order on every circuit "+str(problems))
	race.select_circuit("monza",false)
	await drive(1.0)
	check(not race.frame_stats.is_open and race.profile.frame_records().is_empty(),"the menu is not recorded")
	race.menu_command("watch_race")
	check(race.cars.size()==22,"the full grid of %d cars races" % race.cars.size())
	while race.countdown>0 or race.grid_intro>0 or race.menu.visible: await process_frame
	check(frames_now()==0,"the countdown is not recorded")
	await drive(3.0)
	var driven := frames_now()
	check(driven>0,"racing is recorded, %d frames" % driven)
	check(race.frame_stats.names.size()==race.track.corner_starts().size() and race.frame_stats.names.size()>=8,"each named corner has a part")
	# Another graphics level is another record.
	race.window_focused = false
	await process_frame
	var before := frames_now()
	await drive(0.7)
	check(frames_now()==before,"a window without focus is not recorded")
	race.window_focused = true
	race.profile.options.detail = 2
	race.apply_options()
	check(race.profile.frame_records().size()==1 and not race.frame_stats.is_open,"a new graphics level closes the old record")
	await drive(1.5)
	race.open_pause()
	before = frames_now()
	await drive(0.7)
	check(before>0 and frames_now()==before,"the pause menu is not recorded")
	race.menu.open("graphics")
	race.menu.open("frame_rates")
	await process_frame
	var records: Dictionary = race.profile.frame_records()
	check(records.size()==2,"the page shows the session under way")
	var details: Array = records.values().map(func(record): return record.detail)
	check(details==[1,2] and records.values().all(func(record): return record.circuit=="monza" and record.cars==22),"records are kept by circuit, level and cars")
	var rows: Array = records.keys().map(func(id): return race.menu.find_row("frames_"+str(id)))
	check(not rows.has(null),"each record has a row that opens")
	rows[0].pressed.emit()
	await process_frame
	check(race.menu.page=="frame_corners" and has_text(race.menu.column,"CORNERS, SLOWEST 99% FIRST"),"a row opens its corners")
	check(has_text(race.menu.column,race.profile.shown_name())==false,"the page does not name the player")
	race.menu.back()
	check(race.menu.page=="frame_rates","Back returns to the list")
	race.menu.back()
	check(race.menu.page=="graphics","Back returns to Graphics")
	# Many records are shown in pages.
	for circuit: String in Profile.CIRCUITS:
		race.frame_stats.open(setting(circuit),[[100.0,"One"]],1000.0,60.0,Vector2(0.35,0.70))
		race.frame_stats.add(1.0,10000)
		race.close_frame_stats()
	race.menu.open("frame_rates")
	check(race.menu.find_row("frame_page")!=null,"a long list has pages")
	race.menu.step_frame_page(1,4)
	check(race.menu.frame_page==1 and race.menu.page=="frame_rates","the next page opens")
	race.open_home()
	await process_frame
	check(not race.frame_stats.is_open and not FileAccess.file_exists(race.profile.frames_file()),"a test profile writes no file")
	race.queue_free()
	await process_frame

func has_text(node: Node, wanted: String) -> bool:
	if wanted!="" and node is Label and node.text.contains(wanted): return true
	for child in node.get_children():
		if has_text(child,wanted): return true
	return false
