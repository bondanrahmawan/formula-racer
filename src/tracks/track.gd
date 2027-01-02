extends Node3D

# Coordinates are measured in metres along the road and to the driver's right.
# Maximum half width for scenery clearance and fixed-width layouts.
const DEFAULT_HALF_WIDTH := CarModel.DEFAULT_HALF_WIDTH
var half_width := DEFAULT_HALF_WIDTH
const RoadProfile := preload("res://src/tracks/road_profile.gd")
const PitRoute := preload("res://src/tracks/pit_route.gd")
var profile_edges: RoadProfile
const Boundary := preload("res://src/tracks/track_boundaries.gd")
var boundaries: Boundary
var kerb_faces := PackedVector3Array()
const LINE_MARGIN := 1.3

func edge_at(s: float, side: float) -> float:
	if profile_edges==null: return half_width
	var pair := profile_edges.at(s)
	return -pair.x if side<0 else pair.y

func limits_at(s: float) -> Vector2:
	if profile_edges==null: return Vector2(-line_limit,line_limit)
	return profile_edges.at(s)+Vector2(LINE_MARGIN,-LINE_MARGIN)

# The grid already has the wrapped sample coordinate. Interpolate before
# applying the margin to retain RoadProfile.at's Vector2 rounding.
func limits_at_sample(t: float) -> Vector2:
	if profile_edges==null: return Vector2(-line_limit,line_limit)
	var i := int(t)%(profile_edges.edges.size()-1)
	return profile_edges.edges[i].lerp(profile_edges.edges[i+1],t-floorf(t))+Vector2(LINE_MARGIN,-LINE_MARGIN)

func clamp_lane(s: float, lane: float) -> float:
	var limits := limits_at(s)
	return clampf(lane,limits.x,limits.y)

# Upper bound for fixed-width layouts.
var line_limit := DEFAULT_HALF_WIDTH-1.3
# Banking tilts the road and curbs about their low edge, out to the curb's outer edge.
var bank_reach := DEFAULT_HALF_WIDTH+CarModel.CURB_WIDTH
var sector_splits := Vector2(0.35,0.70)
const START := 34.0
const LINE := 63.0
const STEP := 2.0
# Car limits measured with every aid on; tests/car_handling.gd checks them against the car.
# Cornering m/s² = CAR_LATERAL + CAR_LATERAL_AERO × speed²; braking likewise.
const CarModel := preload("res://src/car/car.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const EnergyPlan := preload("res://src/tracks/energy_plan.gd")
# The game uses each circuit's script basename as its profile ID.
var circuit_id: String:
	get:
		var course_script: Script = get_script()
		return course_script.resource_path.get_file().get_basename()
const CAR_LATERAL := 17.2
const CAR_LATERAL_AERO := 0.0027
const CAR_BRAKING := 16.0
const CAR_BRAKING_AERO := 0.0045
const CAR_TOP_SPEED := 69.0
const CAR_DRIVE_ACCEL := 10.5
const CAR_DRIVE_POWER := 315000.0
# The 2026 chassis (set_chassis): its rear tyres' traction grows with downforce by
# HYBRID_DRIVE_AERO v² (m/s² at the usual setup), and it delivers HYBRID_PLAN_POWER of the power
# unit's rated power at the wheels after the driveline, as the car does flat out from a standstill
# (.tools/hybrid_limits.gd).
const HYBRID_DRIVE_AERO := 0.006
const HYBRID_PLAN_POWER := 0.87
# In another car's wake the cornering grip from downforce falls by CAR_WAKE_LOSS times the wake
# share: more than the wake share itself, because the front loses most and limits the car.
const CAR_WAKE_LOSS := 1.7
const CAR_MASS := CarModel.MASS_KG
const GRAVITY := CarModel.GRAVITY
# Downforce as a share of the car's weight per (m/s)², in the same measured units as
# CAR_LATERAL_AERO: the grip it adds divided by the grip per unit of weight. Measured with the
# earlier steering aid, as 0.0028 × GRAVITY / 14.3; the steering aid does not change the
# downforce, so the value stays.
const CAR_AERO_LOAD := 0.0028*GRAVITY/14.3
# Over a crest the plan keeps at least this share of the car's weight on the tyres.
const CREST_LOAD := 0.5
# Elevation along the lap, per centreline station: grades are the rise per metre along the
# road (positive uphill) and dips the road's vertical curvature in 1/m (positive in a dip or
# compression, negative over a crest), measured over ELEVATION_SPAN stations either side.
# Both are empty on a flat circuit.
const ELEVATION_SPAN := 10
var grades := PackedFloat32Array()
var dips := PackedFloat32Array()
# Thinner air raises the top speed, up to what sixth gear reaches before the limiter cuts the torque.
const GEARED_TOP_SPEED := 74.0
# Air at the circuit's altitude and temperature, as a share of the ISA standard sea-level
# density at 15 °C. The car's downforce and air drag scale with it; the turbo engine keeps its
# power. usual_temp_c is the circuit's typical race-day air temperature (NAN: the standard
# atmosphere's temperature at that altitude); a session sets its own air with set_air().
var altitude_m := 0.0
var usual_temp_c := NAN
var air_temp_c := NAN
var air_density := 1.0
var top_speed := CAR_TOP_SPEED
# The setup the plans are made for (car_setup.gd): the limits above are the base setup's, and
# a setup scales the downforce, the air drag, the top speed the gearing allows and the braking.
var car_setup := CarSetup.base()
var downforce_scale := 1.0
var drag_scale := 1.0
var geared_top := GEARED_TOP_SPEED
var brake_keep := 1.0
var drive_pull := 1.0
# Wind in m/s, level, pointing the way the air moves. tailwinds holds its share along the
# direction of travel at each centreline station (positive pushes the car along, negative is a
# headwind), and top_speeds the top speed there. Both are empty in still air.
var wind := Vector3.ZERO
var tailwinds := PackedFloat32Array()
var top_speeds := PackedFloat32Array()
# Banking: the road's cross-slope at each centreline station, in radians, positive where the
# right side is higher. Across the road and curbs the surface tilts about its low edge, so the
# low edge keeps the centreline height and nothing sinks below the ground; beyond the curbs the
# verge stays level at the edge height. bank_into is the same slope signed toward the inside
# of the local bend: positive helps the car round it. Only a circuit whose ground and collision
# follow road() (hill_track.gd) can be banked.
var banks := PackedFloat32Array()
var bank_into := PackedFloat32Array()
# Real night races run under floodlights; the race decides from this and Time of day.
var night_race := false
var floodlights: Node3D
var floodlight_count := 0
# The pit lane runs beside the start straight on the pit_side side, behind a wall, from pit_from
# metres before the line to pit_to metres after it. Lateral positions are metres out from the
# centreline toward the pit lane: the fast lane, the box lane in front of the garages, the paved
# edge and the wall. Each end tapers to or from PIT_JOIN on the road over pit_taper metres, the
# exit over pit_exit_taper where that is set.
# Horizontal limits of the pit-side retaining wall in the depressed exit.
const CUT_IN := 10.25
const CUT_OUT := 10.52
const CUT_BACK := 17.1
const PIT_FAST := 12.0
const PIT_BOX := 15.0
const PIT_EDGE := 16.6
const PIT_WALL := 10.2
# The garages' back wall stands this far beyond PIT_EDGE (pit_garages.gd).
const PIT_GARAGE_DEPTH := 8.1
const PIT_JOIN := 6.5
# On a narrow road the pit lane joins at the racing line's limit instead.
var pit_join := PIT_JOIN
# Metres before the pit lane, negative, where cars called in leave the racing line for its side.
var pit_cross_from := -100.0
# Speed in m/s through the bend a pit lane leaves the road in, where that is tighter than the road's.
var pit_entry_speed := INF
# 80 km/h in m/s.
const PIT_SPEED := 22.2
# Tyre walls stand this far from the centreline on both sides, beyond the run-off, BARRIER_HEIGHT
# metres high. Cars hitting them, the pit wall or any other body in this group take damage.
const BARRIER := 17.0
const BARRIER_HEIGHT := 0.9
const BARRIER_GROUP := &"barrier"
# Metres between pit boxes where the lane is long enough: room for a car to pass the car in the
# box before its own and still turn fully into its box, and to leave without touching the next.
const PIT_BOX_GAP := 13.0
# Tyre rubber on the grey pit box floors: where the tyres stand, and the streaks leaving.
const PIT_STAIN := Color("#53575b")
const PIT_STREAK := Color("#5d6165")
var length_m := 0.0
# Where the opening sprint ends, in metres along the lap; each circuit sets it.
var sprint_finish := 0.0
var pit_from := -130.0
var pit_to := 95.0
var pit_taper := 80.0
var pit_exit_taper := -1.0
# Where the first pit box is, in metres from the line.
var pit_box_from := -42.0
# The pit lane's side of the start straight: 1 on the right, -1 on the left.
var pit_side := 1.0
# Where the 80 km/h limit starts and ends, in metres into the pit lane; negative uses the ends of
# the tapers.
var pit_limit_from := -1.0
var pit_limit_to := -1.0
# Where the PIT IN sign stands: metres into the pit lane, and out from the road's centreline.
var pit_in_sign := Vector2(-12.0,18.5)
# A pit lane that leaves the road's side in places: the surveyed middle of the lane in game metres,
# and each such stretch's ends in metres into the lane. pit_route holds the paths built from them.
var pit_survey := PackedVector2Array()
var pit_stretches: Array[Vector2] = []
var pit_route: PitRoute = null
# Metres over which each path eases away from the lane beside the road, and the distances from the
# road's centreline between which its height goes from the road's own to one smoothed along the path.
var pit_path_join := 40.0
var pit_path_level := Vector2(17,26)
var ground_size := Vector3(1050,1,1050)
var ground_centre := Vector3(0,0,-100)
var speed_limits := PackedFloat32Array()
# Run-off beside each centreline step: -1 on the left, 1 on the right, 0 none. It is a gravel
# trap unless runoff_paved (or runoff_paved_at(s)), when it is asphalt.
var runoff_sides := PackedFloat32Array()
var runoff_paved := false
# Curb colours alternating along each bend (default white and red-orange).
var curb_light := Color("#efeee5")
var curb_dark := Color("#d84b39")
# Lateral offset of the racing line from the centreline, positive to the right, in metres.
var line := PackedFloat32Array()
var line_curvature := PackedFloat32Array()
var line_length := PackedFloat32Array()
var curb_reference := PackedFloat32Array()
var centres := PackedVector3Array()
# The planar segments are fixed after layout. Projection still uses
# the original division and tie order, including across the start line.
var _plan_points := PackedVector2Array()
var plan_coordinates := PackedFloat32Array()
var _plan_deltas := PackedVector2Array()
var _plan_lengths_sq := PackedFloat64Array()
var headings := PackedFloat32Array()
# Start lights under the gantry, and where the crowd sits, for the race to light and to play.
var start_lamps: Array[MeshInstance3D] = []
var lit_start_lamps := -1
var lamp_lit := StandardMaterial3D.new()
var lamp_dark := StandardMaterial3D.new()
var crowd_spots := PackedVector3Array()
enum Pavement { NONE, ASPHALT, KERB, APRON, MARKING }
const ROAD_SHADER := preload("res://src/tracks/road_surface.gdshader")
const PavementProfile := preload("res://src/tracks/pavement_profile.gd")
const VenueDetail := preload("res://src/tracks/venue_detail.gd")
const AcousticMap := preload("res://src/tracks/acoustic_map.gd")
var acoustics: AcousticMap
var venue: VenueDetail
var pavement_profile: PavementProfile
const CircuitLight := preload("res://src/tracks/circuit_light.gd")
var illumination: CircuitLight
var pavement_materials := {}
var barrier_materials := {}
var mast_heads: Array[Vector3] = []
const MAST_CELL := 120.0
var _mast_cells: Dictionary[Vector2i,Array] = {}
var _empty_masts: Array[Vector3] = []

func nearby_masts(view: Vector3) -> Array[Vector3]:
	var cell := Vector2i(floori(view.x/MAST_CELL),floori(view.z/MAST_CELL))
	return _mast_cells.get(cell,_empty_masts)

var wet_lights: Array[OmniLight3D] = []
var last_light_view := Vector3.INF
var _mast_view := Vector3.INF
var _nearest_heads: Array[Vector3] = []
var _mast_distances := PackedFloat64Array([0,0,0,0])
var _lit_heads := -1
const GROUND_SHADER := preload("res://src/tracks/trackside_ground.gdshader")
const FENCE_SHADER := preload("res://src/tracks/catch_fence.gdshader")
var ground_materials := {}
const TREE_SHADER := preload("res://src/tracks/tree.gdshader")
const WATER_SHADER := preload("res://src/tracks/water.gdshader")
const HALO_SHADER := preload("res://src/tracks/halo.gdshader")
const BOARD_SHADER := preload("res://src/tracks/sponsor_board.gdshader")
const FLAG_PANEL_SHADER := preload("res://src/tracks/flag_panel.gdshader")
var tree_material := ShaderMaterial.new()
var board_material := ShaderMaterial.new()
var flag_panel_material := ShaderMaterial.new()
# What the panels last showed: mode, blink, night and the hazard zones.
var _last_flag_mode := -1
var _last_flag_blink := false
var _last_flag_night := false
var _last_flag_zones := PackedVector2Array()
var ultra_extras := Node3D.new()
var batches := {}
var materials := {}
var box_materials := {}
var box_material_colors := {}
var _shared_box_matte: StandardMaterial3D
var _shared_box_gloss: StandardMaterial3D
# Materials that glow at night, as [material, glow colour].
var night_materials := {}
var water_materials: Array[ShaderMaterial] = []
var night := false
# Cloud shadows over the ground and road: how much they darken it, and their drift in m/s.
var cloud_shadow := 0.0
var cloud_drift := Vector2(1.5,0.6)
var defer_build := false

# Sets how much cloud shadows darken the ground and road: none under an overcast sky or at night.
func set_cloud_shadow(amount: float) -> void:
	cloud_shadow = amount
	update_clouds()

func update_clouds() -> void:
	for m: ShaderMaterial in ground_materials.values()+pavement_materials.values():
		m.set_shader_parameter("cloud_shadow",cloud_shadow)
		m.set_shader_parameter("cloud_drift",cloud_drift)

func _ready() -> void:
	scenery = SceneryBatch.new()
	scenery.box_material_canonicalizer = canonicalize_box_material
	board_material.shader = BOARD_SHADER
	board_material.set_shader_parameter("wet",wet)
	flag_panel_material.shader = FLAG_PANEL_SHADER
	ultra_extras.name = "UltraExtras"
	ultra_extras.visible = false
	add_child(ultra_extras)
	scenery.name = "Scenery"
	add_child(scenery)
	ground_meshes = Node3D.new()
	ground_meshes.name = "GroundMeshes"
	add_child(ground_meshes)
	road_meshes = Node3D.new()
	road_meshes.name = "RoadMeshes"
	add_child(road_meshes)
	tree_material.shader = TREE_SHADER
	tree_material.set_shader_parameter("leaf_noise",Woodland.grain_texture())
	tree_material.set_shader_parameter("wet",wet)
	if not defer_build:
		for step: Callable in build_steps().values(): step.call()

# The circuit picker uses these same steps, with a frame between them.
func build_steps() -> Dictionary[String, Callable]:
	return {
		"Preparing the layout": _build_layout_inputs,
		"Planning the racing line": _build_track_line,
		"Building terrain": build_ground,
		"Building the road": build_road,
		"Placing barriers": build_barriers,
		"Building trackside scenery": build_scenery,
		"Preparing scenery for rendering": batch_scenery,
	}

func _build_layout_inputs() -> void:
	build_layout()
	if RoadProfile.FEATURES.has(circuit_id):
		profile_edges = RoadProfile.new(self)
		pit_join = minf(pit_join,minf(edge_at(LINE+pit_from,pit_side),edge_at(LINE+pit_to,pit_side))-LINE_MARGIN)
	bucket_road()
	set_air(usual_temp_c,Vector3.ZERO)
	build_bank_into()
	build_elevation()
	build_pit_route()
	survey_pit_bends()
	build_curb_reference()
	if profile_edges!=null:
		venue = VenueDetail.new(circuit_id)
		pavement_profile = PavementProfile.new(self)
		illumination = CircuitLight.new(self)
		boundaries = Boundary.new(self)
		survey_runoff_ground()

func _build_track_line() -> void:
	build_racing_line()
	plan_speeds(0.82,0.75)

# Each circuit builds its own centreline, headings and lap length.
func build_layout() -> void:
	pass

# Sets the road's half width in metres, and with it the racing line's limit, the banked width and
# where the pit lane joins. A circuit calls it before laying out its centreline.
func set_road_width(half: float) -> void:
	half_width = half
	line_limit = half-1.3
	bank_reach = half+CarModel.CURB_WIDTH
	pit_join = minf(PIT_JOIN,line_limit)

func build_curb_reference() -> void:
	# Curbs mark bends tighter than this fixed speed rule. It is independent of the
	# rivals so that tuning them never moves a curb.
	var segments := centres.size()-1
	curb_reference.resize(segments)
	for i in range(segments):
		var bend := absf(angle_difference(headings[posmod(i-2,segments)],headings[(i+2)%segments]))/(4*STEP)
		curb_reference[i] = clampf(sqrt(6.4/maxf(bend,0.001)),10,41)
	for i in range(segments*2-1,-1,-1):
		var j := i%segments
		var next := curb_reference[(j+1)%segments]
		curb_reference[j] = minf(curb_reference[j],sqrt(next*next+2*5.8*STEP))

func build_racing_line() -> void:
	# Each point moves to where the line through its neighbours at k and 2k stations either side
	# bends least (x = (4(a+b)-(a2+b2))/6, the minimum-curvature condition), kept within the road.
	# Repeating this at long then short spacings gives a line wide on entry, tight at the apex and
	# wide on exit. Pulling toward the neighbours' midpoint alone would give the shortest path,
	# which hugs the inside of a bend and makes it tighter than the road allows.
	var n := centres.size()-1
	var cx := PackedFloat32Array()
	var cz := PackedFloat32Array()
	var nx := PackedFloat32Array()
	var nz := PackedFloat32Array()
	# Keep each displaced coordinate and its offset in double precision. The right-hand
	# neighbour's centre and offset are still added separately, in the original order.
	var bounds := PackedVector2Array()
	bounds.resize(n)
	for i in range(n): bounds[i] = limits_at(i*STEP)
	var point_x := PackedFloat64Array()
	var point_z := PackedFloat64Array()
	var offset_x := PackedFloat64Array()
	var offset_z := PackedFloat64Array()
	point_x.resize(n)
	point_z.resize(n)
	offset_x.resize(n)
	offset_z.resize(n)
	for i in range(n):
		cx.append(centres[i].x)
		cz.append(centres[i].z)
		nx.append(cos(headings[i]))
		nz.append(sin(headings[i]))
		offset_x[i] = nx[i]*0.0
		offset_z[i] = nz[i]*0.0
		point_x[i] = cx[i]+offset_x[i]
		point_z[i] = cz[i]+offset_z[i]
	line.resize(n)
	line.fill(0.0)
	for pass_setting: Vector2i in [Vector2i(25,50),Vector2i(12,50),Vector2i(5,50),Vector2i(2,30)]:
		var k := pass_setting.x
		for sweep in range(pass_setting.y):
			for i in range(n):
				var a := posmod(i-k,n)
				var b := (i+k)%n
				var mx := (point_x[a]+cx[b]+offset_x[b])*0.5
				var mz := (point_z[a]+cz[b]+offset_z[b])*0.5
				var a2 := posmod(i-2*k,n)
				var b2 := (i+2*k)%n
				mx = (mx*8.0-(point_x[a2]+cx[b2]+offset_x[b2]))/6.0
				mz = (mz*8.0-(point_z[a2]+cz[b2]+offset_z[b2]))/6.0
				var x := cx[i]
				var z := cz[i]
				var normal_x := nx[i]
				var normal_z := nz[i]
				var target := (mx-x)*normal_x+(mz-z)*normal_z
				var offset := line[i]
				line[i] = clampf(offset+(target-offset)*0.7,bounds[i].x,bounds[i].y)
				# Later stations in this sweep see this station's rounded Float32 offset.
				var rounded := line[i]
				var dx := normal_x*rounded
				var dz := normal_z*rounded
				offset_x[i] = dx
				offset_z[i] = dz
				point_x[i] = x+dx
				point_z[i] = z+dz
	var shape := line_shape(line)
	line_curvature = shape[0]
	line_length = shape[1]

# Curvature (1/m) and length (m) of each step of a line given as offsets from the centreline.
func line_shape(offsets: PackedFloat32Array) -> Array[PackedFloat32Array]:
	var n := offsets.size()
	var points := PackedVector3Array()
	var curvature := PackedFloat32Array()
	var lengths := PackedFloat32Array()
	points.resize(n)
	curvature.resize(n)
	lengths.resize(n)
	for i in range(n):
		points[i] = offset_point(i,offsets)
	for i in range(n):
		var before := points[posmod(i-3,n)]
		var here := points[i]
		var after := points[(i+3)%n]
		curvature[i] = 1.0/bend_radius(before,here,after)
		lengths[i] = here.distance_to(points[(i+1)%n])
	return [curvature,lengths]

# A driver's own line: the racing line using this share of the road's width, with every
# bend taken this many metres later (negative: earlier, so an earlier turn-in and apex).
func styled_line(width: float, apex_shift: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(line.size())
	for i in range(line.size()):
		result[i] = clamp_lane(i*STEP,line_at(i*STEP-apex_shift)*width)
	return result

# A driver's own line and speed plan, as [offsets, plan]. braking is the share of the car's
# braking limit they use, and their cornering share is then set so that the planned lap
# matches lap, the shared plan's lap: a later braker carries less speed through the bend,
# and a tighter line asks for more grip. The cornering share stays at or below MAX_GRIP;
# where that is not enough (a narrow line on a street circuit), the line moves halfway and
# then all the way back to the racing line.
const MAX_GRIP := 0.98
func styled_driver(width: float, apex_shift: float, grip: float, braking: float, lap: float) -> Array:
	var offsets := line
	var plan := PackedFloat32Array()
	for blend: float in [1.0,0.5,0.0]:
		offsets = styled_line(1.0+(width-1.0)*blend,apex_shift*blend)
		var shape := line_shape(offsets)
		# Secant steps on the cornering share; the lap time changes smoothly with it.
		var low := grip*0.85
		var a := grip
		plan = plan_for(shape[0],shape[1],a,braking)
		var miss_a := estimate_plan(plan,shape[1])-lap
		var b := clampf(grip*(1.0+signf(miss_a)*0.02),low,MAX_GRIP)
		for step in range(5):
			if absf(miss_a)<lap*0.0005 or is_equal_approx(a,b): break
			plan = plan_for(shape[0],shape[1],b,braking)
			var miss_b := estimate_plan(plan,shape[1])-lap
			var next := clampf(b-miss_b*(b-a)/(miss_b-miss_a),low,MAX_GRIP) if not is_equal_approx(miss_a,miss_b) else b
			a = b
			miss_a = miss_b
			b = next
		if miss_a<lap*0.003: break
	return [offsets,plan]

# Named corners as [station, name], for the Time Trial debrief.
func corner_marks() -> Array:
	return []

# Where each named corner begins as [station from 0 to length_m, name], in station order.
func corner_starts() -> Array:
	return []

# The first named corner between two stations, or "" when there is none.
func corner_between(from_s: float, to_s: float) -> String:
	for mark: Array in corner_marks():
		var ahead := fposmod(float(mark[0])-from_s,length_m)
		if ahead<=to_s-from_s: return str(mark[1])
	return ""

func offset_point(i: int, offsets: PackedFloat32Array) -> Vector3:
	return Vector3(centres[i].x+cos(headings[i])*offsets[i],0,centres[i].z+sin(headings[i])*offsets[i])

# Share of the standard sea-level air density (15 °C) at an altitude in metres and an air
# temperature in °C: the ISA standard pressure at that altitude, at that temperature. NAN
# celsius uses the standard atmosphere's own temperature there.
static func density_at(metres: float, celsius := NAN) -> float:
	if is_nan(celsius): return pow(1.0-2.25577e-5*metres,4.2559)
	return pow(1.0-2.25577e-5*metres,5.25588)*288.15/(273.15+celsius)

# Sets the session's air: temperature in °C (NAN for the standard atmosphere) and wind in m/s.
# The caller plans the speeds again afterwards.
func set_air(celsius: float, wind_velocity: Vector3) -> void:
	air_temp_c = celsius
	air_density = density_at(altitude_m,celsius)
	# The 2026 hybrid's top is its gearing: its drive, which the plans integrate, sets the speed it
	# reaches on each straight.
	top_speed = geared_top if chassis_2026 else minf(CAR_TOP_SPEED*pow(air_density*drag_scale,-1.0/3.0),geared_top)
	wind = Vector3(wind_velocity.x,0,wind_velocity.z)
	# Trees sway a little in still air and more as the wind rises; cloud shadows drift with it.
	tree_material.set_shader_parameter("sway",0.012+0.004*wind.length())
	cloud_drift = Vector2(wind.x,wind.z) if wind.length_squared()>0.25 else Vector2(1.5,0.6)
	update_clouds()
	tailwinds.clear()
	top_speeds.clear()
	if wind.length_squared()<0.01 or centres.size()<2: return
	var n := centres.size()-1
	tailwinds.resize(n)
	top_speeds.resize(n)
	# The top speed scales from the measured one by the drag model's top speed in this wind.
	var still := model_top_speed(0.0)
	for i in range(n):
		var along := centres[i+1]-centres[i]
		along.y = 0.0
		tailwinds[i] = wind.dot(along.normalized())
		top_speeds[i] = geared_top if chassis_2026 else minf(top_speed*model_top_speed(tailwinds[i])/still,geared_top)

# The circuit's usual setup: the one the rivals run.
func default_setup() -> Dictionary:
	return CarSetup.circuit_default(circuit_id)

# Plans from now on are for this setup. The caller plans the speeds again afterwards.
func set_setup(setup: Dictionary) -> void:
	if setup==car_setup: return
	car_setup = setup.duplicate()
	downforce_scale = CarSetup.downforce(setup)*chassis_aero
	drag_scale = CarSetup.drag(setup)
	geared_top = GEARED_TOP_SPEED/(CarSetup.gear_scale(setup)*chassis_gearing())
	brake_keep = CarSetup.brake_keep(setup)
	drive_pull = CarSetup.pull(setup)
	set_air(air_temp_c,wind)

# The speed in m/s where the drag model's power-limited drive runs out, with this tailwind.
func model_top_speed(tail_wind: float) -> float:
	var low := 20.0
	var high := 120.0
	for step in range(30):
		var middle := (low+high)*0.5
		if CAR_DRIVE_POWER/(car_mass*middle)>air_drag(middle,tail_wind): low = middle
		else: high = middle
	return (low+high)*0.5

# Wind along the direction of travel at station index i, in m/s; positive is a tailwind.
func tail_at(i: int) -> float:
	return tailwinds[i%tailwinds.size()] if not tailwinds.is_empty() else 0.0

# Top speed in m/s at station index i.
func top_at(i: int) -> float:
	return top_speeds[i%top_speeds.size()] if not top_speeds.is_empty() else top_speed

# Top speed in m/s at a station in metres.
func top_speed_at(s: float) -> float:
	return top_at(floori(fposmod(s,length_m)/STEP))

# Deceleration in m/s² from air drag and the car's other speed-dependent losses. tail_wind is
# the wind along the direction of travel: the air drag follows the car's speed through the air.
# A crosswind adds under 1% to that speed at racing speeds and is left out.
func air_drag(speed: float, tail_wind := 0.0, straight_mode := false) -> float:
	var air := speed-tail_wind
	var flaps := CarModel.STRAIGHT_DRAG if straight_mode else 1.0
	return (speed*CarModel.DRAG_LINEAR+CarModel.DRAG_SQUARE*drag_scale*air_density*flaps*air*absf(air))/car_mass

# Most the rear tyres can drive the planning car forward at a speed, in m/s².
func drive_grip(speed: float) -> float:
	if not chassis_2026: return CAR_DRIVE_ACCEL
	return CAR_DRIVE_ACCEL+HYBRID_DRIVE_AERO*downforce_scale/chassis_aero*speed*speed

# Share of the power unit's power the planning car puts down at the wheels.
func plan_driveline() -> float:
	return CarModel.DRIVELINE_EFFICIENCY*(HYBRID_PLAN_POWER if chassis_2026 else 1.0)

# The car's net acceleration on the throttle at a speed, in m/s², on level road. Given a station
# index i, the hybrid planning car (hybrid_plan) drives with that stretch's power from the
# Balanced deployment map and Straight Mode drag in the active aero zones.
func drive_accel(speed: float, tail_wind := 0.0, i := -1) -> float:
	if hybrid_plan and i>=0 and not ers_drive.is_empty():
		var power := hybrid_power(i,speed)*plan_driveline()
		return minf(drive_grip(speed),power*drive_pull/(car_mass*maxf(speed,1.0)))-air_drag(speed,tail_wind,straight_at(i))
	return minf(CAR_DRIVE_ACCEL,CAR_DRIVE_POWER*drive_pull/(car_mass*maxf(speed,1.0)))-air_drag(speed,tail_wind)

# The hybrid planning car (Phase 6), on when every car is a hybrid: it drives with the engine plus
# what the Balanced map does at each stretch flat out (deploy with the taper, clip, or neither),
# with Straight Mode drag in the active aero zones. With the 2026 chassis its top is the gearing
# (set_chassis), so its drive sets the speed each straight reaches. Cornering and braking stay on
# Corner Mode. ers_drive holds
# the Balanced map's choice per stretch: 2 deploy, 1 neither, 0 clip.
var hybrid_plan := false
var ers_drive := PackedByteArray()

func set_hybrid_plan(on: bool) -> void:
	set_chassis(on)
	if on and ers_price.is_empty(): build_ers_maps()
	hybrid_plan = on

# The 2026 chassis (car.gd CHASSIS_MASS and CHASSIS_DOWNFORCE) for the plans, or today's. Its
# lighter car carries less downforce, so the grip and braking from downforce per unit of weight
# change by chassis_aero. The active aero zones and deployment maps follow the chassis, so a
# change clears them to be built again; the caller plans the speeds again afterwards.
var car_mass := CAR_MASS
var chassis_aero := 1.0
var chassis_2026 := false

func set_chassis(on: bool) -> void:
	if on==chassis_2026: return
	chassis_2026 = on
	car_mass = CAR_MASS*(CarModel.CHASSIS_MASS if on else 1.0)
	chassis_aero = CarModel.CHASSIS_DOWNFORCE/CarModel.CHASSIS_MASS*CarModel.PLAN_AERO_GRIP if on else 1.0
	downforce_scale = CarSetup.downforce(car_setup)*chassis_aero
	aero_zones.clear()
	ers_price.clear()
	ers_drive.clear()
	geared_top = GEARED_TOP_SPEED/(CarSetup.gear_scale(car_setup)*chassis_gearing())
	set_air(air_temp_c,wind)

# The chassis's gears against today's: the 2026 hybrid's are longer.
func chassis_gearing() -> float:
	return CarModel.HYBRID_GEARING if chassis_2026 else 1.0

# Power at the crankshaft in watts the hybrid planning car drives with at station index i.
func hybrid_power(i: int, speed: float) -> float:
	var PowerUnit = CarModel.PowerUnit
	var choice := ers_drive[mini(i/ERS_STRIDE,ers_drive.size()-1)]
	if choice==2: return PowerUnit.ICE_POWER+PowerUnit.K_POWER*clampf((PowerUnit.TAPER_ZERO-speed)/(PowerUnit.TAPER_ZERO-PowerUnit.TAPER_FULL),0.0,1.0)
	if choice==0: return PowerUnit.ICE_POWER-CarModel.CLIP_POWER
	return PowerUnit.ICE_POWER

func straight_at(i: int) -> bool:
	return not aero_zones.is_empty() and aero_zones[i%aero_zones.size()]==1

# Active aero zones (2026 Straight Mode): stretches where a car may open its wing flaps for less
# drag, worked out once a session from the racing line and the circuit's usual setup. A station
# qualifies when its bend could be taken flat out at the top speed with Straight Mode's reduced
# downforce using at most AERO_ZONE_GRIP of that grip, and the plan does not brake within
# AERO_ZONE_BRAKE_GAP metres after it. Runs shorter than AERO_ZONE_MIN metres are dropped.
# aero_zones holds 1 for each station inside a zone; it is empty until built.
const AERO_ZONE_MIN := 250.0
const AERO_ZONE_BRAKE_GAP := 40.0
const AERO_ZONE_GRIP := 0.7
# The plan slows by more than this many m/s from one station to the next where braking starts;
# smaller changes are the top speed following the wind.
const AERO_ZONE_BRAKING := 0.15
var aero_zones := PackedByteArray()

func build_aero_zones() -> void:
	# The deployment maps use the zones, so they are worked out again after them.
	ers_price.clear()
	ers_drive.clear()
	var plan := speed_plan(1.0,1.0)
	var n := plan.size()
	aero_zones.resize(n)
	aero_zones.fill(0)
	if n==0: return
	var open := PackedByteArray()
	open.resize(n)
	# Found for the cars that race: their top speed and their Straight Mode downforce.
	var circuit_downforce := downforce_scale
	for i in range(n):
		var v := top_at(i)
		var air := maxf(v-tail_at(i),0.0)
		var grip := CAR_LATERAL+CAR_LATERAL_AERO*circuit_downforce*CarModel.STRAIGHT_DOWNFORCE*air_density*air*air
		open[i] = 1 if v*v*absf(line_curvature[i])<=AERO_ZONE_GRIP*grip else 0
	var gap := ceili(AERO_ZONE_BRAKE_GAP/STEP)
	for i in range(n):
		if plan[(i+1)%n]<plan[i]-AERO_ZONE_BRAKING:
			for k in range(gap+1): open[posmod(i-k,n)] = 0
	var start := open.find(0)
	if start<0:
		aero_zones = open
		return
	var run := PackedInt32Array()
	var run_length := 0.0
	for k in range(1,n+1):
		var i := (start+k)%n
		if open[i]==1:
			run.append(i)
			run_length += line_length[i]
		else:
			if run_length>=AERO_ZONE_MIN:
				for j in run: aero_zones[j] = 1
			run.clear()
			run_length = 0.0

# Deployment maps (2026 energy management), worked out once a session from the racing line, the
# circuit's usual setup and Straight Mode drag in the active aero zones. A quick lap of the
# planning car, ERS_STRIDE stations at a time, gives each stretch a value: the time a joule buys
# there, (metres to the next braking point + ERS_RUN_ON) / speed³ (a joule's extra speed lasts
# until the car brakes, and is worth most where the car is slow). Each mode has a price: flat out,
# the MGU-K deploys where the value beats the price and harvests (super-clips) where it falls
# below it, both after their losses, so it spends where energy buys most time and clips at the
# ends of straights where it costs least. The circuit's energy plan (energy_plan.gd) then weighs the
# main straight up, or stops spending above a speed, to match real top speeds. The price is found
# by bisection so the lap ends with the mode's change in the store: ERS_MODE_CHANGE joules from
# half full (Qualifying: from full to empty). Each mode also keeps the store's planned change since
# the line along the lap, which the car follows (car.gd ers_choice), so modelling errors do not add
# up from lap to lap.
const ERS_STRIDE := 4
const ERS_RUN_ON := 20.0
const ERS_MODE_CHANGE := [0.5e6,0.0,-0.5e6,0.0]
# Each mode's plan sits as low in the store as it can: its lowest point along the lap is this
# share of the window. A plan anchored higher never uses the bottom of the store, overfills it
# where the car brakes and throws that harvest away, and has to clip on the straights instead.
# Push spends down to this level and no further.
const ERS_LOW := 0.1
const ERS_BISECTIONS := 30
# The value of each stretch, the price of each mode, each mode's planned change in the store
# since the line (per stretch, in joules) and its simulated lap time. Empty until built.
# ers_value holds the values the quick lap uses: Balanced's, except while Qualifying's is planned.
# ers_values holds each mode's own.
var ers_value := PackedFloat32Array()
var ers_values: Array[PackedFloat32Array] = []
# The store in joules each stretch keeps for the main straight: the MGU-K deploys there only above
# it. ers_reserve is the quick lap's, ers_reserves each mode's.
var ers_reserve := PackedFloat32Array()
var ers_reserves: Array[PackedFloat32Array] = []
# The circuit's energy plan (energy_plan.gd), and 1 for each stretch of its main straight: the run
# between two braking points where the car without the hybrid's help goes fastest.
var energy_plan := {}
var ers_main := PackedByteArray()
var ers_price := PackedFloat32Array()
var ers_change: Array[PackedFloat32Array] = []
var ers_lap := PackedFloat32Array()
# Each mode's store level at the line, in joules, that its planned change is counted from.
var ers_level := PackedFloat32Array()
# Each mode's price from ers_split stretches past the line (in lap order) to the line: on a
# Qualifying lap, once the store has run empty, the rest of the lap is priced on its own so the
# energy harvested after that is spent by the line. Other modes keep one price.
var ers_late_price := PackedFloat32Array()
var ers_split := PackedInt32Array()
# Manual Override: (detection station, straight's start, straight's end) in metres for the longest
# straights, at most OVERRIDE_POINTS of them, each at least OVERRIDE_STRAIGHT metres long (the
# longest counts whatever its length). The detection point lies OVERRIDE_DETECT metres before
# the straight starts.
const OVERRIDE_POINTS := 2
const OVERRIDE_STRAIGHT := 500.0
const OVERRIDE_DETECT := 150.0
var override_points: Array[Vector3] = []
# The quick lap's stretches: length, speed limit, tail wind, slope, drag factor.
var ers_length := PackedFloat32Array()
var ers_limit := PackedFloat32Array()
var ers_tail := PackedFloat32Array()
var ers_climb := PackedFloat32Array()
var ers_drag := PackedFloat32Array()
var ers_entry := 0.0
# On a Qualifying lap the MGU-K spends what is left from the lap's last braking point to the line,
# whatever the price, below the energy plan's ease speed: ers_dump_from is that stretch's place in
# lap order from the line.
var ers_dump_from := 0
# 1 for each stretch where the latest quick lap braked.
var ers_braking := PackedByteArray()

func build_ers_maps() -> void:
	var PowerUnit = CarModel.PowerUnit
	if aero_zones.is_empty(): build_aero_zones()
	var plan := speed_plan(1.0,1.0)
	var n := plan.size()
	var blocks := ceili(float(n)/ERS_STRIDE)
	ers_length.resize(blocks)
	ers_length.fill(0.0)
	ers_limit.resize(blocks)
	ers_limit.fill(INF)
	ers_tail.resize(blocks)
	ers_tail.fill(0.0)
	ers_climb.resize(blocks)
	ers_climb.fill(0.0)
	ers_drag.resize(blocks)
	ers_drag.fill(0.0)
	for i in range(n):
		var b := i/ERS_STRIDE
		var share := 1.0/mini(ERS_STRIDE,n-b*ERS_STRIDE)
		ers_length[b] += line_length[i]
		ers_limit[b] = minf(ers_limit[b],plan[i])
		ers_tail[b] += tail_at(i)*share
		ers_climb[b] += climb(i)*share
		ers_drag[b] += (CarModel.STRAIGHT_DRAG if aero_zones[i]==1 else 1.0)*share
	var power_unit = PowerUnit.new()
	power_unit.configure()
	var window: float = PowerUnit.STORE_WINDOW
	ers_entry = plan[floori(LINE/STEP)%n]
	ers_value.resize(blocks)
	ers_reserve.resize(blocks)
	ers_change.clear()
	ers_price.resize(PowerUnit.Mode.size())
	ers_lap.resize(PowerUnit.Mode.size())
	ers_late_price.resize(PowerUnit.Mode.size())
	ers_split.resize(PowerUnit.Mode.size())
	ers_split.fill(1<<30)
	# Values from a lap without the hybrid's help, then again from a Balanced lap.
	var speeds := PackedFloat32Array()
	speeds.resize(blocks)
	var unused := PackedFloat32Array()
	unused.resize(blocks)
	# The first lap crosses the line at the plan's limit; the second at the speed it really reaches.
	for lap in range(2): ers_run(-1.0,window*0.5,power_unit,unused,speeds)
	if energy_plan.is_empty(): energy_plan = EnergyPlan.of(circuit_id)
	find_main_straight(speeds)
	for pass_number in range(2):
		set_ers_values(speeds,energy_plan.race)
		var price := ers_solve(window*0.5,window*0.5,power_unit)
		ers_run(price,window*0.5,power_unit,unused,speeds)
	# The level for Balanced (and Harvest), found from its own plan's lowest point; Push starts
	# its 0.5 MJ higher, Qualifying full.
	var level := window*0.5
	for attempt in range(3):
		var price := ers_solve(level,level,power_unit)
		var low_change := PackedFloat32Array()
		low_change.resize(blocks)
		ers_run(price,level,power_unit,low_change,speeds)
		var lowest := 0.0
		for value in low_change: lowest = minf(lowest,value)
		level = clampf(window*ERS_LOW-lowest,window*ERS_LOW,window*0.5)
	ers_level.resize(PowerUnit.Mode.size())
	ers_level.fill(level)
	ers_level[PowerUnit.Mode.PUSH] = minf(level-float(ERS_MODE_CHANGE[PowerUnit.Mode.PUSH]),window)
	ers_level[PowerUnit.Mode.QUALIFYING] = window
	var race_values := ers_value.duplicate()
	var race_reserve := ers_reserve.duplicate()
	set_ers_values(speeds,energy_plan.qualifying,true)
	var qualifying_values := ers_value.duplicate()
	var qualifying_reserve := ers_reserve.duplicate()
	ers_values.clear()
	ers_reserves.clear()
	for mode in range(PowerUnit.Mode.size()):
		ers_value = qualifying_values if mode==PowerUnit.Mode.QUALIFYING else race_values
		ers_values.append(ers_value)
		ers_reserve = qualifying_reserve if mode==PowerUnit.Mode.QUALIFYING else race_reserve
		ers_reserves.append(ers_reserve)
		# Qualifying mode plans a qualifying session's lap, with its smaller harvest allowance.
		power_unit.configure(mode==PowerUnit.Mode.QUALIFYING)
		var start := ers_level[mode]
		var end := window*0.01 if mode==PowerUnit.Mode.QUALIFYING else start+float(ERS_MODE_CHANGE[mode])
		if mode==PowerUnit.Mode.PUSH: end = maxf(end,window*ERS_LOW)
		if mode==PowerUnit.Mode.QUALIFYING: ers_price[mode] = ers_fastest(start,power_unit)
		else: ers_price[mode] = ers_solve(start,end,power_unit)
		ers_late_price[mode] = ers_price[mode]
		if mode==PowerUnit.Mode.QUALIFYING: ers_price_late(mode,start,end,power_unit)
		var change := PackedFloat32Array()
		change.resize(blocks)
		var result := ers_run(ers_price[mode],start,power_unit,change,speeds,mode==PowerUnit.Mode.QUALIFYING,ers_late_price[mode],ers_split[mode])
		ers_lap[mode] = result.x
		ers_change.append(change)
	ers_value = race_values
	ers_reserve = race_reserve
	# The Balanced map's choice per stretch, for the hybrid planning car.
	var through: float = PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY
	var balanced: float = ers_price[PowerUnit.Mode.BALANCED]
	ers_drive.resize(blocks)
	for b in range(blocks):
		ers_drive[b] = 2 if ers_value[b]*through>balanced else (0 if ers_value[b]<balanced*through else 1)
	build_override_points()

# Each stretch's value from the speeds along a lap: metres to the next braking point, plus
# ERS_RUN_ON, over speed cubed. A stretch where the car brakes starts a new run. weights is the
# energy plan's [priority, ease, reserve]: the main straight counts priority times, nothing is worth
# spending above ease km/h, and the rest of the lap leaves reserve MJ in the store for the main
# straight. With one_lap (Qualifying) the reserve is free once the lap has passed that straight.
func set_ers_values(speeds: PackedFloat32Array, weights: Array, one_lap := false) -> void:
	var priority: float = weights[0]
	var ease_speed: float = weights[1]/3.6 if weights[1]>0.0 else INF
	var blocks := speeds.size()
	var first := floori(LINE/STEP)/ERS_STRIDE
	ers_dump_from = 0
	for k in range(blocks):
		var b := (first+k)%blocks
		if ers_braking[b]==1: ers_dump_from = k+1
	var run := 0.0
	for k in range(blocks*2-1,-1,-1):
		var b := k%blocks
		run = 0.0 if ers_braking[b]==1 else run+ers_length[b]
		ers_value[b] = (run+ERS_RUN_ON)/pow(maxf(speeds[b],10.0),3.0)
		if ers_main[b]==1: ers_value[b] *= priority
		if speeds[b]>ease_speed: ers_value[b] = 0.0
	ers_reserve.resize(blocks)
	var kept := not one_lap
	for k in range(blocks-1,-1,-1):
		var b := (first+k)%blocks
		if ers_main[b]==1: kept = true
		ers_reserve[b] = float(weights[2])*1e6 if kept and ers_main[b]==0 else 0.0

# Marks the main straight's stretches from the speeds and braking of the latest quick lap.
func find_main_straight(speeds: PackedFloat32Array) -> void:
	var blocks := speeds.size()
	ers_main.resize(blocks)
	ers_main.fill(0)
	var fastest := 0
	for b in range(blocks):
		if speeds[b]>speeds[fastest]: fastest = b
	# The fastest stretch is where the car starts to brake, so the straight runs back from it.
	ers_main[fastest] = 1
	for k in range(1,blocks):
		var b := posmod(fastest-k,blocks)
		if ers_braking[b]==1: break
		ers_main[b] = 1

# Qualifying's price: the one that gives the fastest lap from a store of start joules, whatever is
# left at the end (a full store cannot take the first braking zones' energy, so emptying it
# exactly is not always fastest). Searched over the same range as ers_solve, then refined.
func ers_fastest(start: float, power_unit) -> float:
	var unused := PackedFloat32Array()
	unused.resize(ers_value.size())
	var entry := ers_entry
	var best := 0.0
	var best_time := INF
	var step := (log(1.0)-log(1e-9))/24.0
	var centre := (log(1.0)+log(1e-9))*0.5
	var span := 12
	for round in range(3):
		for k in range(-span,span+1):
			var candidate := centre+k*step
			ers_entry = entry
			var time := ers_run(exp(candidate),start,power_unit,unused,unused,true).x
			if time<best_time:
				best_time = time
				best = candidate
		centre = best
		step /= 6.0
		span = 4
	ers_entry = entry
	return exp(best)

# Prices the rest of a Qualifying lap after the store last runs empty, so the lap ends with end
# joules: the store's limit splits the lap, and each part can have its own price.
func ers_price_late(mode: int, start: float, end: float, power_unit) -> void:
	var blocks := ers_value.size()
	var change := PackedFloat32Array()
	change.resize(blocks)
	var unused := PackedFloat32Array()
	unused.resize(blocks)
	var entry := ers_entry
	var result := ers_run(ers_price[mode],start,power_unit,change,unused,true)
	if result.y<=end*2.0:
		ers_entry = entry
		return
	var first := floori(LINE/STEP)/ERS_STRIDE
	var split := -1
	for k in range(blocks):
		if start+change[(first+k)%blocks]<=1.0: split = k+1
	if split<0 or split>=blocks:
		ers_entry = entry
		return
	var low := log(1e-9)
	var high := log(ers_price[mode])
	for k in range(ERS_BISECTIONS):
		var middle := (low+high)*0.5
		ers_entry = entry
		if ers_run(ers_price[mode],start,power_unit,unused,unused,true,exp(middle),split).y<end: low = middle
		else: high = middle
	ers_entry = entry
	ers_late_price[mode] = exp((low+high)*0.5)
	ers_split[mode] = split

# The price for which a lap that starts with start joules in the store ends with end joules.
# A higher price deploys less and clips more, so the store ends fuller.
func ers_solve(start: float, end: float, power_unit) -> float:
	var low := log(1e-9)
	var high := log(1.0)
	var unused := PackedFloat32Array()
	unused.resize(ers_value.size())
	var entry := ers_entry
	for k in range(ERS_BISECTIONS):
		var middle := (low+high)*0.5
		ers_entry = entry
		if ers_run(exp(middle),start,power_unit,unused,unused).y<end: low = middle
		else: high = middle
	ers_entry = entry
	return exp((low+high)*0.5)

# One lap of the planning car from the line with the hybrid following a price (below zero: no
# hybrid), the store starting at start joules. Fills change with the store's change since the line
# at the end of each stretch and speeds with the speed entering it. Returns (lap time, store at
# the end, speed at the end). The next lap starts at that speed.
func ers_run(early_price: float, start: float, power_unit, change: PackedFloat32Array, speeds: PackedFloat32Array, dump := false, late_price := -1.0, split := 1<<30) -> Vector3:
	var PowerUnit = CarModel.PowerUnit
	var blocks := ers_length.size()
	var through: float = PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY
	var window: float = PowerUnit.STORE_WINDOW
	var driveline: float = plan_driveline()
	var rear: float = 1.0-CarModel.BRAKE_FRONT_SHARE
	var first := floori(LINE/STEP)/ERS_STRIDE
	var soc := start
	var harvested := 0.0
	var time := 0.0
	var fast_clip: float = energy_plan.get("clip_seconds",CarModel.CLIP_FAST_SECONDS)
	var clip: float = energy_plan.get("clip",CarModel.CLIP_POWER)
	if ers_braking.size()!=blocks: ers_braking.resize(blocks)
	var v := ers_entry
	for k in range(blocks):
		var b := (first+k)%blocks
		speeds[b] = v
		var price := late_price if k>=split else early_price
		var emptying := dump and k>=ers_dump_from and ers_value[b]>0.0
		ers_braking[b] = 0
		var length := ers_length[b]
		var limit := ers_limit[b]
		var air := maxf(v-ers_tail[b],0.0)
		var resist := (v*CarModel.DRAG_LINEAR+CarModel.DRAG_SQUARE*drag_scale*air_density*ers_drag[b]*air*air)/car_mass+ers_climb[b]
		var room := minf(window-soc,power_unit.harvest_cap-harvested)
		var gained := 0.0
		var after := 0.0
		if limit<v-0.01:
			# Braking: the MGU-K takes the rear axle's share of the kinetic energy, up to its power.
			after = limit
			ers_braking[b] = 1
			var spent := length*2.0/(v+after)
			gained = minf(rear*0.5*car_mass*(v*v-after*after),PowerUnit.K_POWER*spent)*through
		else:
			var ice: float = PowerUnit.ICE_POWER*driveline*drive_pull
			var free := minf(drive_grip(v),ice/(car_mass*maxf(v,1.0)))-resist
			if sqrt(maxf(v*v+2.0*free*length,0.0))>=limit:
				# Held at the limit at part throttle: the engine runs at full load and the MGU-K stores
				# what the road does not need. Not on a Qualifying lap's run to the line, where the
				# energy could not be spent.
				after = limit
				var spent := length*2.0/(v+after)
				var need := maxf(resist*car_mass*v/(driveline*drive_pull),0.0)
				if not emptying: gained = minf(PowerUnit.K_POWER,maxf(PowerUnit.ICE_POWER-need,0.0))*spent*through
			else:
				var k_power := 0.0
				if price>=0.0:
					if (ers_value[b]*through>price or emptying) and soc>ers_reserve[b]:
						k_power = PowerUnit.K_POWER*power_unit.taper(v)
						# Past the tyres' grip the extra power is not used.
						k_power = clampf(drive_grip(v)*car_mass*maxf(v,1.0)/(driveline*drive_pull)-PowerUnit.ICE_POWER,0.0,k_power)
					elif ers_value[b]<price*through and room>0.0 and v>=CarModel.CLIP_MIN_SPEED and not emptying:
						k_power = -clip if fast_clip>0.0 else -CarModel.CLIP_POWER
				var push := minf(drive_grip(v),(PowerUnit.ICE_POWER+k_power)*driveline*drive_pull/(car_mass*maxf(v,1.0)))-resist
				after = minf(limit,sqrt(maxf(v*v+2.0*push*length,1.0)))
				var spent := length*2.0/(v+after)
				if k_power>0.0: soc = maxf(soc-k_power*spent/through,0.0)
				else:
					gained = -k_power*spent*through
					if k_power<0.0: fast_clip -= spent
		gained = minf(gained,maxf(room,0.0))
		soc += gained
		harvested += gained
		time += length*2.0/maxf(v+after,0.5)
		change[b] = soc-start
		v = after
	ers_entry = v
	return Vector3(time,soc,v)

# The stretch of the deployment maps at a station in metres.
func ers_block(s: float) -> int:
	return mini(floori(fposmod(s,length_m)/STEP)/ERS_STRIDE,ers_value.size()-1)

# A mode's value of deploying at station s (below zero when there are no maps).
func ers_value_at(mode: int, s: float) -> float:
	if ers_values.is_empty(): return -1.0
	return ers_values[mode][ers_block(s)]

# The store in joules a mode keeps at station s for the main straight.
func ers_reserve_at(mode: int, s: float) -> float:
	if ers_reserves.is_empty(): return 0.0
	return ers_reserves[mode][ers_block(s)]

# Whether station s is on the main straight (find_main_straight).
func on_main_straight(s: float) -> bool:
	return not ers_main.is_empty() and ers_main[ers_block(s)]==1

# A mode's planned change in the store since the line, at station s, in joules.
func ers_change_at(mode: int, s: float) -> float:
	if ers_change.is_empty(): return 0.0
	return ers_change[mode][ers_block(s)]

# A mode's price at station s (below zero when there are no maps).
func ers_price_at(mode: int, s: float) -> float:
	if ers_price.is_empty(): return -1.0
	var blocks := ers_value.size()
	var k := (ers_block(s)-floori(LINE/STEP)/ERS_STRIDE+blocks)%blocks
	return ers_late_price[mode] if k>=ers_split[mode] else ers_price[mode]

# Whether station s lies on the run from the lap's last braking point to the line, below the
# Qualifying map's ease speed.
func ers_dump_at(s: float) -> bool:
	if ers_value.is_empty(): return false
	var blocks := ers_value.size()
	var b := ers_block(s)
	if ers_values.is_empty() or ers_values[CarModel.PowerUnit.Mode.QUALIFYING][b]<=0.0: return false
	return (b-floori(LINE/STEP)/ERS_STRIDE+blocks)%blocks>=ers_dump_from

# A mode's planned change in the store over a whole lap from the line, in joules.
func ers_lap_change(mode: int) -> float:
	if ers_change.is_empty(): return 0.0
	var blocks := ers_value.size()
	return ers_change[mode][(floori(LINE/STEP)/ERS_STRIDE+blocks-1)%blocks]

func build_override_points() -> void:
	override_points.clear()
	var zones := aero_zone_list()
	zones.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y-a.x>b.y-b.x)
	for zone in zones:
		if override_points.size()>=OVERRIDE_POINTS: break
		if zone.y-zone.x<OVERRIDE_STRAIGHT and not override_points.is_empty(): break
		override_points.append(Vector3(fposmod(zone.x-OVERRIDE_DETECT,length_m),fposmod(zone.x,length_m),fposmod(zone.y,length_m)))

# Fuel in kilograms the hybrid burns on one flying lap that follows a plan. Its engine runs at
# full load whenever the driver is on the throttle (the MGU-K stores what the road does not
# need), so the fuel follows the time on the throttle: everywhere the car does not slow. The
# MGU-K helps it accelerate, from the line, until it has given back the lap's harvest less its
# losses both ways, as a car in Balanced mode does.
func hybrid_fuel_per_lap(plan: PackedFloat32Array) -> float:
	var PowerUnit = CarModel.PowerUnit
	var power_unit = PowerUnit.new()
	power_unit.configure()
	var budget: float = power_unit.harvest_cap*PowerUnit.STORE_EFFICIENCY*PowerUnit.K_EFFICIENCY
	var n := plan.size()
	var v := plan[0]
	var on_throttle := 0.0
	for lap in range(2):
		on_throttle = 0.0
		var left := budget
		for i in range(n):
			var k: float = PowerUnit.K_POWER*power_unit.taper(v) if left>0.0 else 0.0
			var wheel_power: float = (PowerUnit.ICE_POWER+k)*plan_driveline()
			var resist := air_drag(v,tail_at(i),straight_at(i))+climb(i)
			var full := wheel_power*drive_pull/(car_mass*maxf(v,1.0))
			var push := minf(drive_grip(v),full)-resist
			var after := minf(plan[i],sqrt(v*v+2.0*maxf(push,0.0)*line_length[i]))
			if after>=v-0.01:
				var spent := line_length[i]*2.0/maxf(v+after,0.5)
				# Held by the tyres or by the plan, the engine runs at part throttle.
				var need := (after*after-v*v)/(2.0*line_length[i])+resist
				on_throttle += spent*clampf(need/maxf(full,0.01),0.0,1.0)
				if after>v+0.01: left -= k*spent
			v = after
	return PowerUnit.ICE_POWER*on_throttle/PowerUnit.FUEL_ENERGY

# Whether a station in metres lies in an active aero zone.
func aero_zone_at(s: float) -> bool:
	if aero_zones.is_empty(): return false
	return aero_zones[floori(fposmod(s,length_m)/STEP)%aero_zones.size()]==1

# The active aero zones as (start, end) stations in metres from the centreline's start, in lap
# order; a zone across the start line ends past length_m.
func aero_zone_list() -> Array[Vector2]:
	var zones: Array[Vector2] = []
	var n := aero_zones.size()
	var start := aero_zones.find(0)
	if start<0:
		if n>0: zones.append(Vector2(0.0,length_m))
		return zones
	var from := -1
	for k in range(1,n+1):
		var i := (start+k)%n
		if aero_zones[i]==1 and from<0: from = start+k
		elif aero_zones[i]==0 and from>=0:
			zones.append(Vector2(fposmod(from*STEP,length_m),fposmod(from*STEP,length_m)+(start+k-from)*STEP))
			from = -1
	return zones

# Deceleration in m/s² that the slope at station index i adds; negative downhill.
func climb(i: int) -> float:
	return GRAVITY*grades[i%grades.size()] if not grades.is_empty() else 0.0

# The road's vertical curvature at station index i, in 1/m.
func dip(i: int) -> float:
	return dips[i%dips.size()] if not dips.is_empty() else 0.0

func build_elevation() -> void:
	grades.clear()
	dips.clear()
	var n := centres.size()-1
	var heights := PackedFloat32Array()
	heights.resize(n)
	# On a circuit with surveyed tilt the centreline is lowered by the lift that tilt adds, so the
	# height is read from the road itself.
	var surveyed := profile_edges!=null and not profile_edges.folds.is_empty()
	for i in range(n): heights[i] = road(i*STEP).y if surveyed else centres[i].y
	var flat := true
	for i in range(n):
		if absf(heights[i]-heights[0])>0.05: flat = false
	if flat: return
	grades.resize(n)
	dips.resize(n)
	var reach := ELEVATION_SPAN*STEP
	for i in range(n):
		var before := heights[posmod(i-ELEVATION_SPAN,n)]
		var here := heights[i]
		var after := heights[(i+ELEVATION_SPAN)%n]
		grades[i] = (after-before)/(2.0*reach)
		dips[i] = (before-2.0*here+after)/(reach*reach)

# The car's load as a share of its weight from the road's vertical curvature at a speed:
# more in a dip, less over a crest.
static func dip_load(speed: float, curvature: float) -> float:
	return maxf(1.0+speed*speed*curvature/GRAVITY,0.2)

# Horizontal cornering acceleration in m/s² the tyres allow at this speed. bank is the road's
# slope toward the inside of the bend in radians: the slope carries part of the turn, and the
# extra load it puts on the tyres adds grip. curvature is the road's vertical curvature (1/m):
# a dip presses the car into the road and a crest lifts it. tail_wind is the wind along the
# direction of travel: the downforce follows the car's speed through the air.
func lateral_limit(speed: float, grip: float, bank := 0.0, curvature := 0.0, tail_wind := 0.0) -> float:
	var air := maxf(speed-tail_wind,0.0)
	var aero := grip*CAR_LATERAL_AERO*downforce_scale*air_density*air*air
	var load := dip_load(speed,curvature)
	if bank==0.0: return grip*CAR_LATERAL*load+aero
	var friction := grip*CAR_LATERAL/GRAVITY
	var bank_cos := cos(bank)
	var bank_sin := sin(bank)
	return ((grip*CAR_LATERAL*bank_cos+GRAVITY*bank_sin)*load+aero)/maxf(bank_cos-friction*bank_sin,0.3)

# Highest speed in m/s for a bend of this curvature (1/m), at most the circuit's top speed.
# Over a crest it is also the speed that keeps CREST_LOAD of the car's weight on the tyres.
# tail_wind is the wind along the direction of travel, and top the top speed there.
func corner_limit(bend: float, grip: float, bank := 0.0, curvature := 0.0, tail_wind := 0.0, top := -1.0) -> float:
	var friction := grip*CAR_LATERAL/GRAVITY
	var bank_cos := cos(bank)
	var bank_sin := sin(bank)
	var need := bend*maxf(bank_cos-friction*bank_sin,0.3)-curvature*(friction*bank_cos+bank_sin)
	var limit := top if top>0.0 else top_speed
	limit = minf(limit,balance_speed(need,grip*CAR_LATERAL*bank_cos+GRAVITY*bank_sin,grip*CAR_LATERAL_AERO*downforce_scale*air_density,tail_wind))
	limit = minf(limit,balance_speed(-curvature,(1.0-CREST_LOAD)*GRAVITY,CAR_AERO_LOAD*downforce_scale*air_density,tail_wind))
	return limit

# The speed v in m/s at which need·v² equals grip+aero·(v-tail_wind)²: where a demand that
# grows with the car's speed meets a supply that grows with its speed through the air. INF
# when the supply always keeps up.
static func balance_speed(need: float, grip: float, aero: float, tail_wind: float) -> float:
	var a := need-aero
	if a<=0.000001: return INF
	var b := 2.0*aero*tail_wind
	var c := -(grip+aero*tail_wind*tail_wind)
	return (-b+sqrt(maxf(b*b-4.0*a*c,0.0)))/(2.0*a)

func plan_speeds(grip: float, braking: float) -> void:
	# Target speeds along the racing line. grip and braking are the shares of the car's
	# measured limits a driver uses. Braking shares the tyre with cornering, so it
	# weakens where the line still turns.
	speed_limits = plan_for(line_curvature,line_length,grip,braking)

# Target speeds along any line from its curvature and step lengths.
func plan_for(curvature: PackedFloat32Array, lengths: PackedFloat32Array, grip: float, braking: float) -> PackedFloat32Array:
	var n := curvature.size()
	var plan := PackedFloat32Array()
	plan.resize(n)
	var banked := bank_into.size()==n
	for i in range(n):
		plan[i] = maxf(corner_limit(curvature[i],grip,bank_into[i] if banked else 0.0,dip(i),tail_at(i),top_at(i)),8.0)
	for i in range(n*2-1,-1,-1):
		var j := i%n
		var next := plan[(j+1)%n]
		var next_squared := next*next
		var vertical_curve := dip(j)
		var tail_wind := tail_at(j)
		var cornering := clampf(next_squared*curvature[j]/lateral_limit(next,grip,bank_into[j] if banked else 0.0,vertical_curve,tail_wind),0.0,1.0)
		var air := maxf(next-tail_wind,0.0)
		var decel := braking*brake_keep*(CAR_BRAKING*dip_load(next,vertical_curve)+CAR_BRAKING_AERO*downforce_scale*air_density*air*air)*sqrt(1.0-cornering*cornering)
		# Air drag and an uphill slope help the brakes; a downhill slope works against them.
		decel = maxf(decel+air_drag(next,tail_wind)+climb(j),1.0)
		plan[j] = minf(plan[j],sqrt(next_squared+2.0*decel*lengths[j]))
	return plan

# A speed plan for other limits, leaving the rivals' plan in speed_limits unchanged.
func speed_plan(grip: float, braking: float) -> PackedFloat32Array:
	var kept := speed_limits.duplicate()
	plan_speeds(grip,braking)
	var plan := speed_limits.duplicate()
	speed_limits = kept
	return plan

# Seconds to drive a stretch of the racing line that follows a plan, from a given speed.
func estimate_run(plan: PackedFloat32Array, from_s: float, distance: float, start_speed: float) -> float:
	var n := plan.size()
	var v := start_speed
	var seconds := 0.0
	var i := floori(fposmod(from_s,length_m)/STEP)
	for step in range(ceili(distance/STEP)):
		var j := (i+step)%n
		var drive := drive_accel(v,tail_at(j),j)-climb(j)
		var after := minf(plan[(j+1)%n],sqrt(v*v+2.0*maxf(drive,0.0)*line_length[j]))
		seconds += line_length[j]*2.0/maxf(v+after,0.5)
		v = after
	return seconds

# Stations of the slow corners, in order from the start line: places where the plan has its
# lowest speed within 80 m either way and well below top speed.
func slow_corners(plan: PackedFloat32Array) -> PackedFloat32Array:
	var n := plan.size()
	var found := PackedFloat32Array()
	for k in range(n):
		var i := (k+floori(LINE/STEP))%n
		if plan[i]>top_speed*0.78: continue
		var lowest := true
		for d in range(-40,41):
			var j := posmod(i+d,n)
			if plan[j]<plan[i] or (plan[j]==plan[i] and d<0):
				lowest = false
				break
		if lowest: found.append(LINE+k*STEP)
	return found

func estimate_lap() -> float:
	return estimate_plan(speed_limits,line_length)

# Seconds for one flying lap that follows a speed plan and the car's acceleration.
func estimate_plan(plan: PackedFloat32Array, lengths: PackedFloat32Array) -> float:
	var n := plan.size()
	var v := plan[0]
	var reached := PackedFloat32Array()
	reached.resize(n)
	for lap in range(2):
		for i in range(n):
			var drive := drive_accel(v,tail_at(i),i)-climb(i)
			v = minf(plan[i],sqrt(v*v+2.0*maxf(drive,0.0)*lengths[i]))
			reached[i] = v
	var seconds := 0.0
	for i in range(n):
		seconds += lengths[i]*2.0/(reached[i]+reached[(i+1)%n])
	return seconds

func line_at(s: float) -> float:
	return sample(line,s)

# A value of a per-step array (a line's offsets or a speed plan) at station s, interpolated.
func sample(values: PackedFloat32Array, s: float) -> float:
	var t := fposmod(s,length_m)/STEP
	var i := int(t)%values.size()
	return lerpf(values[i],values[(i+1)%values.size()],t-floorf(t))

func turn_ahead(s: float, distance: float) -> float:
	# Heading change in radians over the next stretch; positive is a right-hander.
	var n := headings.size()-1
	var i := floori(fposmod(s,length_m)/STEP)
	return angle_difference(headings[i%n],headings[(i+roundi(distance/STEP))%n])

static func bend_radius(a: Vector3, b: Vector3, c: Vector3) -> float:
	# Radius in metres of the plan-view circle through three centreline points.
	var ab := Vector2(b.x-a.x,b.z-a.z)
	var ac := Vector2(c.x-a.x,c.z-a.z)
	var bc := Vector2(c.x-b.x,c.z-b.z)
	var twice_area := absf(ab.cross(ac))
	if twice_area<0.000001: return INF
	return ab.length()*bc.length()*ac.length()/(2*twice_area)

func has_curb(station: float) -> bool:
	var s := fposmod(station,length_m)
	return (s>=156 and s<224) or (s>=264 and s<326) or (s>460 and curb_reference[floori(s/STEP)]<20)

# Leave a flat crossing where the pit lane merges through a bend.
func curb_at(station: float, lane := 0.0) -> bool:
	if boundaries!=null:
		if lane==0.0: return boundaries.at(station,-1).kind!=0 or boundaries.at(station,1).kind!=0
		return boundaries.at(station,lane).kind!=0
	var segment := floorf(fposmod(station,length_m)/STEP)*STEP
	if not has_curb(segment): return false
	if lane*pit_side<=0: return true
	var d := pit_progress(segment+STEP*0.5)
	return d>pit_length() or (d>=pit_taper and d<=pit_length()-pit_merge())

func curb_at_contact(point: Vector3, station: float) -> bool:
	var at := progress(point,station)
	return curb_at(at,(point-road(at)).dot(across(at)))

func target_speed(s: float) -> float:
	return sample(speed_limits,s)

func road(s: float, lane := 0.0) -> Vector3:
	var t := fposmod(s,length_m)/STEP
	var i := int(t)
	var point := centres[i].lerp(centres[i+1],t-i)
	if lane!=0.0:
		var h := lerp_angle(headings[i],headings[i+1],t-i)
		point += Vector3(cos(h),0,sin(h))*lane
	return _road_height(point,lane,t,i)

# The timing and lane checks need the centre and cross-track axis at the same station.
func driving_frame(s: float) -> Transform3D:
	var t := fposmod(s,length_m)/STEP
	var i := int(t)
	var h := lerp_angle(headings[i],headings[i+1],t-i)
	var origin := centres[i].lerp(centres[i+1],t-i)
	var right := (origin+Vector3(cos(h),0,sin(h))-origin).normalized()
	return Transform3D(Basis(right,Vector3.UP,Vector3(-right.z,0.0,right.x)),_road_height(origin,0.0,t,i))

func _road_height(point: Vector3, lane: float, t: float, i: int) -> Vector3:
	if profile_edges!=null:
		# Blend the two cross-section heights, including their centre lift.
		# Taking the absolute value after interpolation cuts a dip at a bank reversal.
		if pavement_profile!=null: point.y += lerpf(pavement_profile.lift[i],pavement_profile.lift[i+1],t-i)
		var slopes := profile_edges.slopes
		var crown := profile_edges.crown
		var slope := lerpf(slopes[i],slopes[i+1],t-i)
		var rise := lerpf(absf(slopes[i]),absf(slopes[i+1]),t-i)
		point.y += slope*clampf(lane,-bank_reach,bank_reach)+rise*bank_reach
		point.y += lerpf(crown[i],crown[i+1],t-i)*maxf(bank_reach-absf(lane),0.0)
		if lane!=0.0 and not profile_edges.folds.is_empty():
			var fold := profile_edges.folds[i].lerp(profile_edges.folds[i+1],t-i)
			point.y += (fold.x if lane<0.0 else fold.y)*maxf(0.0,1.0-absf(absf(lane)/(bank_reach*0.5)-1.0))
	elif not banks.is_empty():
		var slope := tan(lerpf(banks[i%banks.size()],banks[(i+1)%banks.size()],t-i))
		point.y += slope*clampf(lane,-bank_reach,bank_reach)+absf(slope)*bank_reach
	return point

# Level unit direction to the driver's right at a station; lanes are measured along it.
func across(s: float) -> Vector3:
	# Preserve the rounding of the two world positions. Banking,
	# crown and tunnel depth affect only the discarded vertical axis.
	var t := fposmod(s,length_m)/STEP
	var i := int(t)
	var h := lerp_angle(headings[i],headings[i+1],t-i)
	var origin := centres[i].lerp(centres[i+1],t-i)
	return (origin+Vector3(cos(h),0,sin(h))-origin).normalized()

# Road slope across the car's path at a station, in radians, positive where the right is higher.
func bank_at(s: float) -> float:
	return 0.0 if banks.is_empty() else sample(banks,s)

# The road surface's upward direction at a station.
func surface_up(s: float) -> Vector3:
	# A right side higher tilts the surface's upward direction toward the left.
	return Vector3.UP.rotated(direction(s),-bank_at(s))

func build_bank_into() -> void:
	bank_into.clear()
	if banks.is_empty(): return
	var n := centres.size()-1
	bank_into.resize(n)
	for i in range(n):
		# A positive heading change is a right-hander, which a higher left side helps.
		var turn := angle_difference(headings[posmod(i-2,n)],headings[(i+2)%n])
		bank_into[i] = -banks[i]*signf(turn) if absf(turn)>0.002 else 0.0

func direction(s: float) -> Vector3:
	return (road(s + 0.5) - road(s - 0.5)).normalized()

func progress(position_3d: Vector3, previous: float) -> float:
	var p := Vector2(position_3d.x, position_3d.z)
	var centre_index := floori(previous / STEP)
	var count := centres.size()-1
	var result := previous
	var cached := _plan_points.size()==centres.size()
	# A car near the centreline moves less than one step in a tick, so two steps each way find it.
	# The wider search is for one farther out, where two parts of a tight bend can be as near.
	for reach in range(2,7,4):
		var best := INF
		var nearest := centre_index
		for raw in range(centre_index-reach,centre_index+reach+1):
			var i := posmod(raw,count)
			var a := _plan_points[i] if cached else Vector2(centres[i].x,centres[i].z)
			var delta := _plan_deltas[i] if cached else Vector2(centres[i+1].x,centres[i+1].z)-a
			var length_sq := _plan_lengths_sq[i] if cached else delta.length_squared()
			var f := clampf((p-a).dot(delta)/length_sq,0,1)
			var d := p.distance_squared_to(a + delta*f)
			if d < best:
				best = d
				nearest = raw
				result = (raw+f)*STEP
		if best<64.0 and absi(nearest-centre_index)<reach: break
	return result

# The station nearest a point, within 160 m of the last one along the road, for a car whose
# distance was measured another way.
func nearest_station(position_3d: Vector3, previous: float) -> float:
	var middle := floori(previous/STEP)
	var best := INF
	var nearest := middle
	for raw in range(middle-80,middle+81):
		var c := centres[posmod(raw,centres.size()-1)]
		var gap := Vector2(c.x-position_3d.x,c.z-position_3d.z).length_squared()
		if gap<best:
			best = gap
			nearest = raw
	return progress(position_3d,nearest*STEP)

var wet := false
# Water on the road, 0 dry to 1 standing water, away from the rubbered line and on it; the
# road shader blends between them across the line.
var wetness := 0.0
var line_wetness := 0.0

var _plain_material_colors := {}
var _metal_material_info := {}
var _shared_metal_materials := {}

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		# Scenery boxes shade their foot in vertex colours and may be tinted by their instance;
		# other meshes have neither and stay white.
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		materials[color] = m
		if color!=Color("#f2f0d8"): _plain_material_colors[m] = color
		paint(m,color)
	return materials[color]

func box_material(color: Color) -> StandardMaterial3D:
	if not box_materials.has(color):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		box_materials[color] = m
		box_material_colors[m] = color
		paint(m,color)
	return box_materials[color]

func _shared_box_material(gloss: bool) -> StandardMaterial3D:
	if gloss:
		if _shared_box_gloss==null:
			_shared_box_gloss = StandardMaterial3D.new()
			_shared_box_gloss.cull_mode = BaseMaterial3D.CULL_BACK
			_shared_box_gloss.vertex_color_use_as_albedo = true
			_shared_box_gloss.vertex_color_is_srgb = true
			_update_shared_box_materials()
		return _shared_box_gloss
	if _shared_box_matte==null:
		_shared_box_matte = StandardMaterial3D.new()
		_shared_box_matte.cull_mode = BaseMaterial3D.CULL_BACK
		_shared_box_matte.vertex_color_use_as_albedo = true
		_shared_box_matte.vertex_color_is_srgb = true
		_update_shared_box_materials()
	return _shared_box_matte

func _shared_metal_material(metallic: float, roughness: float) -> StandardMaterial3D:
	var key := [metallic,roughness]
	if not _shared_metal_materials.has(key):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = metallic
		m.albedo_color = Color.WHITE.darkened(0.22) if wet else Color.WHITE
		m.roughness = minf(roughness,0.28) if wet else roughness
		_shared_metal_materials[key] = m
	return _shared_metal_materials[key]

func canonicalize_box_material(mat: Material) -> Array:
	if box_material_colors.has(mat):
		var color: Color = box_material_colors[mat]
		if color!=Color("#f2f0d8"):
			return [_shared_box_material(color.get_luminance()<0.32),color]
	if _plain_material_colors.has(mat):
		var color: Color = _plain_material_colors[mat]
		return [_shared_box_material(color.get_luminance()<0.32),color]
	if _metal_material_info.has(mat):
		var info: Array = _metal_material_info[mat]
		return [_shared_metal_material(info[1],info[2]),info[0]]
	return []

func _update_shared_box_materials() -> void:
	var tint := Color.WHITE.darkened(0.22) if wet else Color.WHITE
	if _shared_box_matte!=null:
		_shared_box_matte.albedo_color = tint
		_shared_box_matte.roughness = 0.6 if wet else 0.87
	if _shared_box_gloss!=null:
		_shared_box_gloss.albedo_color = tint
		_shared_box_gloss.roughness = 0.28 if wet else 0.87
	for key: Array in _shared_metal_materials:
		var m: StandardMaterial3D = _shared_metal_materials[key]
		m.albedo_color = tint
		m.roughness = minf(float(key[1]),0.28) if wet else float(key[1])

# Water darkens every surface; the road and its paint also turn glossy.
func paint(m: StandardMaterial3D, color: Color) -> void:
	m.albedo_color = color.darkened(0.22) if wet else color
	# White lines barely darken in the rain, so the track edge stays readable.
	if wet and color==Color("#f2f0d8"): m.albedo_color = color.darkened(0.05)
	m.roughness = 0.87
	if wet:
		m.roughness = 0.28 if color.get_luminance()<0.32 or color==Color("#f2f0d8") else 0.6

func ground_material(color: Color, mown := false) -> ShaderMaterial:
	var key := [color,mown]
	if not ground_materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = GROUND_SHADER
		m.set_shader_parameter("ground_color",color)
		m.set_shader_parameter("wet",wet)
		m.set_shader_parameter("mown",mown)
		m.set_shader_parameter("cloud_shadow",cloud_shadow)
		m.set_shader_parameter("cloud_drift",cloud_drift)
		m.set_shader_parameter("noise_lut",Woodland.noise_lut_texture())
		if ground_cover!=null: ground_cover.paint(m)
		ground_materials[key] = m
	return ground_materials[key]

# Gravel traps: the ground shader's fine, strong grain in the gravel's colour.
const GRAVEL := Color("#c5ac85")
func gravel_material() -> ShaderMaterial:
	if not ground_materials.has("gravel"):
		var m := ground_material(GRAVEL).duplicate()
		m.set_shader_parameter("gravel",true)
		ground_materials["gravel"] = m
	return ground_materials["gravel"]

# A plain material that glows in glow's colour at night, such as lit windows or a tent's canvas.
func night_material(color: Color, glow: Color) -> StandardMaterial3D:
	var key := [color,glow]
	if not night_materials.has(key):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		paint(m,color)
		m.emission = glow
		m.emission_energy_multiplier = 0.9
		m.emission_enabled = night
		night_materials[key] = m
	return night_materials[key]

# Water that moves in small flat-faced waves.
func water_material(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WATER_SHADER
	m.set_shader_parameter("water_color",color)
	m.set_shader_parameter("night",night)
	water_materials.append(m)
	return m

func metal_material(color: Color, metallic := 0.55, roughness := 0.46) -> StandardMaterial3D:
	var key := ["metal",color,metallic,roughness]
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = metallic
		m.roughness = roughness
		m.albedo_color = color.darkened(0.22) if wet else color
		_metal_material_info[m] = [color,metallic,roughness]
		materials[key] = m
	return materials[key]

func glass_material(color: Color) -> StandardMaterial3D:
	var key := ["glass",color]
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = 0.25
		m.roughness = 0.16
		m.albedo_color = color
		materials[key] = m
	return materials[key]

func barrier_finish(colour: Color, steel := false) -> ShaderMaterial:
	var key := [colour,steel]
	if not barrier_materials.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://src/tracks/barrier.gdshader")
		finish.set_shader_parameter("paint",colour)
		finish.set_shader_parameter("steel",steel)
		finish.set_shader_parameter("wet",wet)
		barrier_materials[key] = finish
	return barrier_materials[key]

func set_wet(value: bool) -> void:
	wet = value
	tree_material.set_shader_parameter("wet",wet)
	board_material.set_shader_parameter("wet",wet)
	for finish: ShaderMaterial in barrier_materials.values():
		finish.set_shader_parameter("wet",wet)
	for key in materials:
		if key is Color: paint(materials[key],key)
		elif key is Array and key[0]=="metal":
			var m: StandardMaterial3D = materials[key]
			var c: Color = key[1]
			m.albedo_color = c.darkened(0.22) if wet else c
			m.roughness = minf(float(key[3]),0.28) if wet else float(key[3])
	for color: Color in box_materials:
		paint(box_materials[color],color)
	_update_shared_box_materials()
	for key: Array in night_materials:
		paint(night_materials[key],key[0])
	for ground: ShaderMaterial in ground_materials.values():
		ground.set_shader_parameter("wet",wet)
	if not wet: hide_wet_lights()

# Water on the road: the road and curbs show it, and the rest of the scenery looks wet while
# there is a good share of it.
func set_wetness(off_line: float, on_line: float) -> void:
	if absf(off_line-wetness)<0.005 and absf(on_line-line_wetness)<0.005 and (off_line>0.3)==wet: return
	wetness = off_line
	line_wetness = on_line
	for m: ShaderMaterial in pavement_materials.values():
		m.set_shader_parameter("wetness",wetness)
		m.set_shader_parameter("line_wetness",line_wetness)
	if (wetness>0.3)!=wet: set_wet(wetness>0.3)

# Keep edge markings and kerbs at their authored distance from the white line.
func paint_lane(s: float, lane: float) -> float:
	if absf(lane)>half_width+CarModel.CURB_WIDTH+0.5: return lane
	var shift := edge_at(s,lane)-half_width
	# A much narrower road needs a longer blend, or lanes near its edge would cross over.
	var blend := 1.6+maxf(0.0,-shift-1.0)*2.5
	return lane+signf(lane)*shift*smoothstep(half_width-0.4-blend,half_width-0.4,absf(lane))

func ribbon(s: float, end: float, left: float, right: float, height: float, color: Color, pavement := Pavement.NONE) -> void:
	if profile_edges!=null and (pavement!=Pavement.NONE or absf(absf(left)-half_width)<=1.4 or absf(absf(right)-half_width)<=1.4):
		var start_pair := Vector2(paint_lane(s,left),paint_lane(s,right))
		var end_pair := Vector2(paint_lane(end,left),paint_lane(end,right))
		_draw_strip(s,end,start_pair,end_pair,height,color,pavement)
		return
	# On a banked road, wide strips are drawn in pieces that match the collision strips,
	# only where this segment actually tilts.
	if not banks.is_empty() and right-left>bank_reach*0.5+0.01 and (absf(bank_at(s))>0.0005 or absf(bank_at(end))>0.0005):
		var pieces := ceili((right-left)/(bank_reach*0.5))
		for k in range(pieces):
			ribbon(s,end,lerpf(left,right,float(k)/pieces),lerpf(left,right,float(k+1)/pieces),height,color,pavement)
		return
	_draw_strip(s,end,Vector2(left,right),Vector2(left,right),height,color,pavement)

# Long, thin strips can share a draw without changing the collision mesh or detail.
const ROAD_BATCH_METRES := 440.0
var static_cell_size := 0.0

# A winding course can group adjacent stretches by position instead of
# lap distance. Keep a smaller cell for walls drawn in shadow cascades.
func surface_sector(s: float, metres: float, shadows := false) -> Variant:
	if static_cell_size<=0.0: return floori(s/metres)
	var centre := centres[clampi(floori(s/STEP),0,centres.size()-1)]
	var cell := static_cell_size*0.5 if shadows else static_cell_size
	return Vector2i(floori(centre.x/cell),floori(centre.z/cell))

func _draw_strip(s: float, end: float, start_pair: Vector2, end_pair: Vector2, height: float, color: Color, pavement: int, heights := Vector4.ZERO, kerb_mesh := false, apron := false, strip_coord := Vector2.ZERO) -> void:
	var left := start_pair.x
	var right := start_pair.y
	var sector: Variant = surface_sector(fposmod(s,maxf(length_m,1.0)),ROAD_BATCH_METRES)
	var base_key: Variant = color if pavement==Pavement.NONE else pavement
	var key := [base_key,sector]
	if not batches.has(key):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if pavement==Pavement.NONE:
			surface.set_material(gravel_material() if color==GRAVEL else material(color))
		else:
			if not pavement_materials.has(pavement):
				var m := ShaderMaterial.new()
				m.shader = ROAD_SHADER
				if pavement_profile!=null:
					m.set_shader_parameter("paving",pavement_profile.texture)
					m.set_shader_parameter("road_length",length_m)
					m.set_shader_parameter("venue_seed",pavement_profile.seed_offset)
				m.set_shader_parameter("wetness",wetness)
				m.set_shader_parameter("line_wetness",line_wetness)
				m.set_shader_parameter("cloud_shadow",cloud_shadow)
				m.set_shader_parameter("cloud_drift",cloud_drift)
				m.set_shader_parameter("noise_lut",Woodland.noise_lut_texture())
				m.set_shader_parameter("kerb",pavement==Pavement.KERB)
				m.set_shader_parameter("apron",pavement==Pavement.APRON)
				m.set_shader_parameter("marking",pavement==Pavement.MARKING)
				m.set_shader_parameter("night",night)
				pavement_materials[pavement] = m
			surface.set_material(pavement_materials[pavement])
		batches[key] = surface
	var st: SurfaceTool = batches[key]
	var lift := Vector3.UP * height
	var a := road(s,left) + lift
	var b := road(s,right) + lift
	var c := road(end,end_pair.x) + lift
	var d := road(end,end_pair.y) + lift
	if apron:
		a = verge_floor(s,left)+lift
		b = verge_floor(s,right)+lift
		c = verge_floor(end,end_pair.x)+lift
		d = verge_floor(end,end_pair.y)+lift
	if kerb_mesh:
		a.y += heights.x
		b.y += heights.y
		c.y += heights.z
		d.y += heights.w
		kerb_faces.append_array(PackedVector3Array([a-lift,c-lift,b-lift,b-lift,c-lift,d-lift]))
	# Banked road faces tilt; a flat one keeps a straight-up normal.
	var normal := Vector3.UP
	var reverse_faces := false
	if pavement!=Pavement.NONE or not banks.is_empty():
		normal = (c-a).cross(b-a).normalized()
		if normal.y<0:
			reverse_faces = true
			normal = -normal
		if not normal.is_finite(): normal = Vector3.UP
	var vertices := [a,b,c,b,d,c]
	if pavement!=Pavement.NONE:
		var entry := Vector2(line_at(s),0) if pavement==Pavement.APRON else wear_at(s)
		var exit := Vector2(line_at(end),0) if pavement==Pavement.APRON else wear_at(end)
		var lanes := [left,right,end_pair.x,right,end_pair.y,end_pair.x]
		var order := [0,2,1,3,5,4] if reverse_faces else [0,1,2,3,4,5]
		for j: int in order:
			var at_end := j==2 or j>=4
			st.set_color(color)
			st.set_uv(Vector2(lanes[j],end if at_end else s))
			var wear := exit if at_end else entry
			if kerb_mesh or pavement==Pavement.APRON:
				wear.y = strip_coord.y if j==1 or j==3 or j==4 else strip_coord.x
			st.set_uv2(wear)
			st.set_normal(normal)
			st.add_vertex(vertices[j])
	elif color==GRAVEL:
		# Keep rake lines aligned with the actual trap, including tapered sections.
		var offsets := [left,right,end_pair.x,right,end_pair.y,end_pair.x]
		for j in 6:
			st.set_uv(Vector2(end if j==2 or j>=4 else s,offsets[j]))
			st.set_normal(normal)
			st.add_vertex(vertices[j])
	else:
		for v: Vector3 in vertices:
			st.set_normal(normal)
			st.add_vertex(v)

# UV2 carries the racing line offset and braking intensity at each end of a road segment.
func wear_at(s: float) -> Vector2:
	var before := target_speed(s-8.0)
	var after := target_speed(s+8.0)
	var deceleration := (before*before-after*after)/32.0
	return Vector2(line_at(s),smoothstep(1.2,8.0,deceleration))

# Static scenery drawn in few draw calls (scenery_batch.gd). Boxes built with block() join it
# once the circuit is built.
const SceneryBatch := preload("res://src/tracks/scenery_batch.gd")
var scenery: SceneryBatch
var ground_meshes: Node3D
var road_meshes: Node3D
var walls_root: Node3D
var surface_roots: Array[Node] = []
var _pending_blocks := false

func is_surface_mesh(node: Node) -> bool:
	if node==scenery or scenery.is_ancestor_of(node): return true
	if ground_meshes!=null and (node==ground_meshes or ground_meshes.is_ancestor_of(node)): return true
	if road_meshes!=null and (node==road_meshes or road_meshes.is_ancestor_of(node)): return true
	if walls_root!=null and (node==walls_root or walls_root.is_ancestor_of(node)): return true
	if floodlights!=null and (node==floodlights or floodlights.is_ancestor_of(node)): return true
	for root in surface_roots:
		if is_instance_valid(root) and (node==root or root.is_ancestor_of(node)): return true
	return false

func batch_scenery() -> void:
	if _pending_blocks:
		gather_boxes(self)
		_pending_blocks = false
	if trackside_furniture or venue!=null:
		Trackside.new(self).build()
		if _pending_blocks:
			gather_boxes(self)
			_pending_blocks = false
	if forest_count>0:
		Woodland.new(self,forest_rng,tree_material).plant(forest_count,tree_mix)
	plant_ground_cover()
	if illumination!=null: illumination.bake(self)
	scenery.finish()
	if pavement_profile!=null and boundaries!=null: acoustics = AcousticMap.new(self)

# A circuit's own low planting, added once everything else stands, so it grows only on free ground.
func plant_ground_cover() -> void:
	pass

# Marshal posts, boards, fences, spectators, the paddock and footbridges (trackside.gd); a
# street circuit lined by its own town leaves them out.
const Trackside := preload("res://src/tracks/trackside.gd")
const Town := preload("res://src/tracks/town.gd")
var camera_towers := {}
var brake_references: Array[float] = []
var trackside_furniture := true
# Whether trackside.gd adds its own footbridges; a circuit that maps its real ones turns this off.
var shared_footbridges := true

# Whether trackside.gd may put spectators beside a bend (entry and exit stations) on a side
# (-1 left, 1 right).
func spectators_allowed(_bend: Vector2, _side: float) -> bool:
	return true
# Extra metres between the garages and the paddock's trucks (trackside.gd), for a circuit whose
# pit building runs deeper than its garages.
var paddock_offset := 0.0
var service_vehicles := false
# Ground under a circuit's own large buildings, as bounding boxes on the plan: trackside pieces
# and town blocks keep off it. The buildings' meshes are too large for them to find it there.
var taken_ground: Array[Rect2] = []
# Wide run-off areas measured from aerial pictures, which replace the standard apron between the
# road and the wall. Each is [from, to (metres past the line), side (-1 left, 1 right), the wall's
# lane at its deepest, the ground next to the kerb, the ground beyond it (Boundary.Ground), the
# width of the first, metres over which the wall opens, metres over which it closes, and optionally
# the width of a painted band at the kerb]. In place of one lane, the wall may be a list of
# Vector2(metres past the line, lane) that it follows point by point.
var runoff_zones: Array[Array] = []
# The ground those areas cover, in cells of RUNOFF_CELL metres, where nothing may stand.
const RUNOFF_CELL := 6.0
var runoff_ground := {}

func survey_runoff_ground() -> void:
	runoff_ground.clear()
	for zone: Array in runoff_zones:
		var side: float = zone[2]
		var s: float = LINE+zone[0]
		while s<=LINE+zone[1]:
			var lane := BARRIER
			var wall := boundaries.wall_at(s,side)
			while lane<=wall+3.0:
				var at := road(s,side*lane)
				runoff_ground[Vector2i(floori(at.x/RUNOFF_CELL),floori(at.z/RUNOFF_CELL))] = true
				lane += RUNOFF_CELL*0.5
			# Outside a tight bend the far edge of deep run-off covers more ground than the road.
			var along := road(s,side*wall).distance_to(road(s+3.0,side*wall))
			s += 3.0*minf(1.0,RUNOFF_CELL*0.5/maxf(along,0.5))
	for cell: Vector2i in runoff_ground: taken_ground.append(Rect2(Vector2(cell)*RUNOFF_CELL,Vector2.ONE*RUNOFF_CELL))

func on_runoff(location: Vector3) -> bool:
	return runoff_ground.has(Vector2i(floori(location.x/RUNOFF_CELL),floori(location.z/RUNOFF_CELL)))

# The surveyed ground round the circuit (ground_cover.gd), on circuits that have a *_ground.gd
# script: hill_track.gd makes it from surveyed_cover(), with the circuit's own colours by kind in
# cover_tints.
const GroundCover := preload("res://src/tracks/ground_cover.gd")
var ground_cover: GroundCover
var cover_tints := {}
func surveyed_cover() -> Array:
	return []

# Whether run-off, paving, a pitch or water covers this point, where nothing grows.
func bare_ground(location: Vector3) -> bool:
	return on_runoff(location) or ground_cover!=null and not ground_cover.is_open(Vector2(location.x,location.z))

func on_water(location: Vector3) -> bool:
	return ground_cover!=null and ground_cover.kind_at(Vector2(location.x,location.z))==GroundCover.WATER
# Ultra graphics draws the woodland's faceted trees out to FAR_TREES metres, and their few-sided
# stand-ins only beyond.
const FAR_TREES := 315.0
func set_far_trees(far: bool) -> void:
	var reach := FAR_TREES if far else Woodland.NEAR_REACH
	for item in scenery.drawn:
		if item.material_override!=tree_material: continue
		if Woodland.spruce!=null:
			if far and item.multimesh.mesh==Woodland.crowns.conifer:
				item.multimesh.mesh = Woodland.spruce
			elif not far and item.multimesh.mesh==Woodland.spruce:
				item.multimesh.mesh = Woodland.crowns.conifer
		if item.visibility_range_begin in [Woodland.NEAR_REACH,FAR_TREES]: item.visibility_range_begin = reach
		elif item.visibility_range_end in [Woodland.NEAR_REACH,FAR_TREES]: item.visibility_range_end = reach

# Woodland (woodland.gd): the circuit's old tree count sets how much ground is wooded, and the
# species mix by weight.
const Woodland := preload("res://src/tracks/woodland.gd")
var forest_count := 0
var forest_rng: RandomNumberGenerator
var tree_mix := {"conifer":0.45,"broadleaf":0.45,"poplar":0.1}
# Planted rows [species, start station, lateral offset, count, spacing, height].
var planted_rows := []

# A box whose foot is less than this many metres above the ground stands on it.
const FOOTING := 0.5

# Moves every static box under parent into the scenery batch. A box's collision, labels and
# child pieces stay where they were, on a plain node in its place that also keeps a named box's
# name. The start lights change colour, so they stay as they are.
func gather_boxes(parent: Node) -> void:
	for child in parent.get_children():
		if child==scenery or child==ground_meshes or child==road_meshes or child==walls_root or child==floodlights or surface_roots.has(child): continue
		gather_boxes(child)
		if not (child is MeshInstance3D and child.mesh is BoxMesh) or start_lamps.has(child): continue
		var item: MeshInstance3D = child
		var box: BoxMesh = item.mesh
		var look: Material = item.material_override
		if look==null: look = item.get_surface_override_material(0)
		var tint := Color.WHITE
		if look==null:
			look = box.material
			if box_material_colors.has(look):
				var color: Color = box_material_colors[look]
				look = _shared_box_material(color.get_luminance()<0.32 or color==Color("#f2f0d8"))
				tint = color
		if look==null or not item.is_visible_in_tree() or box.size[box.size.max_axis_index()]>200.0: continue
		var pose := global_transform.affine_inverse()*item.global_transform
		var foot := pose*(Vector3.DOWN*box.size.y*0.5)
		var grounded := foot.y-forest_floor(Vector3(foot.x,0.0,foot.z)).y<FOOTING
		scenery.add_box(box.size,pose,look,item.cast_shadow,grounded,tint)
		if item.get_child_count()>0 or not str(item.name).begins_with("@"):
			var stand_in := Node3D.new()
			stand_in.transform = item.transform
			var kept_name := item.name
			item.replace_by(stand_in,true)
			stand_in.name = kept_name
		else:
			parent.remove_child(item)
		item.free()

func block(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = box_material(color)
	item.mesh = mesh
	item.position = pos
	add_child(item)
	_pending_blocks = true
	return item

# Distant scenery, drawn in the sky beyond the far edge of the ground. north is true north on the
# game plane (x, z), found by fitting the circuit's map to its surveyed route. Each backdrop item is
# [from bearing, to bearing, kind, peak, nearness]: bearings in degrees clockwise from north, kind
# one of "hills", "mountains", "snow" (snow-capped mountains), "city" or "sea", peak the highest
# point in degrees above the horizon, nearness from 0 (lost in the haze) to 1 (close).
var north := Vector2(0,-1)
var land_tint := Color("#5d6b4f")
var city_tint := Color("#808895")
var sea_tint := Color("#3f6f86")
var backdrop_map: ImageTexture
const BACKDROP_SIZE := 1024
const BACKDROP_PEAK_DEGREES := 14.3239

func backdrop() -> Array:
	return []

# The backdrop as the sky shader reads it, built once.
func backdrop_texture() -> ImageTexture:
	if backdrop_map!=null: return backdrop_map
	var items := backdrop()
	if items.is_empty():
		var empty_img := Image.create(1,1,false,Image.FORMAT_RGBA8)
		empty_img.set_pixel(0,0,Color(0,0,0,0))
		backdrop_map = ImageTexture.create_from_image(empty_img)
		return backdrop_map
	var image := Image.create(BACKDROP_SIZE,1,false,Image.FORMAT_RGBA8)
	var smooth := FastNoiseLite.new()
	smooth.seed = 7 if venue==null else venue.seed_value%65536
	smooth.frequency = 0.035
	smooth.fractal_octaves = 3
	var ridges := FastNoiseLite.new()
	ridges.seed = 11 if venue==null else venue.seed_value%32767
	ridges.frequency = 0.05
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 4
	var codes := {"hills":0.0,"mountains":0.4,"snow":0.6,"city":1.0}
	var east := Vector2(-north.y,north.x)
	for column in range(BACKDROP_SIZE):
		var angle := (column+0.5)/BACKDROP_SIZE*TAU-PI
		var toward := Vector2(sin(angle),-cos(angle))
		var bearing := fposmod(rad_to_deg(atan2(toward.dot(east),toward.dot(north))),360.0)
		var top := 0.0
		var kind := 0.0
		var nearness := 0.0
		var sea := 0.0
		for item: Array in items:
			var span := fposmod(float(item[1])-float(item[0]),360.0)
			if span==0.0: span = 360.0
			var into := fposmod(bearing-float(item[0]),360.0)
			if into>span: continue
			if item[2]=="sea":
				sea = 1.0
				continue
			var edge := minf(10.0,span*0.3)
			var taper := 1.0 if span>=360.0 else smoothstep(0.0,edge,into)*smoothstep(0.0,edge,span-into)
			var peak: float = item[3]
			var height := 0.0
			match item[2]:
				"hills": height = peak*(0.62+0.38*smooth.get_noise_1d(bearing*3.0+float(item[0])))
				"mountains","snow":
					# Broad massifs about 20 degrees across, with sharper crests on top of them.
					var massif := 0.5+0.5*smooth.get_noise_1d(bearing*1.4+float(item[0])*5.0)
					var crest := 0.5+0.5*ridges.get_noise_1d(bearing*2.0+float(item[0]))
					height = peak*clampf(0.15+0.6*massif+0.3*crest,0.15,1.0)
				"city":
					# Blocks about 0.7 degrees wide, a few of them towers.
					var block_index := floori(bearing/0.7)
					var hash_value := fposmod(sin(block_index*12.9898+float(item[0]))*43758.5453,1.0)
					height = peak*(0.25+0.75*hash_value*hash_value)
			height *= taper
			if height>top:
				top = height
				kind = codes[item[2]]
				nearness = item[4]
		image.set_pixel(column,0,Color(clampf(top/BACKDROP_PEAK_DEGREES,0.0,1.0),kind,sea,nearness))
	backdrop_map = ImageTexture.create_from_image(image)
	return backdrop_map

# A large video screen on two legs, facing drivers on the approach to station s, as a braking
# reference. Nothing is built where it would stand near the road.
func build_big_screen(s: float, lane: float) -> void:
	var frame := landmark_block(Vector3(14,8.4,0.8),s,lane,6.0,Color("#2b3036"),30.0)
	if frame==null: return
	var screen := block(Vector3(12.6,7.0,0.2),frame.to_global(Vector3(0,0,0.45)),Color("#1d3550"))
	screen.basis = frame.basis
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#2f5d8a")
	glow.emission_enabled = true
	glow.emission = Color("#3d79b0")
	glow.emission_energy_multiplier = 0.6
	screen.material_override = glow
	if illumination!=null: illumination.signs.append(Vector3(s,lane,glow.emission.h))
	for x: float in [-4.5,4.5]:
		var leg := block(Vector3(0.6,6.0,0.6),frame.to_global(Vector3(x,-7.2,0)),Color("#4b5259"))
		leg.basis = frame.basis
		make_barrier(leg)
	landmark_zones.append(Vector3(s-40.0,s+40.0,signf(lane)))

# A big screen on two legs for the spectators, drawn with the batched scenery, facing the road and
# partly the cars coming up to station s. The caller finds a clear place for it.
func add_screen(s: float, lane: float, wide := 13.0) -> void:
	var foot := road(s,lane)
	foot.y = forest_floor(foot).y
	var facing := (-across(s)*signf(lane)*0.8-direction(s)*0.6).slide(Vector3.UP).normalized()
	var frame := Basis(Vector3.UP.cross(facing),Vector3.UP,facing)
	var plain := material(Color.WHITE)
	var unshaded := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var high := wide*0.56
	var middle := foot+Vector3.UP*(4.5+high*0.5)
	scenery.add_box(Vector3(wide,high,0.7),Transform3D(frame,middle),plain,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,false,Color("#2b3036"))
	scenery.add_box(Vector3(wide-0.8,high-0.8,0.1),Transform3D(frame,middle+facing*0.38),night_material(Color("#3f78ab"),Color("#3d79b0")),unshaded,false,Color.WHITE)
	for x: float in [-0.32,0.32]:
		scenery.add_box(Vector3(0.6,6.5,0.6),Transform3D(frame,foot+frame.x*wide*x+Vector3.UP*2.0),plain,unshaded,false,Color("#4b5259"))
	taken_ground.append(Rect2(foot.x-wide*0.5,foot.z-wide*0.5,wide,wide))

# Landmarks: large objects beside a braking approach that a driver can recognise lap after
# lap. Trees are kept out of each (from station, to station, side) zone around them.
var landmark_zones: Array[Vector3] = []
var landmark_count := 0
# Where each landmark standing beside the road was built, merged into the scenery or not;
# bridges over the road are left out.
var landmark_spots: Array[Vector3] = []

# 1 when the outside of a bend is to the driver's right, -1 when it is to the left.
func outside_of(bend: Vector2) -> float:
	var a := direction(bend.x)
	var b := direction(bend.y)
	return 1.0 if Vector2(a.x,a.z).cross(Vector2(b.x,b.z))<0 else -1.0

func in_landmark_zone(s: float, side: float) -> bool:
	for zone in landmark_zones:
		if signf(side)==zone.z and fposmod(s-zone.x,length_m)<=zone.y-zone.x: return true
	return false

# True when a point is at least margin metres from every part of the road: from every third
# centreline point. Once the layout is built, those points are kept in ROAD_BUCKET-metre squares
# so that only the squares within margin are searched.
const ROAD_BUCKET := 64.0
var road_buckets := {}
func clear_of_road(location: Vector3, margin: float) -> bool:
	if road_buckets.is_empty():
		for j in range(0,centres.size(),3):
			if Vector2(centres[j].x-location.x,centres[j].z-location.z).length_squared()<margin*margin: return false
		return true
	for z in range(floori((location.z-margin)/ROAD_BUCKET),floori((location.z+margin)/ROAD_BUCKET)+1):
		for x in range(floori((location.x-margin)/ROAD_BUCKET),floori((location.x+margin)/ROAD_BUCKET)+1):
			for point: Vector2 in road_buckets.get(Vector2i(x,z),[]):
				if Vector2(point.x-location.x,point.y-location.z).length_squared()<margin*margin: return false
	return true

func bucket_road() -> void:
	road_buckets = {}
	_plan_points.resize(centres.size())
	_plan_deltas.resize(centres.size()-1)
	_plan_lengths_sq.resize(centres.size()-1)
	for i in centres.size():
		_plan_points[i] = Vector2(centres[i].x,centres[i].z)
		if i>0:
			var delta := _plan_points[i]-_plan_points[i-1]
			_plan_deltas[i-1] = delta
			_plan_lengths_sq[i-1] = delta.length_squared()
	# One read-only, contiguous X/Z line for the native grid projection.
	plan_coordinates = _plan_points.to_byte_array().to_float32_array()
	for j in range(0,centres.size(),3):
		var key := Vector2i(floori(centres[j].x/ROAD_BUCKET),floori(centres[j].z/ROAD_BUCKET))
		if not road_buckets.has(key): road_buckets[key] = []
		road_buckets[key].append(Vector2(centres[j].x,centres[j].z))

# A box standing on the ground beside station s, turned to the road; null where it would
# reach within reach metres of any part of the road.
func landmark_block(size: Vector3, s: float, lane: float, lift: float, color: Color, reach := 0.0) -> MeshInstance3D:
	var base := forest_floor(road(s,lane))
	if not clear_of_road(base,maxf(reach,size.x*0.5+half_width+4.0)): return null
	var item := block(size,base+Vector3.UP*(size.y*0.5+lift),color)
	item.rotation.y = atan2(-direction(s).x,-direction(s).z)
	landmark_count += 1
	item.name = "Landmark%d" % landmark_count
	landmark_spots.append(base)
	return item

func has_outside_runoff(_s: float) -> bool:
	return false

func build_ground() -> void:
	var grass_mat := ground_material(Color("#939b66"))
	var top_y := (ground_centre.y-0.535)+ground_size.y*0.5
	var min_x := ground_centre.x-ground_size.x*0.5
	var min_z := ground_centre.z-ground_size.z*0.5
	var max_x := ground_centre.x+ground_size.x*0.5
	var max_z := ground_centre.z+ground_size.z*0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(grass_mat)
	var a := Vector3(min_x,top_y,min_z)
	var b := Vector3(max_x,top_y,min_z)
	var c := Vector3(min_x,top_y,max_z)
	var d := Vector3(max_x,top_y,max_z)
	for v: Vector3 in [a,b,c,b,d,c]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	st.index()
	var tile := MeshInstance3D.new()
	tile.mesh = st.commit()
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_meshes.add_child(tile)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ground_size
	shape.shape = box
	shape.position = ground_centre+Vector3.DOWN*0.5
	ground.add_child(shape)
	add_child(ground)

func tunnel_cover(_s: float) -> float:
	return 0.0

func asphalt_color(_s: float) -> Color:
	return Color("#494b50")

func kerb_width(s: float, side: float) -> float:
	if boundaries!=null: return boundaries.kerb_width(s,side)
	return CarModel.CURB_WIDTH if curb_at(s,side) else 0.0

func wall_at(s: float, side: float) -> float:
	return boundaries.wall_at(s,side) if boundaries!=null else BARRIER

func build_edge(s: float, side: float) -> void:
	var cell := boundaries.at(s,side)
	var edge := edge_at(s,side)
	var end_edge := edge_at(s+STEP,side)
	if cell.kind!=Boundary.Kerb.NONE:
		var divisions := 4 if cell.kind==Boundary.Kerb.RIBBED else 1
		for segment in range(divisions):
			var t := float(segment)/divisions
			var u := float(segment+1)/divisions
			var near := lerpf(edge,end_edge,t)
			var far := lerpf(edge,end_edge,u)
			var w := lerpf(cell.width,cell.next_width,t)
			var v := lerpf(cell.width,cell.next_width,u)
			var stripe := floori((s+t*STEP)/(2.0 if divisions>1 else 3.0))
			var paint := curb_light if stripe%2==0 else curb_dark
			paint = kerb_paint(stripe,paint)
			for k in range(4):
				var pair := Vector2(k,k+1)*(0.25*side)
				var start := Vector2.ONE*(near*side)+pair*w
				var end := Vector2.ONE*(far*side)+pair*v
				var heights := Vector4(cell.height(k,t),cell.height(k+1,t),cell.height(k,u),cell.height(k+1,u))
				var colour := Color("#f5c323") if cell.kind==Boundary.Kerb.SAUSAGE and k>=2 else paint
				_draw_strip(s+t*STEP,s+u*STEP,start,end,0.014,colour,Pavement.KERB,heights,true,false,Vector2(k,k+1)*0.25)
	var a := edge+cell.width
	var b := end_edge+cell.next_width
	# A ragged strip of compacted soil on the grass side of the painted
	# edge. Keep it off paved shoulders, recovery routes and the pit lane.
	if not cell.protected_exit and not cell.access and not (side==pit_side and pit_progress(s+STEP*0.5)<=pit_length()):
		var soil := 0.14+0.06*sin(s*0.81+side)
		var next_soil := 0.14+0.06*sin((s+STEP)*0.81+side)
		if cell.surface(a+soil,0.0)==Boundary.Ground.GRASS and cell.surface(b+next_soil,1.0)==Boundary.Ground.GRASS:
			_draw_strip(s,s+STEP,Vector2(a,a+soil)*side,Vector2(b,b+next_soil)*side,0.008,Color("#786b4b"),Pavement.APRON,Vector4.ZERO,false,true,Vector2(2,3))
	for k in range(4):
		var c := cell.ends[k]
		var d := cell.next_ends[k]
		var ground := cell.layers[k]
		if ground!=Boundary.Ground.GRASS and (c>a+0.001 or d>b+0.001):
			var paint := apron_paint(s,ground)
			var kind := Pavement.NONE if paint==GRAVEL else Pavement.APRON
			# Negative coordinates identify the drainage channel on the apron.
			var coord := Vector2(-1,-2) if ground==Boundary.Ground.DRAIN else Vector2(0,1)
			if ground==Boundary.Ground.PAINT and draw_apron_paint(s,side,Vector2(a,c),Vector2(b,d)):
				a = c
				b = d
				continue
			# A wide surveyed strip bends where the road's banking levels out, like the ground under it.
			if cell.zone>=0 and minf(c,d)>bank_reach and maxf(a,b)<bank_reach:
				var fold := (bank_reach-a)/(c-a)
				_draw_strip(s,s+STEP,Vector2(a,bank_reach)*side,Vector2(b,bank_reach)*side,0.009,paint,kind,Vector4.ZERO,false,true,Vector2(0,fold))
				a = bank_reach
				b = bank_reach
				coord.x = fold
			_draw_strip(s,s+STEP,Vector2(a,c)*side,Vector2(b,d)*side,0.009,paint,kind,Vector4.ZERO,false,true,coord)
		a = c
		b = d
	if cell.protected_exit:
		var near := cell.wall if not cell.access else edge
		var far := wall_at(s+STEP,side) if not cell.access else end_edge
		_draw_strip(s,s+STEP,side*Vector2(near,cell.wall+3.8),side*Vector2(far,wall_at(s+STEP,side)+3.8),0.018,Color("#616267"),Pavement.APRON,Vector4.ZERO,false,true)
	if cell.escape and posmod(int(s/STEP),3)!=0:
		var lane := edge+cell.width+1.0+2.3*cell.route
		var end_lane := end_edge+cell.next_width+1.0+2.3*boundaries.at(s+STEP,side).route
		if lane+0.2<cell.wall and end_lane+0.2<wall_at(s+STEP,side):
			_draw_strip(s,s+STEP,side*Vector2(lane,lane+0.13),side*Vector2(end_lane,end_lane+0.13),0.022,Color("#eee9da"),Pavement.MARKING,Vector4.ZERO,false,true)

func draw_apron_paint(_s: float, _side: float, _near: Vector2, _far: Vector2) -> bool:
	return false

func kerb_paint(_stripe: int, paint: Color) -> Color:
	return paint

func apron_paint(s: float, ground: int) -> Color:
	match ground:
		Boundary.Ground.TURF: return Color("#427448")
		Boundary.Ground.PAINT:
			var colour := runoff_color_at(s)
			return Color("#638d86") if colour==GRAVEL else colour
		Boundary.Ground.ASPHALT: return Color("#555657")
		Boundary.Ground.DIRTY: return Color("#686663")
		Boundary.Ground.CONCRETE: return Color("#888783")
		Boundary.Ground.DRAIN: return Color("#393d3d")
	return GRAVEL

func build_road() -> void:
	var chalk := Color("#f2f0d8")
	var segments := centres.size()-1
	var runoff_side := -1.0
	runoff_sides.resize(segments)
	runoff_sides.fill(0.0)
	for i in range(segments):
		var s := i * STEP
		var asphalt := asphalt_color(s+STEP*0.5)
		var stripe := chalk
		if pavement_profile!=null:
			asphalt = pavement_profile.tint(asphalt,i)
			stripe = pavement_profile.stripe(i,chalk,asphalt)
		if profile_edges==null:
			ribbon(s,s+STEP,-half_width,half_width,0.012,asphalt,Pavement.ASPHALT)
		else:
			var a := profile_edges.edges[i]
			var b := profile_edges.edges[i+1]
			for side: float in [-1.0,1.0]:
				var mid := side*bank_reach*0.5
				_draw_strip(s,s+STEP,Vector2(0,mid),Vector2(0,mid),0.012,asphalt,Pavement.ASPHALT)
				_draw_strip(s,s+STEP,Vector2(mid,a.x if side<0 else a.y),Vector2(mid,b.x if side<0 else b.y),0.012,asphalt,Pavement.ASPHALT)
		for side in [-1.0, 1.0]:
			ribbon(s,s+STEP,side*(half_width-0.18),side*half_width,0.022,stripe,Pavement.MARKING)
			if boundaries!=null:
				build_edge(s,side)
				if boundaries.at(s,side).apron: runoff_sides[i] = side
			elif curb_at(s,side):
				var curb := curb_light if i % 4 < 2 else curb_dark
				ribbon(s,s+STEP,side*half_width,side*(half_width+CarModel.CURB_WIDTH),0.024,curb,Pavement.KERB)
		if boundaries==null and has_outside_runoff(s):
			# Runoff lies outside the local bend: left of a right-hander, right of a left-hander.
			var turn := angle_difference(headings[posmod(i-4,segments)],headings[(i+4)%segments])
			if absf(turn)>0.02:
				runoff_side = -1.0 if turn>0 else 1.0
			ribbon(s,s+STEP,runoff_side*(BARRIER-0.3),runoff_side*(half_width+1.1),0.006,runoff_color_at(s))
			runoff_sides[i] = runoff_side
	# Slots for the largest field, both cars of every team; smaller ones leave the back rows empty.
	for i in range(-16,6):
		var s := grid_station(i)
		var lane := -2.4 if i%2==0 else 2.4
		ribbon(s+1.9,s+2.05,lane-1.2,lane+1.2,0.028,chalk,Pavement.MARKING)
		for side in [-1.0,1.0]:
			ribbon(s+0.9,s+2.0,lane+side*1.2,lane+side*1.2+0.1,0.028,chalk,Pavement.MARKING)
	build_pit_surface(chalk)
	for k in range(24):
		for row in range(2):
			var s := LINE + row*0.7
			var x := (k-12)*half_width/12.0
			var color := chalk if (k+row)%2==0 else Color("#20232b")
			var a := Vector2((k-12)*edge_at(s,x)/12.0,(k-11)*edge_at(s,x)/12.0)
			var b := Vector2((k-12)*edge_at(s+0.7,x)/12.0,(k-11)*edge_at(s+0.7,x)/12.0)
			_draw_strip(s,s+0.7,a,b,0.03,color,Pavement.MARKING)
	for surface: SurfaceTool in batches.values():
		var strip := MeshInstance3D.new()
		surface.index()
		strip.mesh = surface.commit()
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		road_meshes.add_child(strip)
	batches.clear()
	build_pit_wall()
	build_access()
	if boundaries!=null:
		if not kerb_faces.is_empty(): install_kerbs(kerb_faces)
		kerb_faces = PackedVector3Array()
		return
	for side: float in [-1.0,1.0]:
		var start := -1
		for i in range(centres.size()):
			var station := roundi(i*STEP)
			if i<centres.size()-1 and curb_at(station,side):
				if start<0: start = station
			elif start>=0:
				curb_collision(start,station,side)
				start = -1

# The run-off side at station s: -1 left, 1 right, 0 none.
func runoff_at(s: float) -> float:
	if runoff_sides.is_empty(): return 0.0
	return runoff_sides[posmod(floori(fposmod(s,length_m)/STEP),runoff_sides.size())]

func runoff_paved_at(_s: float) -> bool:
	return runoff_paved

func runoff_color_at(s: float) -> Color:
	return Color("#5a5d63") if runoff_paved_at(s) else GRAVEL

func pit_length() -> float:
	return pit_to-pit_from

func build_pit_route() -> void:
	pit_route = null
	if pit_stretches.is_empty(): return
	pit_route = PitRoute.new(self,pit_survey,pit_stretches)

# Metres over which the pit exit tapers back to the road.
func pit_merge() -> float:
	return pit_taper if pit_exit_taper<0.0 else pit_exit_taper

func pit_limit_start() -> float:
	return pit_taper if pit_limit_from<0.0 else pit_limit_from

func pit_limit_end() -> float:
	return pit_length()-pit_merge()*0.4 if pit_limit_to<0.0 else pit_limit_to

# The stretch of the pit lane's own path at station s, or null where the lane is beside the road.
func pit_stretch(s: float) -> PitRoute.Stretch:
	return null if pit_route==null else pit_route.stretch_at(pit_progress(s))

# Metres to drive from station from to station to by way of the pit lane; negative when to is behind.
func pit_ahead(from: float, to: float) -> float:
	var gap := wrapf(to-from,-length_m*0.5,length_m*0.5)
	if pit_route==null: return gap
	var d := pit_approach(from)
	return gap+pit_route.extra(d+gap)-pit_route.extra(d)

# The pit lane at station s, as driving_frame() gives the road: lanes measured from its origin
# are the same as beside the road, so the lane's middle is always at pit_lane_at().
func pit_frame(s: float) -> Transform3D:
	var stretch := pit_stretch(s)
	if stretch==null: return driving_frame(s)
	var d := pit_progress(s)
	var pose := PitRoute.pose(stretch,d)
	pose.origin -= pose.basis.x*pit_lane_at(d)
	return pose

func pit_road(s: float, lane: float) -> Vector3:
	if pit_stretch(s)==null: return road(s,lane)
	var pose := pit_frame(s)
	return pose.origin+pose.basis.x*lane

func pit_direction(s: float) -> Vector3:
	if pit_stretch(s)==null: return direction(s)
	return (pit_road(s+0.5,0.0)-pit_road(s-0.5,0.0)).normalized()

# Whether the pit lane, its walls included, takes up the ground beside the road at station s.
const PIT_ROOM := 23.5
func pit_beside(s: float) -> bool:
	if pit_route==null: return pit_progress(s)<=pit_length()
	if pit_stretch(s)==null and pit_progress(s)<=pit_length(): return true
	return pit_gap(s)<PIT_ROOM

# Distance from the road's centreline to the nearest part of the pit lane's own path.
func pit_gap(s: float) -> float:
	if pit_route==null: return INF
	return pit_route.road_gaps[int(fposmod(s,length_m)/STEP)]

# How far out the road's own ground runs before the wall of the pit lane's own path.
func pit_room(s: float) -> float:
	if pit_route==null or (pit_stretch(s)==null and pit_progress(s)<=pit_length()): return INF
	var gap := pit_gap(s)
	return gap-clampf(gap-PIT_WALL,1.8,PitRoute.WALL)-0.4

# How far out the pit lane needs level ground beside the road.
func pit_level(s: float) -> float:
	if pit_stretch(s)==null and pit_progress(s)<=pit_length(): return PIT_EDGE+2.0
	return lerpf(PIT_EDGE+2.0,13.0,smoothstep(15.0,22.0,pit_gap(s)))

# True when a ground point lies within margin metres of the pit lane or its garages: beside the
# pit straight, from the pit wall out to the garages' back wall.
func in_pits(location: Vector3, margin := 0.0) -> bool:
	# A point outside the box round the whole pit lane is not in it: checking every station of the
	# lane takes about a millisecond, and the dressing asks this thousands of times.
	if not pit_box_for(pit_from,pit_to).grow(margin+10.0).has_point(Vector2(location.x,location.z)): return false
	if pit_route!=null and pit_route.nearest(location.x,location.z).x<PitRoute.OUTER_WALL+0.7+margin: return true
	for k in range(int(pit_length()/STEP)+1):
		var s := LINE+pit_from+k*STEP
		if pit_stretch(s)!=null: continue
		var offset := location-road(s)
		offset.y = 0.0
		var along := direction(s)
		along.y = 0.0
		if absf(offset.dot(along.normalized()))>STEP*0.5+margin: continue
		var lane := offset.dot(across(s))*pit_side
		if lane>PIT_WALL-margin and lane<PIT_EDGE+PIT_GARAGE_DEPTH+margin: return true
	return false

# The box on the plan round the pit lane and its garages, from the pit wall to the garages' back
# wall, kept for the pit lane's current ends.
var pit_box := Rect2()
var pit_box_ends := Vector2(INF,INF)
func pit_box_for(from: float, to: float) -> Rect2:
	if pit_box_ends==Vector2(from,to): return pit_box
	pit_box_ends = Vector2(from,to)
	var first := true
	for k in range(int((to-from)/STEP)+1):
		var s := LINE+from+k*STEP
		for lane: float in [PIT_WALL,PIT_EDGE+PIT_GARAGE_DEPTH]:
			var p := road(s)+across(s)*pit_side*lane
			pit_box = pit_box.expand(Vector2(p.x,p.z)) if not first else Rect2(Vector2(p.x,p.z),Vector2.ZERO)
			first = false
	if pit_route!=null: pit_box = pit_box.merge(pit_route.bounds)
	pit_box = pit_box.grow(STEP)
	return pit_box

# Metres along the pit lane from its entry; more than pit_length() outside it.
func pit_progress(s: float) -> float:
	return fposmod(s-LINE-pit_from,length_m)

# The same, negative on the approach to the entry, for up to a quarter of a lap.
func pit_approach(s: float) -> float:
	var d := pit_progress(s)
	return d-length_m if d>length_m*0.75 else d

# Lateral position (metres right of the centreline, negative on the left) of the lane a pitting
# car follows, d metres into the pit lane.
func pit_lane_at(d: float) -> float:
	var span := pit_length()
	var lane := PIT_FAST
	if d<pit_taper: lane = lerpf(pit_join,PIT_FAST,smoothstep(0.0,pit_taper,d))
	elif d>span-pit_merge(): lane = lerpf(PIT_FAST,pit_join,smoothstep(span-pit_merge(),span,d))
	return lane*pit_side

# The speed in m/s that lets a car hold the fast lane d metres into the pit lane, where the lane
# turns tightly on the inside of a road bend, and on the way into that bend; INF elsewhere. At the
# pit limit a car needs a radius of about 35 m.
const PIT_BEND_GRIP := 14.0
const PIT_BEND_FROM := 34.0
var pit_bend_speeds := PackedFloat32Array()
func pit_bend_speed(d: float) -> float:
	if pit_bend_speeds.is_empty() or d<0.0 or d>pit_length(): return INF
	return pit_bend_speeds[mini(int(d/STEP),pit_bend_speeds.size()-1)]

func survey_pit_bends() -> void:
	pit_bend_speeds.clear()
	var speeds := PackedFloat32Array()
	var tight := false
	for i in range(ceili(pit_length()/STEP)):
		var d := i*STEP
		var s := LINE+pit_from+d
		var lane := pit_lane_at(d)
		var radius := INF if pit_stretch(s)!=null else bend_radius(road(s-6.0,lane),road(s,lane),road(s+6.0,lane))
		tight = tight or radius<PIT_BEND_FROM
		speeds.append(sqrt(PIT_BEND_GRIP*radius) if radius<PIT_BEND_FROM else INF)
	if not tight: return
	for i in range(speeds.size()-2,-1,-1): speeds[i] = minf(speeds[i],sqrt(speeds[i+1]**2+2.0*PitRoute.BRAKES*STEP))
	pit_bend_speeds = speeds

# Where the next stretch on the pit lane's own path starts, in metres into the lane; INF past the last.
func pit_narrows_after(d: float) -> float:
	if pit_route!=null:
		for stretch in pit_route.stretches:
			if stretch.start>=d: return stretch.start
	return INF

func pit_divider(d: float) -> float:
	return absf(pit_lane_at(d))-1.6

# The painted divider starts on the racing surface. Only commit once the
# centre of the car is beyond the road edge and inside the paved entrance.
func inside_pit_entry(s: float, lane: float) -> bool:
	var d := pit_approach(s)
	if d<0.0 or d>pit_taper: return false
	var out := lane*pit_side
	return out>edge_at(s,pit_side) and out>pit_divider(d) and out<=paved_pit_side(s)

# Paved width from the centreline out on the pit lane's side at station s, in metres; 0 away
# from the pit lane, and where it follows its own path.
func paved_pit_side(s: float) -> float:
	var d := pit_progress(s)
	if d>pit_length() or pit_route!=null and pit_route.stretch_at(d)!=null: return 0.0
	return pit_width(d)

# How far out the paving reaches d metres into the pit lane.
func pit_width(d: float) -> float:
	return minf(PIT_EDGE,absf(pit_lane_at(d))+3.6)

# A strip on the pit lane's side between lanes a and b, measured out from the centreline.
func pit_ribbon(s: float, end: float, a: float, b: float, height: float, color: Color) -> void:
	var pair := Vector2(minf(a*pit_side,b*pit_side),maxf(a*pit_side,b*pit_side))
	_draw_strip(s,end,pair,pair,height,color,Pavement.NONE)

# Metres into the pit lane of car i's box.
static func grid_station(slot: int) -> float:
	return START+floori(slot/2.0)*8.0+(2.8 if posmod(slot,2)==1 else 0.0)

func pit_box_at(i: int) -> float:
	var gap := minf(PIT_BOX_GAP,(pit_to-pit_merge()-4.0-pit_box_from)/10.0)
	return pit_box_from-pit_from+i*gap

func pit_cut_at(s: float) -> bool:
	return circuit_id=="abu_dhabi" and s>=LINE+8-STEP and s<=LINE+120

func build_pit_surface(chalk: Color) -> void:
	var span := pit_length()
	var tarmac := Color("#4d5059")
	for k in range(ceili(span/STEP)):
		var d := k*STEP
		var s := LINE+pit_from+d
		if pit_route!=null and pit_route.stretch_at(d+STEP*0.5)!=null: continue
		var edge := pit_width(d)
		var next_edge := pit_width(d+STEP) if d+STEP<=span else edge
		var a := road(s,edge_at(s,pit_side)*pit_side)
		var b := road(s,edge*pit_side)
		var c := road(s+STEP,edge_at(s+STEP,pit_side)*pit_side)
		var e := road(s+STEP,next_edge*pit_side)
		if not batches.has(tarmac):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_material(material(tarmac))
			batches[tarmac] = surface
		var st: SurfaceTool = batches[tarmac]
		if pit_cut_at(s):
			for lane: float in [CUT_IN,CUT_OUT]:
				var near := road(s,lane)
				var far := road(s+STEP,lane)
				for v in [a,c,near,near,c,far]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v+Vector3.UP*0.011)
				a = near
				c = far
		# Keep the Yas tunnel floor front-facing under the overhead lamps, and the lane one shade
		# where it meets the part on its own path.
		for v in ([a,c,b,b,c,e] if pit_side>0 and (circuit_id=="abu_dhabi" or pit_route!=null) else [a,b,c,b,e,c]):
			st.set_normal(Vector3.UP)
			st.add_vertex(v+Vector3.UP*0.011)
		if d>=pit_taper and d<span-pit_merge():
			pit_ribbon(s,s+STEP,edge,PIT_EDGE+0.65,0.012,tarmac)
			pit_ribbon(s,s+STEP,PIT_WALL+0.45,PIT_WALL+0.6,0.02,chalk)
			pit_ribbon(s,s+STEP,PIT_EDGE-0.15,PIT_EDGE,0.02,chalk)
			if k%4==0: pit_ribbon(s,s+STEP,PIT_BOX-1.65,PIT_BOX-1.48,0.026,chalk)
		elif edge>edge_at(s,pit_side)+0.45 and next_edge>edge_at(s+STEP,pit_side)+0.45:
			var border_key := [chalk,floori(fposmod(s,maxf(length_m,1.0))/220.0)]
			if not batches.has(border_key):
				var bsurf := SurfaceTool.new()
				bsurf.begin(Mesh.PRIMITIVE_TRIANGLES)
				bsurf.set_material(material(chalk))
				batches[border_key] = bsurf
			var border: SurfaceTool = batches[border_key]
			var inward := -across(s)*0.18*pit_side
			var end_inward := -across(s+STEP)*0.18*pit_side
			for v: Vector3 in [b,b+inward,e,e,b+inward,e+end_inward]:
				border.set_normal(Vector3.UP)
				border.add_vertex(v+Vector3.UP*0.027)
	# The player's box is marked gold over its grey (mark_player_box()).
	for i in range(11):
		var s := LINE+pit_from+pit_box_at(i)
		var near := PIT_BOX-1.4
		var far := PIT_EDGE-0.15
		pit_ribbon(s-3.0,s+3.0,near,far,0.018,Color("#666b6f"))
		pit_ribbon(s+1.5,s+1.75,near+0.25,near+1.1,0.027,chalk)
		pit_ribbon(s+1.5,s+1.75,far-1.1,far-0.25,0.027,chalk)
		pit_ribbon(s-3.0,s-2.85,near,far,0.024,chalk)
		pit_ribbon(s+2.85,s+3.0,near,far,0.024,chalk)
		pit_ribbon(s-3.0,s+3.0,near,near+0.15,0.024,chalk)
		# Rubber left in the box: darker patches where the four tyres stand, and fainter
		# streaks from the rear wheels pulling away. Two shared colours keep it to two batches.
		for wheel_lane: float in [PIT_BOX-0.78,PIT_BOX+0.78]:
			for axle: float in [-1.6,1.6]:
				pit_ribbon(s+axle-0.24,s+axle+0.24,wheel_lane-0.17,wheel_lane+0.17,0.0215,PIT_STAIN)
			pit_ribbon(s-1.36,s+2.8,wheel_lane-0.12,wheel_lane+0.12,0.021,PIT_STREAK)
	# Painted limit lines across the lane where the 80 km/h limit starts and ends.
	for limit_at: float in [pit_limit_start(),pit_limit_end()]:
		if pit_route!=null and pit_route.stretch_at(limit_at)!=null: continue
		var s := LINE+pit_from+limit_at
		pit_ribbon(s,s+0.45,PIT_WALL+0.6,PIT_EDGE-0.15,0.028,chalk)
	build_pit_lines(chalk)
	if pit_route!=null: build_pit_route_surface(chalk,tarmac)

# The tarmac, edge lines and walls of the pit lane where it follows its own path. The walls are one
# mesh and one collision body for each stretch.
func build_pit_route_surface(chalk: Color, tarmac: Color) -> void:
	var paint := func(a: Array, b: Array, height: float, color: Color) -> void:
		var st: SurfaceTool = batches[color]
		for v: Vector3 in ([a[0],a[1],b[0],b[0],a[1],b[1]] if pit_side<0 else [a[0],b[0],a[1],a[1],b[0],b[1]]):
			st.set_normal(Vector3.UP)
			st.add_vertex(v+Vector3.UP*height)
	for color: Color in [chalk,tarmac]:
		if batches.has(color): continue
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(material(color))
		batches[color] = surface
	for limit_at: float in [pit_limit_start(),pit_limit_end()]:
		if pit_route.stretch_at(limit_at)==null: continue
		var ends := []
		for d: float in [limit_at,limit_at+0.45]:
			var at := PitRoute.pose(pit_route.stretch_at(limit_at),d)
			var out := at.basis.x*pit_side
			ends.append([at.origin-out*(PitRoute.HALF-0.3),at.origin+out*(PitRoute.HALF-0.15)])
		paint.call(ends[0],ends[1],0.028,chalk)
	const RISE := Vector3.UP*0.9
	const FOOT := Vector3.DOWN*0.4
	for stretch in pit_route.stretches:
		var walls := SurfaceTool.new()
		walls.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces := PackedVector3Array()
		for k in range(stretch.points.size()-1):
			var rows := []
			for j: int in [k,k+1]:
				var out := stretch.rights[j]*pit_side
				var p := stretch.points[j]
				var near := PitRoute.inside(stretch,j)
				rows.append([p-out*near,p-out*(near-0.55),p-out*(near-0.4),p+out*(PitRoute.HALF-0.15),
					p+out*PitRoute.HALF,p+out*PitRoute.OUTER_WALL,out,p])
			var a: Array = rows[0]
			var b: Array = rows[1]
			paint.call([a[0],a[7]],[b[0],b[7]],0.011,tarmac)
			paint.call([a[7],a[4]],[b[7],b[4]],0.011,tarmac)
			if k==0:
				var on := PitRoute.overlap(stretch,true)
				paint.call([a[0]+on,a[4]+on],[a[0],a[4]],0.011,tarmac)
			if k==stretch.points.size()-2:
				var on := PitRoute.overlap(stretch,false)
				paint.call([b[0],b[4]],[b[0]+on,b[4]+on],0.011,tarmac)
			paint.call([a[1],a[2]],[b[1],b[2]],0.02,chalk)
			paint.call([a[3],a[4]],[b[3],b[4]],0.02,chalk)
			for wall: Array in [[0,-0.5],[5,0.5]]:
				var out: Vector3 = a[6]
				var c: Vector3 = a[wall[0]]
				var d: Vector3 = b[wall[0]]
				var e: Vector3 = c+a[6]*wall[1]
				var g: Vector3 = d+b[6]*wall[1]
				var lane_side := -out*signf(wall[1])
				wall_face(walls,c+FOOT,d+FOOT,c+RISE,d+RISE,lane_side)
				wall_face(walls,e+FOOT,g+FOOT,e+RISE,g+RISE,-lane_side)
				wall_face(walls,c+RISE,d+RISE,e+RISE,g+RISE,Vector3.UP)
				faces.append_array(PackedVector3Array([c+FOOT,d+FOOT,c+RISE,d+FOOT,d+RISE,c+RISE]))
				faces.append_array(PackedVector3Array([e+FOOT,g+FOOT,e+RISE,g+FOOT,g+RISE,e+RISE]))
				if k==0 or k==stretch.points.size()-2:
					var at: Vector3 = c if k==0 else d
					var back: Vector3 = e if k==0 else g
					var way := out.cross(Vector3.UP)*pit_side*(1.0 if k==0 else -1.0)
					wall_face(walls,at+FOOT,back+FOOT,at+RISE,back+RISE,way)
					faces.append_array(PackedVector3Array([at+FOOT,back+FOOT,at+RISE,back+FOOT,back+RISE,at+RISE]))
		walls.set_material(material(Color("#d9d6c8")))
		walls.index()
		var item := MeshInstance3D.new()
		item.name = "PitRouteWalls"
		item.mesh = walls.commit()
		add_child(item)
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		var body := StaticBody3D.new()
		body.add_child(collider)
		body.add_to_group(BARRIER_GROUP)
		item.add_child(body)

# The painted lines where the pit lane leaves and rejoins the road, along the inside edge of a
# pitting car's path through each taper: they run from the road to the end of the pit wall.
func build_pit_lines(chalk: Color) -> void:
	var span := pit_length()
	var key := [chalk,"pit lines"]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material(chalk))
	batches[key] = surface
	for part: Vector2 in [Vector2(pit_taper*0.2,pit_taper),Vector2(span-pit_merge(),span-pit_merge()*0.2)]:
		var d := part.x
		while d<part.y-0.01:
			var e := minf(d+1.0,part.y)
			var corners: Array[Vector3] = []
			for at: float in [d,e]:
				var lane := pit_divider(at)
				var s := LINE+pit_from+at
				corners.append(road(s,(lane-0.1)*pit_side))
				corners.append(road(s,(lane+0.1)*pit_side))
			for v: Vector3 in [corners[0],corners[1],corners[2],corners[1],corners[3],corners[2]]:
				surface.set_normal(Vector3.UP)
				surface.add_vertex(v+Vector3.UP*0.03)
			d = e

# The garage row, with each team's stand on the pit wall in front of its box. paint_teams()
# dresses them, and the paddock trucks, in the colours of the teams using the boxes.
var garages: Node3D
func build_pit_garages(accent: Color) -> void:
	garages = preload("res://src/tracks/pit_garages.gd").new()
	garages.name = "PitGarages"
	add_child(garages)
	var width := pit_box_at(1)-pit_box_at(0)-0.35
	for i in range(11):
		var s := LINE+pit_from+pit_box_at(i)
		var side := across(s)*pit_side
		var frame := Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),road(s,(PIT_EDGE+0.65)*pit_side))
		if illumination!=null: illumination.block(Transform3D(frame.basis,frame.origin+side*6),12,width,7.0)
		garages.bay(frame,width,i,accent,venue)
		garages.stand(Transform3D(frame.basis,road(s,PIT_WALL*pit_side)),i,accent)
	garages.finish()

# teams lists the team using each box, from the first box at the pit entry.
func paint_teams(teams: Array) -> void:
	if garages!=null: garages.paint_teams(teams)

# The gold floor of the player's box, between the chalk lines of box slot.
var player_box: MeshInstance3D
func mark_player_box(slot: int) -> void:
	var near := PIT_BOX-1.4
	var far := PIT_EDGE-0.15
	if player_box==null:
		player_box = MeshInstance3D.new()
		player_box.name = "PlayerBox"
		player_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(player_box)
	# On the lane's own surface, as the grey box floors are, between them and the chalk.
	var s := LINE+pit_from+pit_box_at(slot)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material(Color("#c99a45")))
	var a := road(s-3.0,near*pit_side)
	var b := road(s-3.0,far*pit_side)
	var c := road(s+3.0,near*pit_side)
	var e := road(s+3.0,far*pit_side)
	for v: Vector3 in [a,b,c,b,e,c]:
		surface.set_normal(Vector3.UP)
		surface.add_vertex(v+Vector3.UP*0.021)
	player_box.mesh = surface.commit()

# The light at the end of the pit lane: red while it is closed, before a race start, green
# while it is open.
var exit_light: Node3D
var exit_lamps: Array[MeshInstance3D] = []
var exit_open := true
const EXIT_COLOURS := [[Color("#ff352b"),Color("#3a1715")],[Color("#39ee87"),Color("#13301f")]]
func build_pit_exit_light() -> void:
	var s := LINE+(pit_to-pit_merge() if pit_limit_to<0.0 else pit_from+pit_limit_to)
	exit_light = Node3D.new()
	exit_light.name = "PitExitLight"
	add_child(exit_light)
	# Kept out of the scenery batch: its lamps change colour.
	surface_roots.append(exit_light)
	exit_light.position = road(s,(PIT_EDGE+0.9)*pit_side)
	exit_light.rotation.y = atan2(-direction(s).x,-direction(s).z)
	for part: Array in [[Vector3(0,1.5,0),Vector3(0.16,3.0,0.16),Color("#717974")],[Vector3(0,3.2,0),Vector3(0.34,0.8,0.26),Color("#1b2226")]]:
		var piece := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = part[1]
		mesh.material = material(part[2])
		piece.mesh = mesh
		piece.position = part[0]
		exit_light.add_child(piece)
	for k in range(2):
		var lamp := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.22,0.22,0.05)
		lamp.mesh = mesh
		lamp.position = Vector3(0,3.38-k*0.34,0.14)
		exit_light.add_child(lamp)
		exit_lamps.append(lamp)
		for lit in [true,false]:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = EXIT_COLOURS[k][0 if lit else 1]
			if lit: mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			exit_materials.append(mat)
	exit_open = false
	set_pit_exit_open(true)

# Lit and unlit materials for the red lamp, then the green one.
var exit_materials: Array[StandardMaterial3D] = []
func set_pit_exit_open(open: bool) -> void:
	if open==exit_open or exit_lamps.is_empty(): return
	exit_open = open
	for k in range(2):
		exit_lamps[k].material_override = exit_materials[k*2+(0 if (k==1)==open else 1)]

func build_pit_wall() -> void:
	var span := pit_length()
	var d := pit_taper
	while d<span-pit_merge()-0.5:
		var own: PitRoute.Stretch = null if pit_route==null else pit_route.stretch_at(d+0.1)
		if own!=null:
			d = own.end
			continue
		var piece := minf(8.0,span-pit_merge()-d)
		if pit_route!=null:
			for stretch in pit_route.stretches:
				if stretch.start>d: piece = minf(piece,stretch.start-d)
		var s := LINE+pit_from+d+piece*0.5
		var wall := block(Vector3(0.5,0.9,piece),road(s,PIT_WALL*pit_side)+Vector3.UP*0.45,Color("#d9d6c8"))
		wall.rotation.y = atan2(-direction(s).x,-direction(s).z)
		make_barrier(wall)
		d += piece
	sign_at(LINE+pit_from+pit_in_sign.x,pit_in_sign.y*pit_side,"PIT IN",4.5,1.3)
	var limit_at := LINE+pit_from+pit_limit_start()
	var limit_sign := speed_limit_sign(limit_at,18.5*pit_side)
	if pit_stretch(limit_at)!=null:
		var pose := pit_frame(limit_at)
		limit_sign.transform = Transform3D(pose.basis,pit_road(limit_at,18.5*pit_side))
	# Clear of the pit lane's paved edge: the sign is 4.8 m wide.
	sign_at(LINE+pit_to-pit_merge()*0.4,19.2*pit_side,"PIT EXIT",4.8,1.25)
	build_pit_exit_light()

# Gives a scenery piece a collision body that damages the cars that hit it.
# A street circuit's catch fence: chain-link panels height metres tall standing on a wall's top
# edge and leaning toward the road, on a steel post every second run. Each run is
# [from, to, inward]: two points on the wall top and the level direction toward the road.
# The fence is seen, not driven into: the wall below it stops the cars.
static var _fence_material: ShaderMaterial

func build_catch_fence(runs: Array, height: float) -> void:
	if runs.is_empty(): return
	var chunk_size := static_cell_size if static_cell_size>0.0 else 220.0
	var panel_surfaces := {}
	var post_surfaces := {}
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var along := 0.0
	for k in range(runs.size()):
		var a: Vector3 = runs[k][0]
		var b: Vector3 = runs[k][1]
		var inward: Vector3 = runs[k][2]
		if illumination!=null: illumination.segment(a,b,height*0.40)
		var lean := inward*height*0.16
		var a_top := a+Vector3.UP*height+lean
		var b_top := b+Vector3.UP*height+lean
		var length := a.distance_to(b)
		var normal := (b-a).cross(a_top-a).normalized()
		var key := Vector2i(floori(a.x/chunk_size),floori(a.z/chunk_size))
		if not panel_surfaces.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			panel_surfaces[key] = st
		var panels: SurfaceTool = panel_surfaces[key]
		for corner: Array in [[a,0.0,0.0],[b,length,0.0],[a_top,0.0,height],[b,length,0.0],[b_top,length,height],[a_top,0.0,height]]:
			panels.set_normal(normal)
			panels.set_uv(Vector2(along+float(corner[1]),float(corner[2])))
			panels.add_vertex(corner[0])
		along += length
		if k%2==0:
			if not post_surfaces.has(key):
				var pst := SurfaceTool.new()
				pst.begin(Mesh.PRIMITIVE_TRIANGLES)
				post_surfaces[key] = pst
			var posts: SurfaceTool = post_surfaces[key]
			var axis := a_top-a
			var basis := Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(0.11,axis.length(),0.11))
			posts.append_from(box,0,Transform3D(basis,(a+a_top)*0.5))
			# Anchor shoe and top cable clamp, in the existing post batch.
			var socket := Basis(Quaternion(Vector3.UP,axis.normalized()))
			posts.append_from(box,0,Transform3D(socket.scaled_local(Vector3(0.23,0.24,0.23)),a+axis.normalized()*0.12))
			posts.append_from(box,0,Transform3D(socket.scaled_local(Vector3(0.17,0.12,0.17)),a_top-axis.normalized()*0.06))
	if _fence_material==null:
		_fence_material = ShaderMaterial.new()
		_fence_material.shader = FENCE_SHADER
	var fence := _fence_material
	var panel_root := Node3D.new()
	panel_root.name = "CatchFence"
	add_child(panel_root)
	surface_roots.append(panel_root)
	for key: Vector2i in panel_surfaces:
		var st: SurfaceTool = panel_surfaces[key]
		st.set_material(fence)
		st.index()
		var panel_mesh := MeshInstance3D.new()
		panel_mesh.name = "CatchFence%d_%d" % [key.x,key.y]
		panel_mesh.mesh = st.commit()
		panel_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel_root.add_child(panel_mesh)
	var post_mat := metal_material(Color("#66737a"),0.52,0.49)
	var post_root := Node3D.new()
	post_root.name = "CatchFencePosts"
	add_child(post_root)
	surface_roots.append(post_root)
	for key: Vector2i in post_surfaces:
		var pst: SurfaceTool = post_surfaces[key]
		pst.set_material(post_mat)
		pst.index()
		var post_mesh := MeshInstance3D.new()
		post_mesh.name = "CatchFencePosts%d_%d" % [key.x,key.y]
		post_mesh.mesh = pst.commit()
		post_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		post_root.add_child(post_mesh)

func make_barrier(item: MeshInstance3D, trimesh := false) -> void:
	if trimesh: item.create_trimesh_collision()
	else: item.create_convex_collision()
	for child in item.get_children():
		if child is StaticBody3D: child.add_to_group(BARRIER_GROUP)

# Ground level beside the road, lane metres right of the centreline at station s.
func verge_floor(s: float, lane: float) -> Vector3:
	return road(s,lane)

# Whether trackside pieces (trackside.gd) may stand at a point: not in water a circuit draws.
func on_dry_ground(_location: Vector3) -> bool:
	return true

# Whether a tyre wall may stand at station s on a side (-1 left, 1 right).
func barrier_allowed(s: float, side: float) -> bool:
	if pit_route!=null: return not (side*pit_side>0 and (pit_beside(s) or pit_beside(s-8.0) or pit_beside(s+8.0)))
	return not (side*pit_side>0 and pit_approach(s)>=-8.0 and pit_approach(s)<pit_length()+8.0)

# Whether the barrier at station s is a tyre wall rather than a steel guardrail.
func tyres_at(_s: float) -> bool:
	return true

const ARMCO := Color("#8b9296")
const ARMCO_POST := Color("#5f666b")

# Both the visible face and the impact mesh use the same wall endpoints.
func recovery_gap(s: float, side: float) -> bool:
	return boundaries!=null and boundaries.at(s,side).access

# The offset rear wall protects the marshal and the access lane from a
# direct impact, leaving a route around its ends for recovery vehicles.
func build_access() -> void:
	if boundaries==null or boundaries.access_s<0: return
	var side := boundaries.access_side
	var panels := SurfaceTool.new()
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	panels.set_material(material(Color("#db762e")))
	var runs := []
	var rise := Vector3.UP*1.15
	for k in range(-6,10,2):
		var s := boundaries.access_s+k
		var a := verge_floor(s,side*(wall_at(s,side)+3.8))
		var b := verge_floor(s+STEP,side*(wall_at(s+STEP,side)+3.8))
		var inward := -across(s)*side
		wall_face(panels,a,b,a+rise,b+rise,inward,true)
		wall_face(panels,b,a,b+rise,a+rise,-inward,true)
		runs.append([a+rise,b+rise,inward])
	var shield := MeshInstance3D.new()
	shield.name = "RecoveryShield"
	shield.mesh = panels.commit()
	add_child(shield)
	make_barrier(shield,true)
	build_catch_fence(runs,2.4)

# Walls away from the road's own stations, such as the far edge of a deep run-off: lines of ground
# points, each with the run-off on its left. They are built as the circuit's other walls are.
func spare_walls() -> Array[PackedVector3Array]:
	return []

# Those lines in pieces of 4 m at most, each [from, to, level direction toward the run-off].
func spare_wall_pieces() -> Array:
	var pieces := []
	for line in spare_walls():
		for i in range(line.size()-1):
			var count := maxi(1,ceili(line[i].distance_to(line[i+1])/4.0))
			var toward := Vector3.UP.cross(line[i+1]-line[i]).normalized()
			for k in range(count): pieces.append([line[i].lerp(line[i+1],float(k)/count),line[i].lerp(line[i+1],float(k+1)/count),toward])
	return pieces

# One length of tyre stacks between foot points a and b, with vertical seam gaps and a proud dark
# rubber conveyor belt along the impact face.
func build_tyre_stack(face: SurfaceTool, rubber: SurfaceTool, a: Vector3, b: Vector3, rise: Vector3, toward: Vector3) -> void:
	var depth := -toward*0.7
	var join := b.lerp(a,0.04)
	wall_face(face,a,join,a+rise,join+rise,toward,true)
	wall_face(rubber,join,b,join+rise,b+rise,toward,true)
	var belt_lo := Vector3.UP*0.52+toward*0.035
	var belt_hi := Vector3.UP*1.04+toward*0.035
	wall_face(rubber,a+belt_lo,b+belt_lo,a+belt_hi,b+belt_hi,toward)
	wall_face(rubber,a+rise,b+rise,a+rise+depth,b+rise+depth,Vector3.UP)
	wall_face(rubber,a+depth,b+depth,a+rise+depth,b+rise+depth,-toward,true)

func barrier_belts(colours: Array) -> Array[SurfaceTool]:
	var belts: Array[SurfaceTool] = []
	for k in range(colours.size()):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if k==4: st.set_material(metal_material(colours[k],0.45,0.52))
		else: st.set_material(barrier_finish(colours[k],k==3))
		belts.append(st)
	return belts

func build_barriers() -> void:
	var colours := [Color("#c8423a"),Color("#ebe6d8"),Color("#26272b"),ARMCO,ARMCO_POST]
	var sector_belts := {}
	var faces := PackedVector3Array()
	for side in [-1.0,1.0]:
		for i in range(0,centres.size()-1,2):
			var s := i*STEP
			var end := mini(i+2,centres.size()-1)*STEP
			if not barrier_allowed(s,side) or not barrier_allowed(end,side): continue
			if recovery_gap(s,side): continue
			var a := verge_floor(s,side*wall_at(s,side))+Vector3.DOWN*0.4
			var b := verge_floor(end,side*wall_at(end,side))+Vector3.DOWN*0.4
			if not barrier_clear(s,a,b): continue
			var sector: Variant = surface_sector(s,440.0,true)
			if not sector_belts.has(sector): sector_belts[sector] = barrier_belts(colours)
			var belts: Array = sector_belts[sector]
			if illumination!=null: illumination.segment(a,b,BARRIER_HEIGHT)
			var rise := Vector3.UP*(BARRIER_HEIGHT+0.4)
			var toward: Vector3 = -across((s+end)*0.5)*side
			var depth: Vector3 = -toward*0.7
			if boundaries!=null:
				var keep := 0.72 if boundaries.at(s,side).escape else (0.84 if tyres_at((s+end)*0.5) else 1.0)
				boundaries.at(s,side).wall_keep = keep
				boundaries.at(s+STEP,side).wall_keep = keep
			if boundaries!=null and boundaries.at(s,side).escape:
				# Stacked energy-absorbing blocks, with a recessed black joint.
				var join := b.lerp(a,0.024)
				var face: SurfaceTool = belts[0 if i%8<4 else 1]
				wall_face(face,a,join,a+rise,join+rise,toward,true)
				wall_face(belts[2],join,b,join+rise,b+rise,toward)
				wall_face(face,a+rise,b+rise,a+rise+depth,b+rise+depth,Vector3.UP)
				wall_face(belts[2],a+depth,b+depth,a+rise+depth,b+rise+depth,-toward,true)
			elif tyres_at((s+end)*0.5):
				build_tyre_stack(belts[0 if i%4<2 else 1],belts[2],a,b,rise,toward)
			else:
				build_guardrail(belts[3],belts[4],a+Vector3.UP*0.4,b+Vector3.UP*0.4,toward)
			faces.append_array(PackedVector3Array([a,b,a+rise,b,b+rise,a+rise]))
	var spare := spare_wall_pieces()
	if not spare.is_empty(): sector_belts[-1] = barrier_belts(colours)
	for k in range(spare.size()):
		var a: Vector3 = spare[k][0]+Vector3.DOWN*0.4
		var b: Vector3 = spare[k][1]+Vector3.DOWN*0.4
		var rise := Vector3.UP*(BARRIER_HEIGHT+0.4)
		if illumination!=null: illumination.segment(a,b,BARRIER_HEIGHT)
		build_tyre_stack(sector_belts[-1][k%2],sector_belts[-1][2],a,b,rise,spare[k][2])
		faces.append_array(PackedVector3Array([a,b,a+rise,b,b+rise,a+rise]))
	if faces.is_empty(): return
	walls_root = Node3D.new()
	walls_root.name = "TyreWalls"
	add_child(walls_root)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	var body := StaticBody3D.new()
	body.add_child(collider)
	body.add_to_group(BARRIER_GROUP)
	walls_root.add_child(body)
	for belts: Array in sector_belts.values():
		var mesh: ArrayMesh = null
		for k in range(belts.size()):
			belts[k].index()
			mesh = belts[k].commit(mesh)
		if mesh!=null:
			var chunk := MeshInstance3D.new()
			chunk.mesh = mesh
			walls_root.add_child(chunk)

func barrier_clear(_s: float, a: Vector3, b: Vector3) -> bool:
	return clear_of_road(a,BARRIER-1.2) and clear_of_road(b,BARRIER-1.2)

# One length of guardrail between ground points a and b, its face toward the road: two rails,
# each shaded as a folded W-beam by tilting the normals of its halves, and a post behind them
# at a.
func build_guardrail(rails: SurfaceTool, posts: SurfaceTool, a: Vector3, b: Vector3, toward: Vector3) -> void:
	for rail: Vector2 in [Vector2(0.3,0.58),Vector2(0.62,0.9)]:
		var middle := (rail.x+rail.y)*0.5
		for half: Vector2 in [Vector2(rail.x,middle),Vector2(middle,rail.y)]:
			var tilt := -0.5 if half.x==rail.x else 0.5
			var normal := (toward+Vector3.UP*tilt).normalized()
			wall_face(rails,a+Vector3.UP*half.x,b+Vector3.UP*half.x,a+Vector3.UP*half.y,b+Vector3.UP*half.y,normal,false,Vector2(0,0.5) if half.x==rail.x else Vector2(0.5,1))
	var along := (b-a).normalized()*0.07
	var front := a-toward*0.05+Vector3.DOWN*0.4
	var back := a-toward*0.19+Vector3.DOWN*0.4
	var rise := Vector3.UP*1.25
	wall_face(posts,front-along,front+along,front-along+rise,front+along+rise,toward)
	for edge: Vector3 in [-along,along]:
		wall_face(posts,front+edge,back+edge,front+edge+rise,back+edge+rise,edge.normalized())

func wall_face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, grounded := false, vertical := Vector2(0,1)) -> void:
	var foot := Color(0.76,0.77,0.79) if grounded else Color.WHITE
	var top := Color.WHITE
	var pts := [a,b,c,b,d,c]
	var cols := [foot,foot,top,foot,top,top]
	var seed := Vector2(a.x,a.z).round()
	for idx in range(6):
		surface.set_uv(Vector2(float(idx==1 or idx==3 or idx==4),vertical.x if idx==0 or idx==1 or idx==3 else vertical.y))
		surface.set_uv2(seed)
		surface.set_color(cols[idx])
		surface.set_normal(normal)
		surface.add_vertex(pts[idx])

func curb_collision(start: int, end: int, side: float) -> void:
	# The bevel rises 4 cm across the painted strip. One mesh covers each
	# continuous curb so wheel rays cross the joins without hitting end caps.
	var triangles := PackedVector3Array()
	for s in range(start,end,2):
		var near_h := 0.0 if s==start else 0.04
		var far_h := 0.0 if s+2==end else 0.04
		for strip in range(2):
			var left := side*(edge_at(s,side)+strip*CarModel.CURB_WIDTH*0.5)
			var right := left+side*CarModel.CURB_WIDTH*0.5
			var shift := side*(edge_at(s+STEP,side)-edge_at(s,side))
			var a := road(s,left)+Vector3.UP*(near_h if strip==1 else 0.001)
			var b := road(s,right)+Vector3.UP*(near_h if strip==0 else 0.001)
			var c := road(s+2,left+shift)+Vector3.UP*(far_h if strip==1 else 0.001)
			var d := road(s+2,right+shift)+Vector3.UP*(far_h if strip==0 else 0.001)
			triangles.append_array(PackedVector3Array([a,c,b,b,c,d] if side>0 else [a,b,c,b,d,c]))
	install_kerbs(triangles)

func install_kerbs(triangles: PackedVector3Array) -> void:
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(triangles)
	var shape := CollisionShape3D.new()
	shape.shape = mesh
	var body := StaticBody3D.new()
	body.add_child(shape)
	add_child(body)

func sign_at(s: float, lane: float, caption: String, width: float, height: float, braking := false) -> Node3D:
	var sign_root := Node3D.new()
	add_child(sign_root)
	sign_root.position = road(s,lane)
	sign_root.rotation.y = atan2(-direction(s).x,-direction(s).z)
	var plate := block(Vector3(width,height,0.20),Vector3.ZERO,Color("#f4edce") if braking else Color("#193436"))
	plate.reparent(sign_root,false)
	plate.position.y = 1.1+height*0.5
	var post := block(Vector3(0.16,1.3,0.18),Vector3.ZERO,Color("#717974"))
	post.reparent(sign_root,false)
	post.position.y = 0.6
	var label := Label3D.new()
	label.text = caption
	label.font_size = 68
	label.pixel_size = height/100.0
	label.modulate = Color("#121921") if braking else Color("#fff4ce")
	label.outline_size = 0
	plate.add_child(label)
	label.position.z = 0.12
	return sign_root

# The pit lane limit as a road-sign roundel, red ring on white, where the limit starts.
func speed_limit_sign(s: float, lane: float) -> Node3D:
	var sign_root := sign_at(s,lane,"",2.1,2.1)
	var plate: Node3D = sign_root.get_child(0)
	for disc: Array in [[1.0,Color("#c8202a"),0.12],[0.76,Color("#f4f1e8"),0.14]]:
		var shape := CylinderMesh.new()
		shape.top_radius = disc[0]
		shape.bottom_radius = disc[0]
		shape.height = 0.03
		shape.radial_segments = 24
		shape.rings = 1
		shape.material = material(disc[1])
		var face := MeshInstance3D.new()
		face.mesh = shape
		face.rotation.x = PI*0.5
		face.position.z = disc[2]
		plate.add_child(face)
	var limit_text: Label3D = plate.get_child(0)
	limit_text.text = "%d" % roundi(PIT_SPEED*3.6)
	limit_text.modulate = Color("#121921")
	limit_text.pixel_size = 0.012
	limit_text.position.z = 0.17
	return sign_root

# Each circuit places its own gantry, boards, stands and trees.
const Grandstand := preload("res://src/tracks/grandstand.gd")

func grandstand(s: float,lane: float,length_m: float,rows: int,accent: Color,covered := false,follow_ground := false) -> void:
	var front := verge_floor(s,lane) if follow_ground else road(s,lane)
	var outward := across(s)*signf(lane)
	var along := outward.cross(Vector3.UP)
	for x: float in [-1.2,rows*0.72,rows*1.45]:
		for z in range(ceili(length_m/4.0)+1):
			var offset := minf(z*4.0,length_m)-length_m*0.5
			if not clear_of_road(front+outward*x+along*offset,half_width+1.8): return
	if illumination!=null:
		var pose := Transform3D(Basis(outward,Vector3.UP,along),front+outward*rows*0.72)
		illumination.block(pose,rows*1.45,length_m,rows*0.45+(4.0 if covered else 0.0))
	var stand := Grandstand.new()
	stand.name = "Grandstand"
	stand.transform = Transform3D(Basis(outward,Vector3.UP,along),front)
	add_child(stand,true)
	stand.populate(length_m,rows,accent,covered,roundi(s*10.0+lane*31.0),scenery,venue)
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for lx: float in [-1.2,rows*1.45]:
		for lz: float in [-length_m*0.5,length_m*0.5]:
			var pt := stand.transform*Vector3(lx,0.0,lz)
			min_x = minf(min_x,pt.x)
			max_x = maxf(max_x,pt.x)
			min_z = minf(min_z,pt.z)
			max_z = maxf(max_z,pt.z)
	taken_ground.append(Rect2(min_x,min_z,max_x-min_x,max_z-min_z))
	if follow_ground:
		var foundation := block(Vector3(rows*1.45,3.0,length_m),
			front+outward*((rows-1)*0.725)-Vector3.UP*1.5,Color("#8e897c"))
		foundation.basis = stand.basis

func build_scenery() -> void:
	pass

func forest_floor(location: Vector3) -> Vector3:
	return location

# Asks for woodland around the circuit (woodland.gd), planted once the rest of the scenery is
# built so that no tree stands on it. count is the circuit's tree count of old, which now sets
# how much of the ground is wooded.
func build_forest(rng: RandomNumberGenerator, count: int) -> void:
	forest_rng = rng
	forest_count = count

# Whether a tree may stand at this ground point; a circuit leaves out water and buildings.
func tree_allowed(_location: Vector3) -> bool:
	return true

# Campsites and car parks in ground metres (dressing.gd camps_and_parks()), kept clear of trees.
var camp_outlines: Array[PackedVector2Array] = []
func in_camps(at: Vector2) -> bool:
	for outline: PackedVector2Array in camp_outlines:
		if Geometry2D.is_point_in_polygon(at,outline): return true
	return false

# How likely a tree and a bush are at a ground point, as Vector2(tree, bush), for a circuit that
# maps its woods; woodland.gd then plants by the map instead of its noise clumps. NO_TREE_MAP, the
# default, says the circuit has no map.
const NO_TREE_MAP := Vector2(-1.0,-1.0)
func mapped_tree_chance(_at: Vector2) -> Vector2:
	return NO_TREE_MAP

# Ground where a circuit without a tree map knows its woods are thicker than the noise clumps
# give, as [Rect2 in ground metres, chance of a tree at each woodland spot]. woodland.gd plants
# there too, with the same trees, so no new draw batches are made. The chance fades over the
# outer THICK_EDGE metres of each area.
var thick_woods: Array = []
const THICK_EDGE := 30.0

# Whether a town block (town.gd) may stand at this ground point; a circuit keeps its town to the
# side where the real town lies.
func town_allowed(_location: Vector3) -> bool:
	return true

func tree_excluded(s: float,side: float) -> bool:
	return in_landmark_zone(s,side)

func build_start_bridge(caption: String) -> void:
	var s := 63.0
	if pavement_profile!=null: pavement_profile.spans.append(Vector2(s,3.0))
	var ink := Color("#1f3b3a")
	var steel := metal_material(Color("#5d6770"),0.58,0.44)
	var trim := Color("#e6af51")
	for side in [-1.0,1.0]:
		# Concrete crash plinths at tower feet.
		block(Vector3(1.15,0.95,1.45),road(s,side*9.9)+Vector3.UP*0.475,Color("#c4c2ac"))
		# Twin open-truss vertical steel chords + cross braces per side.
		for dz: float in [-0.42,0.42]:
			var leg := block(Vector3(0.24,6.2,0.24),road(s,side*9.9)+Vector3(0,3.1,dz),Color("#5d6770"))
			leg.material_override = steel
		for y: float in [1.8,3.4,5.0]:
			var tie := block(Vector3(0.20,0.14,0.86),road(s,side*9.9)+Vector3(0,y,0),Color("#5d6770"))
			tie.material_override = steel
	# Open-truss overhead chords and diagonal webbing above the fascia.
	var top_chord := block(Vector3(20.6,0.22,1.05),road(s)+Vector3.UP*6.72,Color("#5d6770"))
	top_chord.material_override = steel
	var bot_chord := block(Vector3(20.6,0.20,1.05),road(s)+Vector3.UP*5.32,Color("#5d6770"))
	bot_chord.material_override = steel
	for k in range(-4,5):
		var strut := block(Vector3(0.14,1.35,0.14),road(s,k*2.1)+Vector3(0,6.02,-0.45),Color("#5d6770"))
		strut.material_override = steel
	# Main circuit sponsor fascia beam + gold lower trim.
	block(Vector3(20.2,1.18,0.86),road(s)+Vector3.UP*6.02,ink)
	block(Vector3(20.4,0.12,0.96),road(s)+Vector3.UP*5.42,trim)
	var title := Label3D.new()
	title.text = caption
	title.font_size = 60
	title.pixel_size = 0.0105
	title.outline_size = 0
	title.modulate = Color("#fff4d3")
	title.position = road(s)+Vector3(0,6.05,0.48)
	add_child(title)
	# Suspended FIA 5-pod start-light bar hanging under the gantry, facing the grid.
	var bar := block(Vector3(6.6,0.18,0.22),road(s)+Vector3.UP*5.18-direction(s)*0.55,Color("#24292e"))
	bar.material_override = steel
	lamp_dark.albedo_color = Color("#2e1817")
	lamp_lit.albedo_color = Color("#ff3b2f")
	lamp_lit.emission_enabled = true
	lamp_lit.emission = Color("#ff2a1c")
	lamp_lit.emission_energy_multiplier = 2.6
	var ahead := direction(s)
	for k in range(5):
		var pod_pos := road(s,(k-2)*1.25)+Vector3.UP*4.68-ahead*0.55
		var hood := block(Vector3(0.92,0.94,0.34),pod_pos+ahead*0.04,Color("#191d21"))
		hood.rotation.y = atan2(-ahead.x,-ahead.z)
		hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := block(Vector3(0.74,0.74,0.26),pod_pos,Color.BLACK)
		lamp.rotation.y = atan2(-ahead.x,-ahead.z)
		lamp.material_override = lamp_dark
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		start_lamps.append(lamp)

func set_ultra_scenery(on: bool) -> void:
	ultra_extras.visible = on
	for mat: ShaderMaterial in pavement_materials.values()+ground_materials.values()+barrier_materials.values()+[tree_material,board_material]:
		mat.set_shader_parameter("ultra_detail",on)

# Updates all FIA LED marshal light panels on the circuit in one material write.
# mode: 0 green, 1 local yellow hazard, 2 safety car, 3 virtual safety car, 4 red flag. Under
# mode 1 only the panels inside a zone flash yellow: each zone is its first station and its
# length, in metres, and at most PANEL_ZONES are shown.
const PANEL_ZONES := 8
func update_flag_panels(mode: int, clock: float, zones := PackedVector2Array()) -> void:
	var blink := mode==0 or fmod(clock*3.2,1.0)<0.55
	if mode==_last_flag_mode and blink==_last_flag_blink and night==_last_flag_night and zones==_last_flag_zones: return
	_last_flag_mode = mode
	_last_flag_blink = blink
	_last_flag_night = night
	_last_flag_zones = zones
	var flashing := (3.2 if night else 2.2) if blink else 0.35
	var col := Color("#18c852")
	match mode:
		2: col = Color("#ff9a14")
		3: col = Color("#ffe64d") if blink else Color("#f4f6f8")
		4: col = Color("#ff1a12")
	flag_panel_material.set_shader_parameter("lap_color",col)
	flag_panel_material.set_shader_parameter("lap_energy",flashing if mode>1 else (1.4 if night else 0.9))
	flag_panel_material.set_shader_parameter("zone_energy",flashing)
	var count := mini(zones.size(),PANEL_ZONES) if mode==1 else 0
	flag_panel_material.set_shader_parameter("zone_count",count)
	if count==0: return
	var shares := PackedVector2Array()
	shares.resize(PANEL_ZONES)
	for i in range(count): shares[i] = Vector2(fposmod(zones[i].x,length_m),zones[i].y)/length_m
	flag_panel_material.set_shader_parameter("zones",shares)

# Floodlight masts appear only at night. They are built the first time night is asked for, and
# hidden by day, so a day session costs nothing. The race lights the scene; the masts show where
# the light comes from.
func set_night(value: bool) -> void:
	night = value
	for m: StandardMaterial3D in night_materials.values(): m.emission_enabled = value
	for m: ShaderMaterial in pavement_materials.values()+ground_materials.values()+barrier_materials.values()+[tree_material]: m.set_shader_parameter("night",value)
	for m: ShaderMaterial in water_materials: m.set_shader_parameter("night",value)
	if value and floodlights==null: build_floodlights()
	if floodlights!=null: floodlights.visible = value
	if not value: hide_wet_lights()

func hide_wet_lights() -> void:
	_lit_heads = -1
	_mast_view = Vector3.INF
	for light in wet_lights: light.hide()
	for mat: ShaderMaterial in pavement_materials.values(): mat.set_shader_parameter("lit_heads",0)
	last_light_view = Vector3.INF

# Updates dynamic local lights near the camera (floodlights in wet/night races, tunnel lights on Monaco).
func update_lights(view: Vector3) -> void:
	update_wet_lights(view)

# The two Ultra lights and four wet reflections share a search when both update.
func nearest_heads(view: Vector3) -> Array[Vector3]:
	if view==_mast_view: return _nearest_heads
	_mast_view = view
	_nearest_heads.clear()
	for head in nearby_masts(view):
		var d := head.distance_squared_to(view)
		if d>=120.0*120.0: continue
		var at := _nearest_heads.size()
		while at>0 and d<_mast_distances[at-1]: at -= 1
		if at==4: continue
		if _nearest_heads.size()<4: _nearest_heads.append(head)
		for j in range(_nearest_heads.size()-1,at,-1):
			_nearest_heads[j] = _nearest_heads[j-1]
			_mast_distances[j] = _mast_distances[j-1]
		_nearest_heads[at] = head
		_mast_distances[at] = d
	return _nearest_heads

# Reuse four lamps near the camera so a full lap of masts fits the compatibility renderer.
func update_wet_lights(view: Vector3) -> void:
	if not wet or floodlights==null or not floodlights.visible or mast_heads.is_empty(): return
	if view.distance_squared_to(last_light_view)<36.0: return
	last_light_view = view
	var nearby := nearest_heads(view)
	var count := 0
	while count<nearby.size() and _mast_distances[count]<100.0*100.0: count += 1
	if count==_lit_heads:
		var same := true
		for i in range(count):
			if wet_lights[i].position!=nearby[i]: same = false
		if same: return
	_lit_heads = count
	var heads := PackedVector3Array(nearby)
	heads.resize(4)
	for mat: ShaderMaterial in pavement_materials.values():
		mat.set_shader_parameter("lit_heads",count)
		mat.set_shader_parameter("nearby_heads",heads)
	while wet_lights.size()<count:
		var light := OmniLight3D.new()
		light.light_color = illumination.tint if illumination!=null else Color("#fff1cf")
		light.light_energy = 1.25
		# Taller masts reach as far down to the road.
		light.omni_range = 43.0*mast_height/MAST_HEIGHT
		light.omni_attenuation = 0.65
		add_child(light)
		wet_lights.append(light)
	for i in range(wet_lights.size()):
		wet_lights[i].visible = i<count
		if i<count: wet_lights[i].position = nearby[i]

const MAST_SPACING := 46.0
const MAST_LANE := 23.0
const MAST_HEIGHT := 13.0
# How tall a circuit's floodlight masts stand, in metres.
var mast_height := MAST_HEIGHT
# Whether a floodlight mast may stand at base, on ground the circuit has not built on.
func mast_allowed(_base: Vector3) -> bool:
	return true

# Where a circuit maps its floodlight masts, as Vector2(station, lane) with lane negative on the
# driver's left. Empty, the default, puts one every MAST_SPACING metres on alternating sides.
func mast_sites() -> Array:
	return []

func build_floodlights() -> void:
	_mast_view = Vector3.INF
	const CHUNK := 250.0
	floodlights = Node3D.new()
	floodlights.name = "Floodlights"
	add_child(floodlights)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var steel_chunks := {}
	var lamp_chunks := {}
	var pit_span := Vector2(LINE+pit_from-30.0,LINE+pit_to+30.0)
	var masts := 0
	var sites := mast_sites()
	var mapped := not sites.is_empty()
	if not mapped:
		for k in range(floori(length_m/MAST_SPACING)):
			var s := 11.0+k*MAST_SPACING
			# Masts alternate sides and keep clear of the pit straight, its garages and stands.
			if fposmod(s-pit_span.x,length_m)<pit_span.y-pit_span.x: continue
			sites.append(Vector2(s,(-1.0 if k%2==0 else 1.0)*MAST_LANE))
	for site: Vector2 in sites:
		var s := site.x
		var side := signf(site.y)
		var base := forest_floor(road(s,site.y))
		# Where the road doubles back, a mast must not stand on another stretch of it.
		if not clear_of_road(base,half_width+7.0) or not mast_allowed(base): continue
		if mapped and in_pits(base,4.0): continue
		var key := Vector2i(floori(base.x/CHUNK),floori(base.z/CHUNK))
		if not steel_chunks.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			steel_chunks[key] = st
			var lt := SurfaceTool.new()
			lt.begin(Mesh.PRIMITIVE_TRIANGLES)
			lamp_chunks[key] = lt
		var steel: SurfaceTool = steel_chunks[key]
		var lamps: SurfaceTool = lamp_chunks[key]
		var ahead := direction(s)
		var facing := Basis.looking_at(Vector3(ahead.x,0,ahead.z).normalized(),Vector3.UP)
		var toward_road := facing.x*-side
		var top := base+Vector3.UP*mast_height
		steel.append_from(box,0,Transform3D(facing*Basis.from_scale(Vector3(0.45,mast_height,0.45)),base+Vector3.UP*mast_height*0.5))
		steel.append_from(box,0,Transform3D(facing*Basis.from_scale(Vector3(3.2,0.3,0.3)),top+toward_road*1.4))
		var head := top+toward_road*2.4-Vector3.UP*0.5
		mast_heads.append(head)
		# Include adjacent cells so every lamp within 120 m remains a candidate, in placement order.
		var cell := Vector2i(floori(head.x/MAST_CELL),floori(head.z/MAST_CELL))
		for dx in range(-1,2):
			for dz in range(-1,2):
				var lamp_cell := cell+Vector2i(dx,dz)
				if not _mast_cells.has(lamp_cell):
					var bucket: Array[Vector3] = []
					_mast_cells[lamp_cell] = bucket
				_mast_cells[lamp_cell].append(head)
		if illumination!=null: illumination.fixtures.append(site)
		lamps.append_from(box,0,Transform3D(facing*Basis.from_scale(Vector3(1.2,0.7,3.4)),head))
		masts += 1
	floodlight_count = masts
	if illumination!=null: illumination.bake_lamps(self)
	if masts==0: return
	var steel_mat := material(Color("#5f6668"))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = illumination.tint if illumination!=null else Color("#fff4d8")
	for key: Vector2i in steel_chunks:
		var steel: SurfaceTool = steel_chunks[key]
		var frame := MeshInstance3D.new()
		steel.set_material(steel_mat)
		steel.index()
		frame.mesh = steel.commit()
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floodlights.add_child(frame)
		var lamps: SurfaceTool = lamp_chunks[key]
		var heads := MeshInstance3D.new()
		lamps.set_material(glow)
		lamps.index()
		heads.mesh = lamps.commit()
		heads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floodlights.add_child(heads)
	# A soft glow round each lamp, facing the camera.
	var quad := QuadMesh.new()
	var halo := ShaderMaterial.new()
	halo.shader = HALO_SHADER
	if illumination!=null:
		halo.set_shader_parameter("glow_color",illumination.tint)
		halo.set_shader_parameter("strength",0.44+65.0*CircuitLight.mood(circuit_id).mist)
	quad.material = halo
	var glows := MultiMesh.new()
	glows.transform_format = MultiMesh.TRANSFORM_3D
	glows.mesh = quad
	glows.instance_count = mast_heads.size()
	for i in range(mast_heads.size()):
		glows.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*9.0),mast_heads[i]))
	var halos := MultiMeshInstance3D.new()
	halos.name = "Halos"
	halos.multimesh = glows
	halos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floodlights.add_child(halos)

func set_start_lights(count: int) -> void:
	if count==lit_start_lamps: return
	lit_start_lamps = count
	for k in range(start_lamps.size()):
		var look := lamp_lit if k<count else lamp_dark
		if start_lamps[k].material_override!=look: start_lamps[k].material_override = look

# Pre-baked per-step lookup tables to avoid repeated track queries per car per tick.
var _lut_n := 0
var _lut_inv_step := 1.0/STEP
var _lut_curb_left := PackedByteArray()
var _lut_curb_right := PackedByteArray()
var _lut_runoff_paved := PackedByteArray()
var _lut_turn150 := PackedFloat32Array()
var _lut_path_turn := PackedFloat32Array()

func pack_native_track() -> Array:
	var n_pts := centres.size()
	var n_lift := pavement_profile.lift.size() if (profile_edges!=null and pavement_profile!=null) else 0
	var n_slopes := profile_edges.slopes.size() if profile_edges!=null else 0
	var n_crown := profile_edges.crown.size() if profile_edges!=null else 0
	var n_banks := banks.size()
	var n_line := line.size()
	var n_edges := profile_edges.edges.size() if profile_edges!=null else 0
	var n_folds := profile_edges.folds.size() if profile_edges!=null else 0
	var hdr := PackedFloat64Array([length_m,STEP,bank_reach,n_pts,n_lift,n_slopes,n_crown,n_banks,n_line,n_edges,n_folds,line_limit,LINE_MARGIN])
	var data := PackedFloat32Array()
	data.append_array(centres.to_byte_array().to_float32_array())
	data.append_array(headings)
	if n_lift>0: data.append_array(pavement_profile.lift)
	if n_slopes>0: data.append_array(profile_edges.slopes)
	if n_crown>0: data.append_array(profile_edges.crown)
	if n_banks>0: data.append_array(banks)
	data.append_array(line)
	if n_edges>0: data.append_array(profile_edges.edges.to_byte_array().to_float32_array())
	if n_folds>0: data.append_array(profile_edges.folds.to_byte_array().to_float32_array())
	return [hdr,data]

func bake_lut() -> void:
	_lut_n = maxi(centres.size()-1,0)
	if _lut_n==0: return
	_lut_curb_left.resize(_lut_n)
	_lut_curb_right.resize(_lut_n)
	_lut_runoff_paved.resize(_lut_n)
	_lut_turn150.resize(_lut_n)
	_lut_path_turn.resize(_lut_n)
	for i in range(_lut_n):
		var s := i*STEP
		_lut_curb_left[i] = 1 if curb_at(s,-1.0) else 0
		_lut_curb_right[i] = 1 if curb_at(s,1.0) else 0
		_lut_runoff_paved[i] = 1 if runoff_paved_at(s) else 0
		_lut_turn150[i] = turn_ahead(s,150.0)
		_lut_path_turn[i] = maxf(absf(turn_ahead(s,20.0)),absf(turn_ahead(s+20.0,20.0)))

# Collect all layer-1 static collider geometry in world space for the native ground raycaster.
func collect_ground_geometry() -> Array:
	var tris := PackedFloat32Array()
	var boxes := PackedFloat32Array()
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not node is StaticBody3D: continue
		var body := node as StaticBody3D
		if (body.collision_layer&1)==0: continue
		for child in body.get_children():
			if not child is CollisionShape3D: continue
			var col := child as CollisionShape3D
			if col.disabled or col.shape==null: continue
			var xf := col.global_transform
			if col.shape is ConcavePolygonShape3D:
				var faces: PackedVector3Array = (col.shape as ConcavePolygonShape3D).get_faces()
				if xf==Transform3D.IDENTITY:
					var bytes := faces.to_byte_array()
					if bytes.size()==faces.size()*12:
						tris.append_array(bytes.to_float32_array())
						continue
				var start := tris.size()
				tris.resize(start+faces.size()*3)
				var k := start
				for v in faces:
					var w := xf*v
					tris[k] = w.x
					tris[k+1] = w.y
					tris[k+2] = w.z
					k += 3
			elif col.shape is BoxShape3D:
				var half := (col.shape as BoxShape3D).size*0.5
				var b := xf.basis
				if is_zero_approx(b.x.y) and is_zero_approx(b.x.z) and is_zero_approx(b.y.x) and is_zero_approx(b.y.z) and is_zero_approx(b.z.x) and is_zero_approx(b.z.y):
					var ext := Vector3(absf(b.x.x)*half.x,absf(b.y.y)*half.y,absf(b.z.z)*half.z)
					var c := xf.origin
					var start := boxes.size()
					boxes.resize(start+6)
					boxes[start] = c.x-ext.x
					boxes[start+1] = c.y-ext.y
					boxes[start+2] = c.z-ext.z
					boxes[start+3] = c.x+ext.x
					boxes[start+4] = c.y+ext.y
					boxes[start+5] = c.z+ext.z
				else:
					var bm := BoxMesh.new()
					bm.size = (col.shape as BoxShape3D).size
					var faces: PackedVector3Array = bm.get_faces()
					var start := tris.size()
					tris.resize(start+faces.size()*3)
					var k := start
					for v in faces:
						var w := xf*v
						tris[k] = w.x
						tris[k+1] = w.y
						tris[k+2] = w.z
						k += 3
			elif col.shape is ConvexPolygonShape3D:
				var dbg := (col.shape as ConvexPolygonShape3D).get_debug_mesh()
				if dbg==null: continue
				var faces: PackedVector3Array = dbg.get_faces()
				var start := tris.size()
				tris.resize(start+faces.size()*3)
				var k := start
				for v in faces:
					var w := xf*v
					tris[k] = w.x
					tris[k+1] = w.y
					tris[k+2] = w.z
					k += 3
	return [tris,boxes]
