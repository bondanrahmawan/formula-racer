extends Node3D

const Sound := preload("res://src/car/motor_sound.gd")
const Teams := preload("res://src/data/team_grid.gd")
# Where each crew member waits beside the box, across (toward the garage) and along the lane:
# four wheel men, then the front and rear jack men.
# Each one's along-lane place is given for a car whose own +Z points along the crew's -Z.
const WAITING := [Vector3(2.6,0,-1.86),Vector3(2.6,0,-1.86),Vector3(2.6,0,1.94),Vector3(2.6,0,1.94),Vector3(2.2,0,4.3),Vector3(2.2,0,-4.3)]
# The car-frame point each one works at: the four wheels, then the two ends.
const STATIONS := [Vector3(1.18,0,1.20),Vector3(-1.18,0,1.20),Vector3(1.18,0,-1.25),Vector3(-1.18,0,-1.25),Vector3(0,0,-3.05),Vector3(0,0,3.0)]
# One pit crew for each car, at that car's box, with team shirts and a release light.
var crews: Array[Node3D] = []
var mechanics: Array = []
var guns: Array = []
var lamps: Array[MeshInstance3D] = []
var shirts: Array[StandardMaterial3D] = []
var deployed := PackedFloat32Array()
var previous_service := PackedFloat32Array()
var gun_sound: AudioStreamWAV
var trousers := StandardMaterial3D.new()
var skin := StandardMaterial3D.new()
var steel := StandardMaterial3D.new()
var red := StandardMaterial3D.new()
var green := StandardMaterial3D.new()
var flag := Node3D.new()

func box(parent: Node3D,at: Vector3,size: Vector3,color: Variant) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	if color is Material:
		mesh.material = color
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mesh.material = mat
	piece.mesh = mesh
	piece.position = at
	parent.add_child(piece)
	return piece

func _ready() -> void:
	gun_sound = wheel_gun()
	trousers.albedo_color = Color("#293440")
	skin.albedo_color = Color("#f1dfc1")
	steel.albedo_color = Color("#474f54")
	for mat in [red,green]: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Color("#ff352b")
	green.albedo_color = Color("#39ee87")
	add_child(flag)
	box(flag,Vector3(0,1.7,0),Vector3(0.09,3.4,0.09),Color("#b9b5a6"))
	for x in range(6):
		for y in range(4):
			box(flag,Vector3(0.14+x*0.28,2.48+y*0.27,0.10*sin(x*1.4)),Vector3(0.29,0.275,0.12),Color.WHITE if (x+y)%2==0 else Color("#15181c"))
	reset()

# Makes a crew for each of the field's cars and dresses each in its team's colour.
func prepare(teams: Array) -> void:
	while crews.size()<teams.size():
		var crew := Node3D.new()
		crew.visible = false
		add_child(crew)
		var shirt := StandardMaterial3D.new()
		var people: Array[Node3D] = []
		var crew_guns: Array[AudioStreamPlayer3D] = []
		for k in range(WAITING.size()):
			var mechanic := Node3D.new()
			crew.add_child(mechanic)
			box(mechanic,Vector3(0,0.25,0),Vector3(0.40,0.5,0.42),trousers)
			box(mechanic,Vector3(0,0.66,0),Vector3(0.47,0.45,0.40),shirt)
			box(mechanic,Vector3(0,1.03,0),Vector3(0.29,0.31,0.31),skin)
			mechanic.position = WAITING[k]
			people.append(mechanic)
			if k<4:
				var gun := AudioStreamPlayer3D.new()
				gun.stream = gun_sound
				gun.position.y = 0.32
				mechanic.add_child(gun)
				crew_guns.append(gun)
		box(crew,Vector3(2.05,1.0,-3.1),Vector3(0.10,2.0,0.10),steel)
		var lamp := box(crew,Vector3(2.05,2.06,-3.1),Vector3(0.49,0.36,0.35),Color.WHITE)
		lamp.material_override = red
		crews.append(crew)
		mechanics.append(people)
		guns.append(crew_guns)
		lamps.append(lamp)
		shirts.append(shirt)
	deployed.resize(crews.size())
	previous_service.resize(crews.size())
	for i in range(crews.size()):
		if i<teams.size(): shirts[i].albedo_color = Color(Teams.BASE[teams[i]])

func wheel_gun() -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(roundi(Sound.RATE*0.27)*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in range(data.size()/2):
		var t := float(i)/Sound.RATE
		var pulse := exp(-fmod(t,0.028)*130)
		var envelope := minf(t*200,1.0)*minf((0.27-t)*45,1.0)
		var sample := pulse*(rng.randf_range(-0.5,0.5)+0.28*sin(TAU*680*t))
		data.encode_s16(i*2,roundi(26000*envelope*sample))
	return Sound.clip_from(data,false)

func reset() -> void:
	flag.hide()
	for crew in crews: crew.hide()
	deployed.fill(0.0)
	previous_service.fill(0.0)
	for crew_guns: Array in guns:
		for gun: AudioStreamPlayer3D in crew_guns: gun.stop()

# The car each shared box serves: team-mates stop at the same one, and only one crew stands there.
# It is the nearest car still to leave the box, or else the one that left it last.
var served := {}
func choose_served(race) -> void:
	served.clear()
	var ranks := {}
	for i in range(race.cars.size()):
		var car = race.cars[i]
		if not car.visible: continue
		var gap: float = race.box_of(i)-race.track.pit_approach(car.s)
		if absf(gap)>=22.0 or phase_of(race,i,gap)==0: continue
		var slot: int = race.pit_slot[i]
		var rank := gap if gap>-4.0 else 100.0-gap
		if not ranks.has(slot) or rank<ranks[slot]:
			ranks[slot] = rank
			served[slot] = i

# A car's pit phase; for one driven on another computer, from where it stands.
func phase_of(race, i: int, gap: float) -> int:
	if not race.is_remote(i): return 0 if race.pit_phase[i]==race.PIT_THROUGH else race.pit_phase[i]
	var car = race.cars[i]
	if absf(absf(car.lane)-race.track.PIT_BOX)>=1.5 or absf(gap)>=4.0: return 0
	return 2 if car.speed<0.5 else 1

# Each crew waits at its box while its car comes in, swarms it while it stands there, steps back
# when the work is done and shows green when the car may leave. Crews of cars driven on another
# computer step in while their car stands at its box.
func service(race,dt: float,gain: float) -> void:
	# A local crew can only deploy during a pit phase. Run one final tick after
	# service to lower the car and hide the crew. Remote stops use position.
	if served.is_empty() and race.pit_phase.count(0)==race.pit_phase.size() and not race.drivers.has(race.Driver.REMOTE):
		return
	var track = race.track
	choose_served(race)
	for i in range(crews.size()):
		var crew := crews[i]
		if i<race.cars.size() and race.cars[i].service_lift>0: race.cars[i].lower_car()
		if i>=race.cars.size() or not race.cars[i].visible:
			crew.visible = false
			continue
		var car = race.cars[i]
		var box: float = race.box_of(i)
		var gap: float = box-track.pit_approach(car.s)
		var phase := phase_of(race,i,gap)
		var working: bool = phase==2 and (race.is_remote(i) or race.pit_timer[i]>0.0)
		crew.visible = phase>0 and absf(gap)<22.0 and served.get(race.pit_slot[i],i)==i
		if not crew.visible:
			deployed[i] = 0.0
			previous_service[i] = 0.0
			continue
		var s: float = track.LINE+track.pit_from+box
		var outward: Vector3 = track.across(s)*track.pit_side
		crew.transform = Transform3D(Basis(outward,Vector3.UP,outward.cross(Vector3.UP)),track.road(s,track.PIT_BOX*track.pit_side))
		deployed[i] = move_toward(deployed[i],1.0 if working else 0.0,dt*3)
		var lamp: StandardMaterial3D = green if phase==3 else red
		if lamps[i].material_override!=lamp: lamps[i].material_override = lamp
		var people: Array = mechanics[i]
		# Which way the car points along the crew's lane, so each waits on the side it works.
		var heading := -1.0 if (crew.global_transform.basis.inverse()*car.global_transform.basis.z).z<0.0 else 1.0
		for k in range(people.size()):
			var waiting: Vector3 = WAITING[k]
			waiting.z *= -heading
			if phase==1: waiting.x += smoothstep(3.0,18.0,gap)*1.25
			var station: Vector3 = crew.to_local(car.global_transform*STATIONS[k])
			people[k].position = waiting.lerp(Vector3(station.x,0,station.z),deployed[i])
		if race.is_remote(i): continue
		var progress: float = race.pit_total[i]-race.pit_timer[i] if phase==2 else 0.0
		if working:
			var lift := smoothstep(0.1,0.37,progress)*smoothstep(0.02,0.30,float(race.pit_timer[i]))
			car.jack_up(0.105*lift)
			for k in range(4,6):
				people[k].rotation.x = (1 if k==4 else -1)*heading*lift*0.28
		else:
			for person in people: person.rotation = Vector3.ZERO
		# Each wheel gun undoes a nut, then does up the new one; a slow wheel's second burst is late.
		for k in range(4):
			var cue := 0.40+k*0.12
			var fitted: float = cue+1.22+(race.pit_delay[i] if k==race.pit_slow_wheel[i] else 0.0)
			if working:
				var pull := smoothstep(cue,cue+0.30,progress)
				var push := smoothstep(fitted-0.36,fitted,progress)
				var side := 1.0 if k%2==0 else -1.0
				var wheel: Node3D = car.spin_nodes[k]
				wheel.position.x = side*0.68*(pull-push)
				wheel.visible = progress<cue+0.31 or progress>fitted-0.37
				people[k].position += crew.global_basis.inverse()*car.global_basis.x*wheel.position.x
				people[k].rotation.z = side*heading*0.34*deployed[i]
				if k==3 and progress>fitted-0.37:
					car.wheel_finish.stripe = race.Tyres.COLOURS[race.next_compound[i]]
			if phase==2 and gain>0.0 and DisplayServer.get_name()!="headless" and ((previous_service[i]<cue and progress>=cue) or (previous_service[i]<fitted and progress>=fitted)):
				var gun: AudioStreamPlayer3D = guns[i][k]
				gun.volume_db = linear_to_db(gain*0.65)
				gun.play()
		previous_service[i] = progress
