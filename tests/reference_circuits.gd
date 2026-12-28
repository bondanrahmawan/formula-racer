extends SceneTree

const Race := preload("res://src/race/race.gd")
const Track := Race.Track
var failures := 0
var race: Race

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(race.profile.circuit+" "+label)

func run() -> void:
	var ids := Array(OS.get_cmdline_user_args())
	var motion := ids.has("--motion")
	ids.erase("--motion")
	var rain := ids.has("--wet")
	ids.erase("--wet")
	var ultra := ids.has("--ultra")
	ids.erase("--ultra")
	if ids.is_empty(): ids = ["monza","spa","monaco","suzuka","imola","interlagos","spielberg","hungaroring","zandvoort","portimao","silverstone","bahrain","austin","barcelona","shanghai","mexico","sepang","baku","singapore","jeddah","las_vegas","abu_dhabi","melbourne","montreal","miami"]
	race = preload("res://src/race/race.tscn").instantiate()
	race.profile.persist = false
	race.profile.file = "user://reference_test.cfg"
	race.profile.circuit = ids[0]
	race.profile.options.grid_size = 22
	if ultra: race.profile.options.detail = Race.ULTRA
	AudioServer.set_bus_mute(0,true)
	root.add_child(race)
	race.set_spectate(true)
	for id in ids:
		if race.profile.circuit!=id: race.select_circuit(id,false)
		race.set_weather(rain)
		race.start_session("race")
		race.countdown = 0
		race.grid_intro = 0
		check(race.track.circuit_id==id and race.cars.size()==22 and race.driver_lines.size()==22,"grid")
		print(id," grid ready ",race.cars.size())
		while race.warmup.busy:
			if race.world_frozen: race.menu_command("resume")
			await process_frame
		var first := race.cars[0].s
		var start_us := Time.get_ticks_usec()
		for tick in range(180):
			if race.world_frozen: race.menu_command("resume")
			await physics_frame
		check(race.wet==rain,"weather")
		check(race.cars[0].s>first,"race start")
		print(id," elapsed ms for 180 physics ticks ",(Time.get_ticks_usec()-start_us)/1000.0)
		var track := race.track
		var profile := []
		var low := INF
		var high_y := -INF
		var up := -INF
		var down := INF
		var at_up := 0.0
		var at_down := 0.0
		for i in range(track.centres.size()-1):
			var s := i*Track.STEP
			var y := track.road(s).y
			low = minf(low,y)
			high_y = maxf(high_y,y)
			var grade := (track.road(s+20).y-y)*5
			if grade>up:
				up = grade
				at_up = s
			if grade<down:
				down = grade
				at_down = s
		for b in track.bends:
			profile.append("%d/%d:%d>%d"%[b.x-63,b.y-63,track.road(b.x).y,track.road(b.y).y])
		print(id," ",profile," up %.1f at %d down %.1f at %d range %.1f"%[up,at_up-63,down,at_down-63,high_y-low])
		var contacts := 0
		for car in race.cars: contacts += car.car_contacts
		var peak := 0.0
		var forest := 0.0
		for i in range(track.centres.size()-1):
			var s := i*Track.STEP
			peak = maxf(peak,(track.road(s+10).y-track.road(s).y)/10)
			forest += track.acoustics.at(s).x
		if id in ["monza","spa","monaco"]: check(forest/track.centres.size()>float({"monza":0.15,"spa":0.075,"monaco":0.0}[id]),"tree cover")
		match id:
			"baku":
				var castle: float = track.bends[8].x+12
				var boulevard: float = track.bends[19].y+210
				check(track.edge_at(castle,1)+track.edge_at(castle,-1)<track.edge_at(boulevard,1)+track.edge_at(boulevard,-1),"castle pinch")
				# FIA circuit map: the sectors end 46 m before Turn 5 and 56 m before Turn 16.
				var splits := track.sector_splits*track.length_m
				check(absf((track.bends[4].x+track.bends[4].y)*0.5-Track.LINE-splits.x-46)<0.5 and absf((track.bends[15].x+track.bends[15].y)*0.5-Track.LINE-splits.y-56)<0.5,"sector points")
				check(track.wall_at(castle,1)<5.6 and track.acoustics.at(castle).w>0.9,"old city walls")
			"singapore":
				check(track.acoustics.at(Track.LINE+130).z>0.9,"pit straight overpass")
				check(track.acoustics.at(track.bends[7].x).w>0.85,"street enclosure")
			"jeddah":
				check(track.wall_at(track.bends[13].x,1)>18 and track.wall_at(track.bends[19].x,-1)>16,"sight line setbacks")
				check(track.acoustics.at(track.bends[21].x-160).z>0.9,"Turn 22 gantry")
			"las_vegas":
				for d in [2459,3038,3440,4324,4445,5000,5179]:
					check(track.acoustics.at(Track.LINE+d).z>0.9,"Strip footbridge")
			"abu_dhabi":
				var middle := Track.LINE+64
				check(track.road(middle).y-track.road(middle,Track.PIT_FAST).y>1.7,"pit tunnel floor")
				check(absf(track.road(Track.LINE+122,Track.PIT_FAST).y-track.road(Track.LINE+122).y)<0.1,"pit ramp returns to grade")
				var space := track.get_world_3d().direct_space_state
				for d in range(10,120,3):
					var point := track.road(Track.LINE+d,Track.PIT_FAST)
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.2,point-Vector3.UP*0.2,1))
					check(not hit.is_empty() and absf(hit.position.y-point.y)<0.025,"pit ramp collision")
				var hotel := false
				for span: Vector2 in track.pavement_profile.spans:
					if span.y>6 and span.x>track.bends[9].x: hotel = true
				check(hotel,"hotel bridge")
			"melbourne":
				for d in [136,831,1692,2908,3054,3866,4259,4521]:
					check(track.acoustics.at(Track.LINE+d).z>0.9,"park overpass")
			"montreal":
				check(track.wall_at(track.bends[13].y+12,1)<11.2,"Wall of Champions")
				for j in [2,7,12]:
					check(track.bank_at(track.bends[j].x+4)*track.bank_at(track.bends[j+1].y-4)<0,"chicane reversal")
			"miami":
				var crest: float = (track.bends[13].y+track.bends[14].x)*0.5
				check(track.road(crest).y>track.road(crest+110).y+1 and track.road(crest).y>track.road(crest-110).y+1,"chicane crest")
				var covered := 0
				for s in range(int(track.bends[12].x),int(track.bends[15].y+80),2):
					if track.acoustics.at(s).z>0.9: covered += 2
				check(covered>10,"Turnpike decks")
			"silverstone":
				for j in [4,11]:
					var s: float = (track.bends[j].y+track.bends[j+1].x)*0.5
					var cell := track.boundaries.at(s,1 if j==4 else -1)
					check(cell.surface(12,0.5)==Track.Boundary.Ground.CONCRETE,"airfield concrete")
			"bahrain":
				check(track.acoustics.at(track.bends[3].x-160).z>0.85,"Turn 4 bridge")
				check(track.mast_heads.size()>0,"floodlights")
			"austin":
				var entry: float = track.bends[0].x-10
				check(track.edge_at(entry,1)+track.edge_at(entry,-1)>16.4,"Turn 1 width")
				check(track.road(entry).y-track.road(entry-260).y>16,"Turn 1 climb")
			"barcelona":
				var cell := track.boundaries.at(track.bends[12].x+16,-1)
				check(cell.layers.x==Track.Boundary.Ground.PAINT and cell.layers.y==Track.Boundary.Ground.SHALLOW and cell.layers.z==Track.Boundary.Ground.DEEP,"Turn 13 gravel beyond paint")
			"shanghai":
				var crest := -INF
				for s in range(int(track.bends[1].x),int(track.bends[1].y),4):
					crest = maxf(crest,track.road(s).y)
				var straight := track.road(track.bends[13].x-380).y
				print("Turn 2 above back straight in metres ",crest-straight)
				check(absf(crest-straight-7.4)<0.1 and absf(high_y-low-7.4)<0.1,"Turn 2 rise")
				var galleries := 0
				for span: Vector2 in track.pavement_profile.spans:
					if span.y>12 and track.acoustics.at(span.x).z>0.9: galleries += 1
				check(galleries==2,"galleries over pit straight")
			"mexico":
				var bowl: float = track.bends[13].x
				check(track.air_density<0.85 and track.altitude_m>2200,"thin air")
				check(track.acoustics.at(bowl).y>0.95 and track.acoustics.exposure_at(bowl)<0.3,"stadium reflection and shelter")
			"sepang":
				var s: float = (track.bends[14].x+track.bends[14].y)*0.5
				check(track.road(s,-7).y-track.road(s,7).y>0.8,"Turn 15 adverse camber")
				check(track.has_node("PetalRoof"),"folded grandstand roof")
			"suzuka":
				var under: float = track.get("under_station")
				var over: float = track.get("bridge_station")
				check(track.road(over).y-track.road(under).y>7.8,"crossover clearance")
				check(track.acoustics.at(under).z>0.95 and track.acoustics.at(over).z<0.1,"lower road cover")
				var left := false
				var right := false
				for s in range(int(track.bends[1].x),int(track.bends[1].y),4):
					left = left or track.bank_at(s)>0.019
					right = right or track.bank_at(s)<-0.019
				print("Suzuka crossover_m=",track.road(over).y-track.road(under).y)
				check(left and right,"Esses crossfall reversals")
			"imola":
				var exit: float = track.bends[5].y-4
				var band := track.boundaries.at(exit,1)
				check(band.layers.z==Track.Boundary.Ground.DEEP and not band.escape,"Variante Alta gravel exit")
				check(track.acoustics.at(track.get("bridge_station")).z>0.85,"Rivazza bridge")
			"interlagos":
				var entry: float = track.bends[0].x
				check(track.bank_at(entry+18)<-0.02 and track.road(entry).y-track.road(entry+120).y>5,"Senna S braking")
			"spielberg":
				check(high_y-low>63 and high_y-low<66 and up<12.8 and down> -10,"summit and grades")
				check(track.wall_at(track.bends[3].x+32,-1)>21,"Turn 4 gravel")
			"hungaroring":
				var crest: float = track.bends[3].x+10
				check(track.road(crest).y>track.road(crest+120).y+1.5,"Turn 4 brow")
				check(track.bank_at(track.bends[7].x+22)*track.bank_at(track.bends[8].x+22)<0,"opposing banks")
			"zandvoort":
				for j in [2,11]:
					var s: float = (track.bends[j].x+track.bends[j].y)*0.5
					var side := signf(track.bank_at(s))
					var inside := rad_to_deg(atan((track.road(s).y-track.road(s,-6*side).y)/6))
					var outside := rad_to_deg(atan((track.road(s,6*side).y-track.road(s).y)/6))
					# Hugenholtz is a bowl that steepens outward; the Arie Luyendyk is an even slope.
					if j==2: check(absf(outside-17)<1.0 and inside<outside-4,"Hugenholtz bowl")
					else: check(absf(outside-17.2)<1.0 and absf(inside-outside)<1.0,"Arie Luyendyk banking")
			"portimao":
				var brow: float = track.bends[7].y
				check(track.road(brow).y-track.road(track.bends[8].x).y>9,"Turn 8 descent")
				check(track.road(track.bends[9].y).y-track.road(track.bends[11].x).y>15,"Turn 11 descent")
			"monza":
				for j in [0,2,6]:
					var outside := -1.0 if j==0 else 1.0
					for d in range(6,98,2):
						var cell := track.boundaries.at(track.bends[j].x-d,outside)
						check(cell.kind==Track.Boundary.Kerb.RECESSED and cell.height(2,0.5)<0,"negative approach")
				var at := lerpf(track.bends[2].x,track.bends[2].y,0.4)
				var strip := track.boundaries.at(at,1)
				check(strip.layers.y==Track.Boundary.Ground.SHALLOW and is_equal_approx(strip.ends.y-strip.ends.x,2.5),"Roggia gravel strip")
				check(track.acoustics.at(track.bends[4].y+198).z>0.95,"historic deck cover")
			"spa":
				var base := track.road(Track.LINE+900)
				var crest := track.road(Track.LINE+1240)
				print("Raidillon rise_m=",crest.y-base.y," peak_percent=",peak*100)
				check(peak>0.165 and peak<0.18 and absf(crest.y-base.y-40)<1.5,"Raidillon rise and grade")
				var eye := track.road(Track.LINE+1110).y+1.0
				var beyond := track.road(Track.LINE+1370).y
				check(crest.y>lerpf(eye,beyond,0.5),"crest hides the road ahead")
				check(track.wall_at(track.bends[7].x+110,1)>21,"Pouhon runoff")
			"monaco":
				var high := track.road(Track.LINE+853)
				check(absf(high.y-track.road(Track.LINE+2200).y-42)<0.5,"Casino height")
				var at: float = (track.bends[8].x+track.bends[8].y)*0.5
				check(absf(track.bank_at(at))>0.01 and track.tunnel_cover(at)>0.99,"gallery crossfall")
				var car := race.cars[race.watch_car]
				var original := Vector2(car.s,car.lane)
				car.s = at
				car.lane = -4
				var audio := race.track_audio
				if audio.voices.is_empty(): audio.start()
				audio.surroundings(race,car,0.5,0.0)
				var open := audio.reflection
				car.lane = 4
				audio.surroundings(race,car,0.5,0.0)
				check(open.z>0.9 and audio.reflection.y>open.y and audio.reflection.w>open.w,"open side and hillside echo")
				car.s = original.x
				car.lane = original.y
				for side: float in [-1,1]:
					var gap := track.wall_at(at,side)-track.edge_at(at,side)
					check(gap>1.5 and gap<2.0,"gallery clearance")
		print(id," rain=",race.wet," grade=",peak," trees=",forest/track.centres.size()," contacts=",contacts," planned lap=",track.estimate_lap())
		if DisplayServer.get_name()!="headless":
			await process_frame
			paused = true
			race.hud.hide()
			var stations: Array
			match id:
				"baku": stations = [track.bends[8].x+8,track.bends[19].y+180]
				"singapore": stations = [track.bends[7].x-40,track.bends[11].x-35]
				"jeddah": stations = [track.bends[13].x-48,track.bends[19].x-48]
				"las_vegas": stations = [Track.LINE+4290,Track.LINE+4360]
				"abu_dhabi": stations = [Track.LINE+26,Track.LINE+60,track.bends[12].x-38]
				"melbourne": stations = [Track.LINE+2860,track.bends[8].x-45]
				"montreal": stations = [track.bends[13].y-32,track.bends[9].x-245]
				"miami": stations = [track.bends[13].x-40,track.bends[14].y]
				"silverstone": stations = [track.bends[10].x,track.bends[11].y+118]
				"bahrain": stations = [track.bends[3].x-210,track.bends[9].x-55]
				"austin": stations = [track.bends[0].x-112,track.bends[18].x-30]
				"barcelona": stations = [track.bends[12].x-30,track.bends[8].x-54]
				"shanghai": stations = [track.bends[1].x-56,track.length_m-244]
				"mexico": stations = [track.bends[12].x-46,track.bends[0].x-80]
				"sepang": stations = [track.bends[14].x-65,track.length_m-305]
				"suzuka": stations = [track.bends[1].x+25,track.get("under_station")-60]
				"imola": stations = [track.bends[5].x-24,track.get("bridge_station")-55]
				"interlagos": stations = [track.bends[0].x-48,track.bends[2].x-95]
				"spielberg": stations = [track.bends[2].x-92,track.bends[3].x-90]
				"hungaroring": stations = [track.bends[3].x-70,track.bends[7].x-18]
				"zandvoort": stations = [track.bends[2].x-23,track.bends[11].x+42]
				"portimao": stations = [track.bends[7].y-30,track.bends[9].y-18]
				"monza": stations = [track.bends[0].x-70,track.bends[2].x-12,track.bends[4].y+144]
				"spa": stations = [track.bends[1].x-40,track.bends[2].y-65,track.bends[7].x+35]
				"monaco": stations = [track.bends[7].y+80,track.bends[8].y-55,track.bends[2].x-25]
			for station: float in stations:
				var lane := Track.PIT_FAST if id=="abu_dhabi" and station<Track.LINE+100 else 0.0
				var eye := track.road(station,lane)+Vector3.UP*1.02
				race.camera.look_at_from_position(eye,track.road(station+25,lane)+Vector3.UP*1.02)
				track.update_lights(eye)
				for frame in range(4): await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(640,360)
				print("VIEW:",Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.9)))
			if motion: await inspect_motion(stations[0])
			paused = false
			await physics_frame
			await RenderingServer.frame_post_draw
	race.queue_free()
	await process_frame
	print("FAILURES ",failures)
	quit(1 if failures else 0)

# Sample the same distance per frame as 270 km/h at 60 FPS. Rank adjacent
# views by absolute pixel change, then inspect the largest transition visually.
func inspect_motion(start: float) -> void:
	var track := race.track
	var previous: Image
	var changes := PackedFloat32Array()
	var pair := Image.create(768,216,false,Image.FORMAT_RGB8)
	var peak := -1.0
	var at := 0.0
	race.guide.hide()
	for frame in range(-4,241):
		var s := start+1.25*frame
		var eye := track.road(s)+Vector3.UP*1.02
		race.camera.look_at_from_position(eye,track.road(s+25)+Vector3.UP*1.02)
		track.update_lights(eye)
		await RenderingServer.frame_post_draw
		if frame<0: continue
		var img := root.get_texture().get_image()
		img.resize(384,216,Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGB8)
		if previous!=null:
			var change := 0.0
			for y in range(0,164,4):
				for x in range(0,384,4):
					change += absf(img.get_pixel(x,y).get_luminance()-previous.get_pixel(x,y).get_luminance())
			changes.append(change)
			if change>peak:
				peak = change
				at = s
				pair.blit_rect(previous,Rect2i(0,0,384,216),Vector2i.ZERO)
				pair.blit_rect(img,Rect2i(0,0,384,216),Vector2i(384,0))
		previous = img
	changes.sort()
	print(track.circuit_id," motion_peak_m=",at," ratio_to_median=",peak/maxf(0.001,changes[120]))
	print("VIEW:",Marshalls.raw_to_base64(pair.save_jpg_to_buffer(0.92)))
