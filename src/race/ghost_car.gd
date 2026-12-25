extends Node3D

# A see-through car that drives the lap the driver is chasing in Time Trial. It is placed each tick
# where the reference lap had reached at the same lap time: along the road from the lap's time at
# every few metres, and across it from the lap's recorded offsets from the centreline, or along
# the racing line for a lap recorded without them. It has no collision, casts no shadow, and
# fades as the player's car comes close so it never hides the road ahead.

const Car := preload("res://src/car/car.gd")
const Body := Car.Body
const ALPHA := 0.42
# Within this many metres of the player's car the ghost fades to FADED.
const FADE_FROM := 14.0
const FADE_TO := 4.0
const FADED := 0.08

var look := ShaderMaterial.new()
# The ghost's current strength: ALPHA away from the player's car, down to FADED beside it.
var alpha := ALPHA
var parts: Array[MeshInstance3D] = []
var team := -1
# The car's origin sits this far above the road; taken from the player's car as it drives.
var ride := 0.02

func _ready() -> void:
	name = "Ghost"
	# A Fresnel rim and a clearer middle (ghost_car.gdshader).
	look.shader = preload("res://src/race/ghost_car.gdshader")
	look.set_shader_parameter("alpha",ALPHA)
	var shell := MeshInstance3D.new()
	var front := MeshInstance3D.new()
	front.position = Body.FRONT_WING_AT
	var rear := MeshInstance3D.new()
	rear.position = Body.REAR_WING_AT
	parts = [shell,front,rear]
	var steering := Car.Steering.build()
	steering.material_override = look
	shell.add_child(steering)
	var tyres: Array[CylinderMesh] = []
	for width: float in Car.TYRE_WIDTH:
		var tyre := CylinderMesh.new()
		tyre.top_radius = Car.WHEEL_RADIUS
		tyre.bottom_radius = Car.WHEEL_RADIUS
		tyre.height = width
		tyre.radial_segments = 12
		tyre.rings = 0
		tyres.append(tyre)
	for mount in Car.MOUNTS:
		var wheel := MeshInstance3D.new()
		wheel.mesh = tyres[0 if mount.z>0.0 else 1]
		wheel.position = mount-Vector3(0,Car.SPRING_LENGTH,0)
		wheel.rotation.z = PI*0.5
		parts.append(wheel)
	for part in parts:
		part.material_override = look
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
	visible = false

# Redraws the ghost after the graphics level changes the car model.
func refresh_model() -> void:
	var id := team
	team = -1
	if id>=0: set_team(id)

# Dresses the ghost in a team's car, in a lightened shade of its colour.
func set_team(id: int) -> void:
	if id==team: return
	team = id
	parts[0].mesh = Body.get_mesh(id)
	parts[1].mesh = Body.get_front_wing(id)
	parts[2].mesh = Body.get_rear_wing(id)
	var colour := Color(Body.Teams.BASE[id]).lerp(Color.WHITE,0.35)
	look.set_shader_parameter("tint",colour)

# The distance into the reference lap at lap time t, from its time at every bin metres; NAN
# before the start or once the reference lap had finished.
static func distance_at(times: PackedFloat32Array, t: float, bin: float) -> float:
	if times.size()<2 or t<times[0] or t>=times[times.size()-1]: return NAN
	var low := 0
	var high := times.size()-1
	while high-low>1:
		var middle := (low+high)>>1
		if times[middle]<=t: low = middle
		else: high = middle
	var span := times[high]-times[low]
	return (low+(clampf((t-times[low])/span,0.0,1.0) if span>0.0 else 0.0))*bin

# Places the ghost at lap time t of the reference lap, which starts at station start on track.
# lanes holds the lap's offset from the centreline every lane_bin metres, or is empty. player is
# the player's car, which sets the ride height and the fade. Hides it when there is nothing to show.
func follow(track, times: PackedFloat32Array, bin: float, lanes: PackedFloat32Array, lane_bin: float, t: float, start: float, player: Node3D) -> void:
	var d := distance_at(times,t,bin)
	if is_nan(d):
		visible = false
		return
	var s := start+d
	var k := floori(d/lane_bin)
	var lane: float = track.line_at(s)
	if k>=0 and k+1<lanes.size(): lane = lerpf(lanes[k],lanes[k+1],d/lane_bin-k)
	var up: Vector3 = track.surface_up(s)
	var ahead: Vector3 = track.direction(s)
	var at: Vector3 = track.road(s,lane)
	var was_hidden := not visible
	transform = Transform3D(Basis.looking_at(ahead,up,true),at+up*ride)
	if was_hidden: reset_physics_interpolation()
	visible = true
	var gap := player.global_position.distance_to(global_position)
	var faded := lerpf(FADED,ALPHA,smoothstep(FADE_TO,FADE_FROM,gap))
	if absf(faded-alpha)>0.004 or (faded!=alpha and (faded==FADED or faded==ALPHA)):
		alpha = faded
		look.set_shader_parameter("alpha",alpha)

# Follows the player's ride height above the road, slowly, while the player drives on it.
func learn_ride(track, player: Node3D, s: float, lane: float) -> void:
	var up: Vector3 = track.surface_up(s)
	var height: float = (player.global_position-track.road(s,lane)).dot(up)
	if height>-0.2 and height<0.4: ride = lerpf(ride,height,0.02)
