extends SceneTree

const Display := preload("res://src/race/race_display.gd")
const Body := preload("res://src/car/car_body.gd")
const Teams := Body.Teams
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1

# The flag card, the banner under it, the place in large type, and the marked car on the map.
func check_cards(hud: Display) -> void:
	for flag in {"RED FLAG - SLOW DOWN, NO PASSING":Display.RED,"SAFETY CAR - YOU MAY OVERTAKE":Display.GREEN,"GIVE POSITION BACK  8.2 s":Display.ACCENT,"SAFETY CAR - REDUCE SPEED  -12.3 s":Display.YELLOW}:
		hud.show_flag(flag)
		check(hud.flag_style.bg_color==Display.flag_color(flag) and hud.flag_panel.size.x>hud.flag_label.get_minimum_size().x,"The flag card fits: "+flag)
		var ink := hud.flag_label.get_theme_color("font_color").get_luminance()
		check(ink>0.9 if hud.flag_style.bg_color==Display.RED else ink<0.2,"The flag text stands out from its card: "+flag)
		check(hud.flag_panel.position.x>=366 and hud.flag_panel.get_rect().end.x<=976,"The flag card clears the corner cards: "+flag)
	hud.show_circuit = true
	hud.show_race("P22 / 22","LAP 12 / 78","0:00","","",40,3,8000)
	hud.show_circuit = false
	hud.show_race("P22 / 22","LAP 12 / 78","0:00","","Save failed",40,3,8000,"FUEL 1.0 KG · LOW",{"FUEL 1.0 KG · LOW":Display.BEHIND_RED})
	check(hud.message_panel.position.y>=hud.flag_panel.get_rect().end.y,"A banner sits under the flag card")
	var card := hud.heading_panel.get_rect()
	check(card.encloses(hud.race_label.get_rect()) and card.encloses(hud.position_label.get_rect()),"The place and lap stay inside their card (%s in %s)" % [hud.race_label.get_rect(),card])
	hud.fps_label.text = "144 FPS    SLOWEST 188.8 MS"
	hud.show_penalty(15)
	check(hud.penalty_panel.position.y>=card.end.y and hud.fps_panel.position.y>=hud.penalty_panel.get_rect().end.y,"The penalty and the frame counter sit under the place, apart")
	check(hud.fps_panel.get_rect().encloses(hud.fps_label.get_rect()),"The frame counter fits its card (%s in %s)" % [hud.fps_label.get_rect(),hud.fps_panel.get_rect()])
	hud.show_penalty(0)
	check(hud.field_label.position.x+hud.field_label.get_minimum_size().x+8.0<=hud.race_label.get_rect().end.x-hud.race_label.get_minimum_size().x,"The largest place and lap fit side by side")
	check(hud.condition_label.get_parsed_text()=="FUEL 1.0 KG · LOW" and hud.condition_label.text.contains("[color="),"A warning is coloured within the condition text")
	hud.show_gap_rows([["AHEAD  VERSTAPPEN","12.3 S",Display.AHEAD_GREEN],["BEHIND  HULKENBERG","88.8 S",Display.BEHIND_RED]])
	for k in range(2):
		var name_width := hud.gap_label.get_theme_font("font").get_string_size(hud.gap_label.text.get_slice("\n",k),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		check(1004.0+name_width<1240.0-hud.gap_values[k].get_minimum_size().x and name_width<=184.0,"A long name and its gap fit the panel (%.0f px)" % name_width)
	hud.show_gaps("")
	check(not hud.gap_values[0].visible,"The gap seconds hide with the panel")
	var cars := []
	for k in range(4):
		var car := FakeCar.new()
		car.visible = k!=1
		car.team = k
		cars.append(car)
	hud.map.update_markers(cars,3)
	check(hud.map.markers.size()==3 and hud.map.marked==2,"The map marks the car it follows, past a hidden one")
	var map := hud.map
	check(map.marker_colors==PackedColorArray([Color(Teams.BASE[0]),Color(Teams.BASE[2]),Color(Teams.BASE[3])]),"Every car, the marked one too, has its team's main colour on the map")
	check(map.ring_colors==PackedColorArray([Color(Teams.BASE[0]),Color(Teams.ACCENT[2]),Color(Teams.ACCENT[3])]),"The ring has the team's second colour, and McLaren's near-black one is left out")
	# Two teams may share one colour, not both: each pair differs clearly over the dot and ring together.
	for a in range(Teams.NAMES.size()):
		for b in range(a):
			var dot := color_gap(Color(Teams.BASE[a]),Color(Teams.BASE[b]))
			var ring := color_gap(map.ring_color(a),map.ring_color(b))
			check(Vector2(dot,ring).length()>0.35,"%s and %s look different on the map (%.2f, %.2f)" % [Teams.NAMES[a],Teams.NAMES[b],dot,ring])
	hud.map.update_markers(cars,1)
	check(hud.map.marked==-1,"A hidden car is not marked")
	hud.show_flag("")
	hud.show_circuit = true

func color_gap(a: Color, b: Color) -> float:
	return Vector3(a.r,a.g,a.b).distance_to(Vector3(b.r,b.g,b.b))

class FakeCar:
	var visible := true
	var position := Vector3.ZERO
	var team := 0

func run() -> void:
	var hud := Display.new()
	root.add_child(hud)
	for hints in ["Right trigger  Throttle     Left trigger  Brake     Left stick ← / Left stick →  Steer     Start  Pause","Start  Pause"]:
		hud.show_hints(hints)
		await process_frame
		check(hud.inputs_panel.get_rect().encloses(hud.inputs_label.get_rect()),"Control hints fit their card")
		check(hud.inputs_panel.get_rect().end==Vector2(1256,696),"Control hints retain the bottom-right margin")
	for condition in ["TYRES 86/90 °C","SAFETY CAR     RAIN     MED 65% 73/68 °C COLD     FUEL 18.0 KG     PENALTY +5 S     HOLD · CAR IN PIT LANE     FRONT WING 50%","DRYING",""]:
		hud.show_race("6 / 6","LAP 1","0:00","","",40,3,8000,condition)
		await process_frame
		check(hud.condition_panel.visible==(condition!=""),"Condition card visibility")
		if condition=="":
			continue
		var card := hud.condition_panel.get_rect()
		var label_rect := hud.condition_label.get_rect()
		check(card.encloses(label_rect),"Condition card encloses wrapped label: "+condition)
		check(hud.condition_label.get_content_height()<=label_rect.size.y+1.0,"Condition text fits its label: "+condition)
		check(card.end.y==696 and card.end.x<=840,"Card fits beside the controls at 720p")
		if condition.length()<20:
			check(card.size.x<240 and card.size.y<50,"Routine conditions fit on one compact line")
		else:
			check(hud.condition_label.get_line_count()>1,"Long race-control message wraps")
	check_cards(hud)
	for detailed in [false,true]:
		Body.detailed = detailed
		check_wings()
	Body.detailed = false
	for team in Body.Teams.NAMES.size():
		check(Body.get_detailed_mesh(team).get_surface_count()==3 and Body.get_front_wing(team).get_surface_count()==2,"Detailed car keeps the plain car's surfaces")
		var triangles := 0
		for mesh: ArrayMesh in [Body.get_detailed_mesh(team),Body.detailed_fronts[team],Body.detailed_rears[team]]:
			for k in range(mesh.get_surface_count()): triangles += mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX].size()/3
		check(triangles<16000,"Detailed car stays within the measured triangle budget")
	print("Race visual checks: ",failures," failures")
	quit(1 if failures else 0)

func check_wings() -> void:
	var patterns := {}
	for team in Body.Teams.NAMES.size():
		var wing := Body.get_rear_wing(team)
		check(wing.get_surface_count()==2,"Wing uses two material surfaces")
		# The actual accent geometry must differ between teams independently of paint colour.
		var arrays := wing.surface_get_arrays(1)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var signature := ""
		for x in [-0.545,-0.47,0.0,0.47,0.545]:
			var covered := false
			for i in range(0,indices.size(),3):
				var a := vertices[indices[i]].x
				var b := vertices[indices[i+1]].x
				var c := vertices[indices[i+2]].x
				var lo := minf(a,minf(b,c))
				var hi := maxf(a,maxf(b,c))
				if lo<=x and x<=hi:
					covered = true
					break
			signature += "X" if covered else "."
		check(not patterns.has(signature),"Distinct rear wing for "+Body.Teams.NAMES[team])
		patterns[signature] = true
