extends SceneTree

const Display := preload("res://src/race/race_display.gd")
const Body := preload("res://src/car/car_body.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1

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
		check(card.end.y==696 and card.end.x<=840,"Card fits beside the controls at 720p")
		if condition.length()<20:
			check(card.size.x<240 and card.size.y<50,"Routine conditions fit on one compact line")
		else:
			check(hud.condition_label.get_line_count()>1,"Long race-control message wraps")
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
		for x in [-0.79,-0.70,0.0,0.70,0.79]:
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
