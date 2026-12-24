extends SceneTree

const Podium := preload("res://src/race/podium.gd")
const Body := preload("res://src/car/car_body.gd")
const Teams := preload("res://src/data/team_grid.gd")
const ENTRIES := [{"team":0,"name":"McLaren"},{"team":1,"name":"Mercedes"},{"team":2,"name":"Red Bull Racing"}]
const AWARD := {"team":6,"name":"Alexandra Grand Tour","start":9,"finish":4}

var failures := 0
var completed := 0
var podium := Podium.new()
var camera := Camera3D.new()

func _initialize() -> void:
	call_deferred("begin")

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func begin() -> void:
	root.add_child(camera)
	root.add_child(podium)
	podium.done.connect(func(): completed += 1)
	paused = true

	podium.play(ENTRIES,camera,"Monza","Race",null,0.0,false,AWARD)
	check(podium.playing and podium.award_layer.visible and not podium.ceremony.visible,"the award opens the paused race show with its own stage")
	check(podium.award_name.text==AWARD.name and podium.award_detail.text=="Aston Martin   ·   P9 → P4","the award names the recipient, team and position gain")
	var shell := podium.award_car.get_child(0) as MeshInstance3D
	var wheel := shell.get_child(0) as MeshInstance3D
	check(wheel.mesh!=null and wheel.position==Podium.Car.Steering.CENTRE,"award car has the cockpit wheel")
	var paint := shell.get_surface_override_material(Body.PAINT_SURFACE) as StandardMaterial3D
	check(shell.mesh==Body.get_mesh(AWARD.team) and paint.albedo_color==Color(Teams.BASE[AWARD.team]),"the fourth-place recipient appears in their team's actual car")
	check(podium.cars.size()==3 and podium.name_tags[0].text==ENTRIES[0].name,"the hidden podium keeps the actual top three")
	var opening := camera.position
	podium.clock = 1.5
	podium._process(0.01)
	check(camera.position.distance_to(opening)>0.1 and not podium.fade_layer.visible,"the camera sweeps across the car during the reveal")
	podium.clock = Podium.AWARD_DURATION-0.05
	podium._process(0.1)
	check(podium.award_car==null and not podium.award_layer.visible and podium.ceremony.visible and podium.clock==0.0,"the normal podium starts on its own when the award ends")
	check(completed==0 and podium.playing and camera.fov==44.0,"the transition keeps playback going and restores the podium camera")
	podium.stop()

	podium.play(ENTRIES,camera,"Monza","Race",null,0.0,false,AWARD)
	key(KEY_SPACE)
	check(podium.award_car!=null,"the opening input guard keeps a race key from skipping the award")
	podium.clock = Podium.SKIP_AFTER
	key(KEY_F12)
	check(podium.award_car!=null and podium.taking and not podium.hint_layer.visible,"the picture shortcut keeps the award on screen and hides the hint")
	key(KEY_SPACE)
	check(completed==0 and podium.award_car==null and podium.playing,"a skip advances from the award to the podium")
	key(KEY_SPACE)
	check(podium.playing,"the podium gets its own opening input guard")
	podium.clock = Podium.SKIP_AFTER
	key(KEY_SPACE)
	check(completed==1 and not podium.playing,"a second skip ends the show from the podium")
	podium.pose_for_picture()
	check(podium.ceremony.visible and podium.trophy.visible and podium.figures[0].visible,"the results photo still poses the race podium")
	podium.stop()

	podium.play(ENTRIES,camera,"Monza","Race",null,0.0,false,{"team":6,"name":"Aston Martin","start":6,"finish":5})
	check(podium.award_detail.text=="P6 → P5   ·   1 place gained","the award does not repeat a recipient's name when it is also the team name")
	podium.stop()
	check(podium.award_car==null and not podium.award_layer.visible,"stopping during the award clears its car and title")
	podium.play(ENTRIES,camera,"Championship","Finale",null,0.0,true,AWARD)
	check(podium.award_car==null and podium.ceremony.visible and podium.duration==Podium.FINALE_DURATION,"the championship finale starts directly on the podium")
	podium.stop()
	quit(1 if failures else 0)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
