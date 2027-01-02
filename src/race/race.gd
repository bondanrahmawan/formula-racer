extends Node3D

const Track := preload("res://src/tracks/track.gd")
const CourseOutlines := preload("res://src/data/course_outlines.gd")
# Keep the owners of circuit-specific static caches loaded with the race.
# In Godot 4.7.2, unloading them between circuit changes can leave the
# scripts and their shared render resources alive at engine shutdown.
const CIRCUIT_CACHES := [
	preload("res://src/tracks/monaco_gardens.gd"),
	preload("res://src/tracks/silverstone_fans.gd"),
	preload("res://src/tracks/terrace_batch.gd"),
]
const COURSE_PATHS := {
	"monza":"res://src/tracks/monza.gd",
	"spa":"res://src/tracks/spa.gd",
	"suzuka":"res://src/tracks/suzuka.gd",
	"imola":"res://src/tracks/imola.gd",
	"interlagos":"res://src/tracks/interlagos.gd",
	"silverstone":"res://src/tracks/silverstone.gd",
	"monaco":"res://src/tracks/monaco.gd",
	"zandvoort":"res://src/tracks/zandvoort.gd",
	"mexico":"res://src/tracks/mexico.gd",
	"bahrain":"res://src/tracks/bahrain.gd",
	"jeddah":"res://src/tracks/jeddah.gd",
	"spielberg":"res://src/tracks/spielberg.gd",
	"austin":"res://src/tracks/austin.gd",
	"hungaroring":"res://src/tracks/hungaroring.gd",
	"barcelona":"res://src/tracks/barcelona.gd",
	"montreal":"res://src/tracks/montreal.gd",
	"melbourne":"res://src/tracks/melbourne.gd",
	"las_vegas":"res://src/tracks/las_vegas.gd",
	"baku":"res://src/tracks/baku.gd",
	"singapore":"res://src/tracks/singapore.gd",
	"abu_dhabi":"res://src/tracks/abu_dhabi.gd",
	"shanghai":"res://src/tracks/shanghai.gd",
	"portimao":"res://src/tracks/portimao.gd",
	"sepang":"res://src/tracks/sepang.gd",
	"miami":"res://src/tracks/miami.gd",
}
const Car := preload("res://src/car/car.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const Display := preload("res://src/race/race_display.gd")
const Effects := preload("res://src/race/driving_effects.gd")
const Teams := preload("res://src/data/team_grid.gd")
var track: Track
const Evolution := preload("res://src/tracks/track_evolution.gd")
var surface_map: Evolution
var team_ids := []
# The driver in each car, by number (Teams.driver_ids()); the player takes the place of car 0's.
var driver_ids := []
var car_pool: Array[Car] = []
var sounds := {}
var cars: Array[Car] = []
var _wake_positions := PackedVector3Array()
var _wake_stations := PackedFloat32Array()
var _wake_forward := PackedVector3Array()
var _wake_left := PackedVector3Array()
var _wake_velocity := PackedVector3Array()
# Keep AI distances in double precision. Wake calculations use the
# original single precision positions for aerodynamic forces.
var _traffic_stations := PackedFloat64Array()
var _traffic_gaps := PackedFloat64Array()
# The interpolation coordinate is shared by every driver sampling this car's station.
var _traffic_line_t := PackedFloat64Array()
const Traffic := Car.WheelLayout.Traffic
const Scan := Car.WheelLayout.Scan
var _traffic := PackedFloat64Array()
var _scan_buf := PackedFloat64Array()
var _has_native_plan := false
var _has_plan_slot := false
var _has_project_slot := false
var _grid_slot := [null]
var _has_grid_slot := false
var _batched_traffic := false
var _scan_ready := false
var native_scan := true
var _has_native_project := false
var _has_native_traffic := false
var _has_native_scan := false
var _is_headless := DisplayServer.get_name()=="headless"
const GridProjection := Car.WheelLayout.GridProjection
const WheelRays := Car.WheelLayout.WheelRays
const TrackFrame := Car.WheelLayout.TrackFrame
var _projection := PackedFloat64Array()
var _wheel_rays := PackedFloat64Array()
var _frames_buf := PackedFloat64Array()
var _has_native_frames := false
var _track_frames_ready := false
var _has_native_plans := false
var _plans_ready := false
var _plan_count := 0
var _last_framed := false
var _has_native_ground := false
var _ground_ready := false
var native_ground := true
var _empty_f64 := PackedFloat64Array()
var camera := Camera3D.new()
var events := preload("res://src/race/trackside_events.gd").new()
const RaceControl := preload("res://src/race/race_control.gd")
var control := RaceControl.new()
var finish_reveal := -1.0
var finish_crowd: AudioStreamPlayer3D
var hud := Display.new()
const CURSOR_IDLE_SECONDS := 3.0
var mouse_idle := 0.0
var cursor_hidden := false
const Radio := preload("res://src/race/race_engineer.gd")
var radio := Radio.new()
var countdown := 3.0
var elapsed := 0.0
var finished := false
var results := {}
var _local_order: Array[int] = []
var _classification_group := PackedInt32Array()
var _classification_value := PackedFloat64Array()
var player_race_start := {}
var input_steer := 0.0
# The throttle and brake from the controller, measured from where each trigger rests (pedals.gd).
const Pedals := preload("res://src/race/pedals.gd")
var pedals := Pedals.new()
var camera_direction := Vector3.FORWARD
var frozen_result := 0
var effects := Effects.new()
# Compiles what the race will draw before the start (shader_warmup.gd).
var warmup := preload("res://src/race/shader_warmup.gd").new()
var sun := DirectionalLight3D.new()
# Ultra-only local dynamic lights for night circuits: two nearest floodlight pools and rear car glow.
var night_pools: Array[OmniLight3D] = []
var tail_glow: OmniLight3D
# Controller vibration in use: weak (high-frequency) and strong (low-frequency) motor, 0 to 1.
var rumble := Vector2.ZERO
var rumble_sent := Vector2.ZERO
var rumble_age := 0
const DrivingView := preload("res://src/race/driving_view.gd")
const GRID_SHOT := 1.65
var grid_intro := 0.0
var bay := preload("res://src/race/showroom_bay.gd").new()
# The podium plays in the bay once a race's results are final. Headless runs (the tests) leave
# it out unless a test turns it on.
var podium := preload("res://src/race/podium.gd").new()
var podium_on := DisplayServer.get_name()!="headless"
# After the last round's podium the season's top three take it for the championship finale.
var finale_due := false

const Profile := preload("res://src/data/driver_profile.gd")
const Menu := preload("res://src/race/race_menu.gd")
const WallClock := preload("res://src/race/wall_clock.gd")
var wall_clock := WallClock.new()
const Timing := preload("res://src/race/lap_timing.gd")
const DriverOfTheDay := preload("res://src/race/driver_of_the_day.gd")
# Quick Race length, set from Settings when a race starts.
var race_laps := 3
# Qualifying: drivers by grid position from pole, and each driver's time (0 means no time).
var grid_order: Array[int] = []
var race_grid_positions: Array[int] = []
var driver_of_the_day_finalized := false
var qualifying_times := {}
var qualifying_rng := RandomNumberGenerator.new()
# A clean rival lap takes this much longer than the planned lap; measured on all four circuits.
const RIVAL_LAP_FACTOR := 1.03
# Race condition: fuel burnt and tyre wear per lap at racing speed, whatever the circuit's
# length, so that longer races end on heavier-worn tyres and start heavier.
const FUEL_PER_LAP_KG := 6.0
# Race fuel: the circuit's estimate comes from a clean flying lap, so every car starts with
# FUEL_MARGIN of it a lap and FUEL_SPARE_LAPS more, enough for a lap in traffic or off the line.
const FUEL_MARGIN := 1.05
const FUEL_SPARE_LAPS := 0.5
# The HUD warns once FUEL_WARN_AFTER metres of the race have shown the car's burn rate.
const FUEL_WARN_AFTER := 1000.0
# Every car runs the 2026 hybrid power unit and active aero (car.gd set_hybrid, set_active_aero),
# and the rivals plan with the hybrid planning car (track.gd set_hybrid_plan). Set at each session
# start from the Power unit race option (the host's, online), or always when the RACER_HYBRID
# environment variable is 1 (to run the test suite on hybrid cars).
var hybrid_cars := false
var hybrid_forced := OS.get_environment("RACER_HYBRID")=="1"
var aero_zones_wet_disabled := false
# The player's Manual Override offer: the station where the straight it was offered for ends, or
# -1 with none. The player uses it with the Override control.
var override_offer := -1.0
# Manual Override: a car within OVERRIDE_GAP seconds of the car ahead at a detection point has
# it for the straight after. Not before lap OVERRIDE_FROM_LAP, nor until the leader has done
# OVERRIDE_AFTER_RESTART laps after a safety car or VSC, nor under flags.
const OVERRIDE_GAP := 1.0
const OVERRIDE_FROM_LAP := 3
const OVERRIDE_AFTER_RESTART := 2
const Tyres := preload("res://src/car/tyres.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const WEAR_PER_LAP := 0.26
# Seconds stationary in the box while four new tyres go on, give or take PIT_SPREAD at each stop.
# For each race every crew also draws how good its day is (CREW_DAY) and every driver how well
# they stop on their marks (DRIVER_MARKS), both in seconds added to every stop.
const PIT_SERVICE := 2.6
const PIT_SPREAD := Vector2(-0.25,0.25)
const CREW_DAY := Vector2(-0.15,0.5)
const DRIVER_MARKS := Vector2(-0.05,0.1)
# Some stops are slow: one wheel takes SLOW_STOP extra seconds. How often depends on the crew's
# day. About one stop in 70 has a wheel nut stuck for STUCK_NUT seconds, whichever the crew.
const SLOW_STOP_CHANCE := Vector2(0.05,0.2)
const SLOW_STOP := Vector2(1.0,3.5)
const STUCK_NUT_CHANCE := 1.0/70.0
const STUCK_NUT := Vector2(8.0,20.0)
# A car stays in its box until no car coming down the pit lane would reach it within this many
# seconds.
const RELEASE_GAP := 2.0
# In the pit lane a car keeps this much room beside another car, in metres, and stops PIT_GAP
# metres centre to centre behind one, braking at up to PIT_FOLLOW_BRAKE m/s² for cars up to
# PIT_FOLLOW metres ahead. A car whose team-mate is at their box waits PIT_QUEUE metres short of
# it in the fast lane.
const PIT_ROOM := 0.5
const PIT_GAP := 9.0
const PIT_FOLLOW_BRAKE := 6.0
# Time for the proportional brake input to settle as the speed target levels off.
const PIT_BRAKE_LEAD := 0.25
# Share of its speed a car gives up on the way into the pits on a fully wet road.
const PIT_WET_MARGIN := 0.18
const PIT_FOLLOW := 60.0
const PIT_QUEUE := 6.2
const PIT_YIELD := 2.5
# Two cars side by side in the pit lane pass each other with at least this many metres between
# their nearest corners.
const PIT_CLEAR := 0.3
# Metres before a one-car-wide stretch of the pit lane where a car waits to join the fast lane.
const PIT_MERGE_ROOM := 10.0
# Up to where the pit wall starts, a pitting car goes round a stopped car at PIT_ROUND m/s.
const PIT_ROUND := 9.0
# Seconds a car making a stop may be unable to move before it is put straight.
const PIT_STUCK := 4.0
var pit_clear := PackedFloat32Array()
# A car turning into its box may run up to PIT_OVERRUN metres past its mark to get straight,
# within PIT_STRAIGHT radians of the lane.
const PIT_OVERRUN := 3.0
const PIT_STRAIGHT := 0.1745
var pit_near := PackedInt32Array()
# A stop also fits a new nose and front wing when the old one has this much damage or more,
# which adds WING_CHANGE seconds at the box.
const WING_CHANGE := 7.0
const WING_CHANGE_FROM := 0.1
# What a retired car's damage is called in the results.
const RETIRE_REASONS := Timing.RETIRE_REASONS
# Cars also break down at random in a race, the player's at the same odds as any other. At the
# start of every lap each car has FAULT_CHANCE of a fault somewhere on that lap, times its
# reliability for the race: its team and the car itself each draw a factor for the race, from 1
# over FAULT_SPREAD up to FAULT_SPREAD, so together they run from half to double.
enum Fault {ENGINE,COOLING,ERS,BRAKES}
const FAULT_CHANCE := 0.004
const FAULT_SPREAD := sqrt(2.0)
# How often each fault comes up. Only the engine ends the race at once; the others leave the car
# with a leaking cooling system, no electric power, or worn brakes.
const FAULT_SHARES := [0.3,0.25,0.25,0.2]
const FAULT_LEAK := Vector2(0.5,0.9)
const FAULT_BRAKES := Vector2(0.45,0.7)
# A car stopped this many seconds with two wheels in a gravel trap is stuck there.
const BEACHED_AFTER := 3.0
# A rival plans a stop when its tyres would pass this wear before the flag, plus its own margin.
const PIT_PLAN_WEAR := 0.72
const PIT_MARGIN := [0.0,0.06,-0.04,0.10,0.0,-0.06]
# Pit stops per car: phase 0 racing, 1 heading to the box, 2 stopped for tyres, 3 leaving.
# A booking stays active until the driver enters or cancels.
const PIT_THROUGH := 4
var next_compound := PackedInt32Array()
var pit_phase := PackedInt32Array()
var remote_pitting: Dictionary = {}
var pit_called: Array[bool] = []
const PIT_ENTRY_TRIGGER := -160.0
var pit_timer := PackedFloat32Array()
# Each car's stop length in seconds, with the wing change when one is due.
var pit_total := PackedFloat32Array()
# How far this stop's work runs over or under PIT_SERVICE, the slow wheel's share of it and
# which wheel that is, and whether the stop fits a new wing.
var pit_extra := PackedFloat32Array()
var pit_delay := PackedFloat32Array()
var pit_slow_wheel := PackedInt32Array()
var pit_wing := PackedByteArray()
# Drawn for each race: the seconds each car's crew and driver add to its stops, and its chance
# of a slow one.
var pit_day := PackedFloat32Array()
var pit_slow_chance := PackedFloat32Array()
# Each car's chance of a fault on a lap, drawn for each race, and where on this lap one comes:
# metres on the car's own count (Car.s), or INF.
var fault_chance := PackedFloat32Array()
var fault_at := PackedFloat32Array()
var fault_rng := RandomNumberGenerator.new()
# Tests can switch the random faults off, or force one kind.
var random_faults := true
var forced_fault := -1
# Which cars are called in to retire, and each car's engine heat at the last lap's decision.
var pit_retire := PackedByteArray()
var called_heat := PackedFloat32Array()
var pit_rng := RandomNumberGenerator.new()
# Each car's pit box, counted from the first box at the pit entry (Profile.box_teams()).
var pit_slot := PackedInt32Array()
var _bay_states := PackedInt32Array()
var tyre_metres := PackedFloat32Array()
# Penalties: seconds added to the race time, and how many times off the track earn the first.
const PENALTY_SECONDS := 5.0
const STRIKES_BEFORE_PENALTY := 3
# Championship: a round is in progress, which round it is, and whether its points are counted.
var championship := false
var current_round := 0
var awarded := false
var menu_confirmation := {}
# Restarting, and returning to the track while driving on it, take a held control: one press
# only says so. After a hold acts, the control must be released before it can act again.
const HOLD_SECONDS := 0.8
const HOLD_HINT_SECONDS := 1.5
# Slower than this, in m/s, a press alone returns the car to the track.
const RECOVER_AT_ONCE_BELOW := 5.0
var hold_action := ""
var hold_time := 0.0
var hold_spent := false
var hold_hint := ""
var hold_hint_left := 0.0
var judged := {}
# Weather for the current session; "Random" rain comes up this often. wet is whether rain is
# falling now; session_wet whether it fell at the start, which the speed plans are made for.
var wet := false
var session_wet := false
# Water on the road, 0 dry to 1 standing water: away from the rubbered line and on it. Rain
# soaks the road in RAIN_SOAK seconds; once it stops the line dries in DRY_LINE seconds and the
# rest of the road in DRY_OFF_LINE. With Weather on "Changing", a race may see the rain start
# or stop once, CHANGE_CHANCE of the time, between these shares of its expected length.
var wetness := 0.0
var line_wetness := 0.0
var rain_change_at := -1.0
const SKY_CHANGE_SECONDS := 12.0
var sky_wetness := 0.0
var sky_update_time := 0.0
const RAIN_SOAK := 60.0
const DRY_LINE := 120.0
const DRY_OFF_LINE := 300.0
const CHANGE_CHANCE := 0.6
const CHANGE_FROM := 0.15
const CHANGE_TO := 0.6
# In sunshine a dry road is this much warmer than the air, in °C.
const ROAD_SUN := 8.0
# Race starts follow a formation lap: tyres are this far below the middle of their window.
const FORMATION_BELOW := 15.0
# A rival changes to the tyre that suits the road once the water is past the switch point by
# this margin, plus its own share of TYRE_CALL_SPREAD.
const TYRE_CALL_MARGIN := 0.05
const TYRE_CALL_SPREAD := 0.08
# Night for the current circuit, from Time of day: Circuit runs real night races at night.
var night := false
const RAIN_CHANCE := 0.35
# Air for the current session, rolled with the weather: degrees from the circuit's usual
# temperature (up to AIR_SPREAD_C either way, RAIN_COOLING lower in the rain) and the wind in m/s,
# pointing the way the air moves, up to MOST_WIND from any direction. air_report describes it
# on the banner while the start lights count down.
const AIR_SPREAD_C := 4.0
const RAIN_COOLING := 3.0
const MOST_WIND := 5.0
var session_air_offset := 0.0
var session_wind := Vector3.ZERO
var air_report := ""
var env: Environment
var air: ShaderMaterial
# The camera moves on up to 70 m while a drop falls, and the drops stay where they fell.
var rain := Effects.emitter(1400,0.75,Vector3(100,30,100))
var rain_voice := AudioStreamPlayer.new()
# Rain is broadband hiss in the range the ear hears best, so it plays well below the engine
# loops: the motor stays on top even idling or coasting in the nose view.
const RAIN_LEVEL := 0.2
# Each driver's share of the planned speed; the player's entry is unused.
const PACE := [1.0,0.995,1.015,0.985,1.008,1.0]
# Rival skill levels: share of the car's measured grip and braking, and random pace change per lap.
const SKILL_GRIP := [0.72,0.82,0.90,0.95]
const SKILL_BRAKING := [0.66,0.76,0.84,0.90]
# How far off the best places a rival at each skill level deploys and clips: each stretch's value
# in its map is scaled by e^(noise × a fixed random number from -1 to 1), so weaker rivals spend
# energy where it buys less time and clip where it costs more.
const SKILL_ERS_NOISE := [1.2,0.8,0.45,0.2]
# A rival defends with Boost when another car is within DEFEND_GAP metres either way on a straight
# and its store holds more than DEFEND_STORE of the window. On the main straight it also attacks
# with Boost when a car is within ATTACK_GAP metres ahead and its store holds more than
# ATTACK_STORE.
const DEFEND_GAP := 6.0
const DEFEND_STORE := 0.3
const ATTACK_GAP := 30.0
const ATTACK_STORE := 0.3
const SKILL_WOBBLE := [0.025,0.015,0.008,0.004]
var rival_bias := PackedFloat32Array()
# Scratch for rival_input: metres from the rival being driven to each other car (gap_to), by index.
var ai_gaps := PackedFloat64Array()
# Only cars within 11 metres along the track can block a lane change.
var ai_beside: Array[Car] = []
# Cars that limit this rival's speed, kept in grid index order.
var ai_follow := PackedInt32Array()
# Following: seconds of gap kept at speed on top of the 7 m, and the braking in m/s² a rival
# assumes when working out whether it can still stop behind the car ahead.
const FOLLOW_TIME := 0.15
# Side by side in a slow bend the car behind yields: past this turning it drives YIELD_MARGIN m/s
# slower than the car beside it, though never below YIELD_SPEED, as a car that stops on a
# steep hairpin struggles to pull away again.
const YIELD_TURNING := 0.8
const YIELD_MARGIN := 1.5
const YIELD_SPEED := 9.0
# On a dry road rivals leave each other this extra room only below this speed in m/s, as in
# Monaco's hairpin. In faster bends they would brake for each other and block the road.
const HAIRPIN_SPEED := 20.0
# Braking (m/s²) a rival counts on to stay behind the car ahead: this plus FOLLOW_BRAKING_AERO ×
# speed², about a third of what the car can do at 340 km/h. More closes the gap later but adds
# collisions in a full field.
const FOLLOW_BRAKING := 9.0
const FOLLOW_BRAKING_AERO := 0.0012
# Where its plan is flat out a rival aims this many m/s above the plan's top speed, which keeps the
# throttle fully open. A car whose damage_pace() is FLAT_OUT_DAMAGE or less slows down instead.
const FLAT_OUT_MARGIN := 3.0
const FLAT_OUT_DAMAGE := 0.9
# How fast a rival's line crosses the road, in m/s sideways: from the first its own sideways moves
# in the same direction slow down, and at the second they stop.
const LINE_CROSSING := Vector2(2.0,5.0)
# A rival nurses an overheating engine: from LIFT_HEAT.x of engine heat it comes off the throttle
# before its braking points and coasts, LIFT_AHEAD.x metres before the slowing starts, up to
# LIFT_AHEAD.y metres at LIFT_HEAT.y. Once a lap, on the way to the pit entry, its team calls it
# in to retire when the heat is past RETIRE_HEAT.x and another lap adding as much as the last one
# would take it past RETIRE_HEAT.y.
const LIFT_HEAT := Vector2(0.25,0.6)
const LIFT_AHEAD := Vector2(60.0,300.0)
const RETIRE_HEAT := Vector2(0.5,0.95)
# Cars are 1.95 m wide, so a car less than FOLLOW_APART metres to the side of another's path
# is in its way; up to FOLLOW_APART_BENDS where the cars swing out through bends and chicanes.
const FOLLOW_APART := 2.3
const FOLLOW_APART_BENDS := 2.7
var lap_pace := PackedFloat32Array()
var pressure := PackedFloat32Array()
var rejoining := PackedByteArray()
var clear_time := PackedFloat32Array()

func traits_for(i: int) -> Vector4:
	return Teams.TRAITS[driver_ids[i]] if is_ai(i) else Vector4(0.5,0.5,0.5,0.5)

func pace_variation(i: int, rng: RandomNumberGenerator) -> float:
	var spread: float = SKILL_WOBBLE[int(profile.options.rival_skill)]*(1.5-traits_for(i).z)
	return 1.0+rng.randf_range(-spread,spread)

func reset_rival_focus(i: int) -> void:
	pressure[i] = 0.0
	rejoining[i] = 0
	clear_time[i] = 0.0

# Easy through Expert. Distances in metres, closing speeds in m/s, holds in seconds.
const PASS_RANGE := [20.0,28.0,32.0,36.0]
const PASS_GAIN := [1.8,0.3,0.2,0.1]
const DEFEND_RANGE := [0.0,12.0,16.0,18.0]
const DEFEND_HOLD := [0.0,0.65,0.95,1.2]
var defended := PackedInt32Array()
var defend_until := PackedFloat64Array()
var cover_lane := PackedFloat32Array()
var passing := PackedInt32Array()
var pass_side := PackedFloat32Array()
var pace_rng := RandomNumberGenerator.new()
var planned_key := ""
# Each car's own line (offsets from the centreline), speed plan and brake pedal response,
# from its team's style. The player's entry is the shared line and plan.
var driver_lines: Array[PackedFloat32Array] = []
var driver_plans: Array[PackedFloat32Array] = []
var driver_pedal := PackedFloat32Array()
var _driver_previews := PackedFloat64Array()
# Styled lines and plans already worked out on this circuit, by skill, weather and team.
var style_cache := {}
var profile := Profile.new()
var menu := Menu.new()
var clocks: Array[Timing] = []
var mode := "race"
var session_active := false
var message := ""
var message_until := 0.0
# Each banner message shows for BANNER_MIN seconds before the next takes its place, and for
# BANNER_TIME with none waiting. At most BANNER_WAITING wait: the oldest minor one is dropped.
const BANNER_TIME := 2.5
const BANNER_MIN := 1.5
const BANNER_WAITING := 3
enum BannerRank { MINOR, IMPORTANT, FINAL }
var banner_queue: Array[String] = []
var message_since := -INF
var classification_clock := 0.0
const Guide := preload("res://src/race/racing_guide.gd")
var guide := Guide.new()
const GhostCar := preload("res://src/race/ghost_car.gd")
var ghost := GhostCar.new()
const Replay := preload("res://src/race/replay.gd")
var replay := Replay.new()
# Who drives each car: the player at this computer (always car 0), the rival AI, or a player at
# another computer whose car follows the states received for it, drawn REMOTE_DELAY seconds in
# the past (remote_driver.gd). A car changes hands with hand_to_remote() and hand_to_ai().
enum Driver { LOCAL, AI, REMOTE }
const RemoteDriver := preload("res://src/race/remote_driver.gd")
const REMOTE_DELAY := 0.1
var drivers := PackedInt32Array()
var remotes: Array[RemoteDriver] = []
# Online: the lobby this computer hosts or has joined (online.gd); a joined player's race as the
# host set it (start_online_race()); and the names of cars driven by players, by car.
const Online := preload("res://src/race/online.gd")
var online := Online.new()
var online_setup := {}
var shown_names := {}
# How the race engineer says an online player's name, by car, when they gave a spelling for it.
var spoken_names := {}
# Watching the host's race (online_setup.watch): every car is driven elsewhere, car 0 is the
# host's. The camera follows watch_car; watch_order is the host's running order, [car, lap].
var watch_car := 0
var watch_order := []
var _watch_row_cars := PackedInt32Array()
var _watch_row_drivers := PackedInt32Array()
var _watch_row_aliases := PackedStringArray()
var _watch_row_status := PackedStringArray()
var _watch_rows := PackedStringArray()
var _watch_rows_focus := -1
var _watch_rows_text := ""
# Spectating a race on this computer: the rival AI drives every car, car 0 too, and the camera,
# HUD and controls are the watching ones. Set from the menu's Watch a race; a Quick Race only.
var spectate := false
# The car whose hard hit the crash replay holds.
var crash_car := 0
# Whether the winner's flag has been on the banner, spectating.
var winner_told := false
# Seconds the results wait after the first finish for the rest of the field, when spectating;
# cars still running then are given projected finishes.
const SPECTATE_WAIT := 60.0
var guide_key := ""
var guide_water_step := -1
# The player's own speed plan, for the racing-line guide and the driving-school targets.
# Rival mistakes. At each braking zone a rival may make one: MISTAKE_CHANCE for its skill
# level, Easy to Expert, raised by water on the racing line, by tyres worn past 40%, by damage
# and by tyres outside their temperature window. A late brake carries a share more speed into
# the corner, a lock-up stamps on the brake without ABS, and an exit slide opens the throttle fully
# with the traction and stability aids off. No mistakes under the safety car or VSC.
enum { LATE_BRAKE, LOCK_UP, EXIT_SLIDE }
const MISTAKE_CHANCE := [0.025,0.012,0.007,0.004]
const MISTAKE_WET := 3.0
const MISTAKE_WORN := 2.0
const MISTAKE_DAMAGE := 3.0
const MISTAKE_TYRE_HEAT := 4.0
const MISTAKE_KINDS := [0.5,0.25,0.25]
const LATE_BRAKE_EXTRA := Vector2(0.23,0.28)
const LOCK_UP_TIME := 0.6
# A lock-up stamps on the brake: pedal pressure as a multiple of normal full braking.
const LOCK_UP_PEDAL := 2.2
const EXIT_SLIDE_TIME := 1.2
# Metres after one roll before the next braking zone can roll again.
const MISTAKE_SPACING := 250.0
var mistake_kind := PackedInt32Array()
var mistake_apex := PackedFloat32Array()
var mistake_extra := PackedFloat32Array()
var mistake_timer := PackedFloat32Array()
var next_roll := PackedFloat32Array()
var mistakes := PackedInt32Array()
var mistake_rng := RandomNumberGenerator.new()
# Tests can switch mistakes off, or force one kind at a rival's next braking zone.
var rival_mistakes := true
var forced_mistake := -1
# Qualifying: the rivals leave the qualifying start one after another, QUALIFYING_GAP seconds
# apart (FULL_FIELD_GAP with both cars of every team) in a random order behind the driver, and each has QUALIFYING_ATTEMPTS flying laps to
# set a clean time. After the driver's lap the provisional grid shows; the session ends when
# every rival is done, or QUALIFYING_WAIT seconds later, when the rest are estimated.
const QUALIFYING_GAP := 8.0
const FULL_FIELD_GAP := 5.0
const QUALIFYING_ATTEMPTS := 2
const QUALIFYING_WAIT := 150.0
var qualifying_queue: Array[int] = []
var qualifying_done: Array[bool] = []
var qualifying_final := false
var qualifying_done_at := -1.0
var qualifying_clock := 0.0
const PLAYER_GRIP := 0.90
const PLAYER_BRAKING := 0.84
var player_plan := PackedFloat32Array()
# Start lights: a lamp lights every LAMP_STEP seconds; in a race or sprint all five then stay
# lit for a random hold before they go out together.
const LAMP_STEP := 0.5
var formation := false
var formation_time := 0.0
var manual_start := false
var launch_armed := false
var cooling_lap := false
var return_entry := 0.0
var cheer_voice: AudioStreamPlayer3D
var cheer_left := 0.0
var crowd_order: Array[int] = []
var next_crowd := 0.0
var countdown_total := 3.0
var start_rng := RandomNumberGenerator.new()
var reaction := -1.0
var throttle_at_out := false
var start_place := 0
# Where each car stood at the last red flag restart, in metres; empty before one.
var restart_stations := {}
# The restart's tyre page is open: the choice is fitted at once instead of at a stop.
var restart_tyres := false
var start_reported := true
# Live timing: each car's race time at every GAP_BIN metres of its distance, and the
# player's lap time at every TRACE_BIN metres of the lap, compared with the best lap.
const GAP_BIN := 5.0
const TRACE_BIN := 10.0
var passes: Array[PackedFloat32Array] = []
var lap_trace := PackedFloat32Array()
var session_trace := PackedFloat32Array()
var trace_lap := -1
var delta := NAN
# Time Trial: the personal-best lap trace and time when the session began, for the debrief.
var trial_reference := PackedFloat32Array()
var trial_reference_best := 0.0
# The player's car data along each timed lap, and the personal-best lap's when the session began.
const Telemetry := preload("res://src/race/telemetry.gd")
var telemetry := Telemetry.new()
var telemetry_reference := {}
# Camera: the view widens with speed; curbs, grass and impacts shake it.
var chase_up := Vector3.UP
var head_offset := Vector3.ZERO
var engine_phase := 0.0
var flat_phase := 0.0
var shake_time := 0.0
var shake_offset := Vector3.ZERO
# Driving school: the challenges on the selected circuit and the one being driven. A target
# is the player's planned time with this much to spare.
const SCHOOL_MARGIN := 1.12
var challenges: Array[Dictionary] = []
var school_index := 0
# Pairs of cars, or a car and a barrier, that threw sparks, with the time, so one touch throws one burst.
var spark_pairs := {}
# Rival name tags, the menu showroom, menu music, crowd and wind.
var name_tags: Array[Label3D] = []
# Car 0's tag, shown only when spectating: the player's own car carries none.
var own_tag: Label3D
var orbit := 0.6
var showroom_clock := 0.0
var music_voice := AudioStreamPlayer.new()
var wind_voice := AudioStreamPlayer.new()
const TrackAudio := preload("res://src/race/track_audio.gd")
var track_audio := TrackAudio.new()
var gravel_voice := AudioStreamPlayer.new()
var flat_voice := AudioStreamPlayer.new()
var road_voice := AudioStreamPlayer.new()
var fast_wind_voice := AudioStreamPlayer.new()
var crowd_voices: Array[AudioStreamPlayer3D] = []
var crowd_stream: AudioStreamWAV
var cached_qualifying_start := NAN
var pause_layer := CanvasLayer.new()
var pause_shot := TextureRect.new()
var results_backdrop: Texture2D = null
# A clean picture of the latest podium, without the menu or hints, for Save podium picture.
var podium_picture: Image = null
# Where the last saved picture went, in full; "" when the last save failed.
var last_picture_path := ""
# The podium still beside the results is shown at full brightness, without the menu's tint.
const PODIUM_TINT := Color("#0a0d1200")
var world_frozen := false
var frozen_car_vis: Array[bool] = []
var window_focused := true
const FrameStats := preload("res://src/race/frame_stats.gd")
var frame_stats := FrameStats.new()
var last_menu_page := ""
var race_log_buffer := PackedStringArray()
var circuit_loading := false
var circuit_loading_layer := CircuitLoadingLayer.new()
var circuit_loading_label := Label.new()
var circuit_cancel := Button.new()
var _circuit_load_cancelled := false
var _circuit_previous_disable_3d := false

func _ready() -> void:
	_is_headless = DisplayServer.get_name()=="headless"
	Car.WheelLayout.available()
	_has_native_project = ClassDB.class_has_method(&"FormulaWheels",&"project_grid")
	_has_project_slot = ClassDB.class_has_method(&"FormulaWheels",&"project_slot")
	_has_native_traffic = ClassDB.class_has_method(&"FormulaWheels",&"traffic")
	_has_native_scan = ClassDB.class_has_method(&"FormulaWheels",&"scan")
	_has_native_plan = ClassDB.class_has_method(&"FormulaWheels",&"plan")
	_has_plan_slot = ClassDB.class_has_method(&"FormulaWheels",&"plan_slot")
	_has_grid_slot = ClassDB.class_has_method(&"FormulaWheels",&"traffic_slot") and ClassDB.class_has_method(&"FormulaWheels",&"rays_slot")
	_has_native_ground = ClassDB.class_has_method(&"FormulaWheels",&"set_ground") and ClassDB.class_has_method(&"FormulaWheels",&"raycast_grid")
	_has_native_frames = ClassDB.class_has_method(&"FormulaWheels",&"set_track") and ClassDB.class_has_method(&"FormulaWheels",&"frames_slot")
	_has_native_plans = ClassDB.class_has_method(&"FormulaWheels",&"set_plans")
	add_child(events)
	bay.position = Vector3(0,2000,0)
	add_child(bay)
	podium.position = bay.position
	podium.done.connect(end_podium)
	add_child(podium)
	control.race = self
	add_child(control)
	profile.load_driver()
	profile.save_completed.connect(_save_completed)
	qualifying_rng.randomize()
	start_rng.randomize()
	load_circuit()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	air = ShaderMaterial.new()
	air.shader = preload("res://src/race/race_sky.gdshader")
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.sky_material = air
	env.sky = sky
	# Ambient light is part sky, part plain colour: faces that look up take the sky's blue,
	# faces that look out or down take the horizon and the land's colour.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.adjustment_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.40
	env.glow_strength = 0.80
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.22
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0,0.0)
	env.set_glow_level(1,0.8)
	env.set_glow_level(2,1.0)
	env.set_glow_level(3,0.4)
	env.set_glow_level(4,0.0)
	env.set_glow_level(5,0.0)
	env.set_glow_level(6,0.0)
	apply_grade()
	build_rain()
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-48,-31,0)
	sun.light_energy = 1.05
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 180
	sun.shadow_bias = 0.06
	add_child(sun)
	for k in range(2):
		var pool := OmniLight3D.new()
		pool.omni_range = 38.0
		pool.omni_attenuation = 1.6
		pool.light_energy = 2.2
		pool.shadow_enabled = false
		pool.visible = false
		add_child(pool)
		night_pools.append(pool)
	tail_glow = OmniLight3D.new()
	tail_glow.light_color = Color("#ff2a18")
	tail_glow.omni_range = 7.0
	tail_glow.omni_attenuation = 1.8
	tail_glow.light_energy = 1.8
	tail_glow.shadow_enabled = false
	tail_glow.visible = false
	add_child(tail_glow)
	add_child(effects)
	effects.parts.bind(self)
	add_child(warmup)
	add_child(guide)
	add_child(ghost)
	add_child(replay)
	replay.finished.connect(replay_finished)
	replay.video.changed.connect(apply_frame_limit)
	menu.replay_ready = replay.has_frames
	menu.crash_ready = replay.has_crash
	sounds = {"engine":Sound.engine_sample(true),"engine_low":Sound.engine_sample(true,true),"engine_off":Sound.engine_sample(false),"exhaust":Sound.exhaust_sample(),"turbo":Sound.turbo_sample(),"mgu":Sound.mgu_sample(),"curb":Sound.curb_sample(),"shift":Sound.shift_sample(),"pop":Sound.pop_sample(),"tires":Sound.tire_sample(),"impact":Sound.impact_sample()}
	configure_grid()
	add_child(camera)
	camera.fov = 65
	# The land runs on to the horizon (hill_track.gd build_skirt()), up to 3.2 km beyond the ground.
	camera.far = 4000
	camera.current = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(hud)
	radio.race = self
	hud.add_child(radio)
	hud.set_course(track.centres,Profile.CIRCUITS[profile.circuit])
	add_child(track_audio)
	gravel_voice.stream = TrackAudio.stream("gravel")
	add_child(gravel_voice)
	flat_voice.stream = TrackAudio.stream("flap")
	add_child(flat_voice)
	road_voice.stream = Sound.road_sample()
	add_child(road_voice)
	wind_voice.stream = TrackAudio.stream("wind")
	add_child(wind_voice)
	fast_wind_voice.stream = Sound.fast_wind_sample()
	add_child(fast_wind_voice)
	music_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music_voice)
	# The showroom camera moves while the tree is paused; process_frame still fires then.
	get_tree().process_frame.connect(showroom_frame)
	menu.profile = profile
	pedals.profile = profile
	menu.pedals = pedals
	menu.outlines = course_outlines()
	pause_layer.layer = 3
	pause_layer.visible = false
	pause_shot.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pause_shot.stretch_mode = TextureRect.STRETCH_SCALE
	pause_shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_layer.add_child(pause_shot)
	add_child(pause_layer)
	add_child(menu)
	add_child(wall_clock)
	menu.visibility_changed.connect(show_cursor)
	menu.requested.connect(_menu_requested)
	_build_circuit_loading_overlay()
	menu.team_previewed.connect(cars[0].set_team)
	menu.team_selected.connect(configure_grid)
	menu.option_changed.connect(option_changed)
	menu.setup_changed.connect(func(circuit: String):
		if is_instance_valid(track) and track.circuit_id==circuit and profile.circuit==circuit: refresh_guide()
	)
	menu.setup_report = setup_report
	menu.pit_summary = radio.pit_summary
	online.race = self
	add_child(online)
	menu.extra_pages = {"online":online.build_online,"online_join":online.build_join}
	menu.extra_titles = {"online":"Online","online_join":"Join a lobby"}
	menu.home_rows = online.home_row
	menu.hosted_start_caption = func() -> String: return online.host_start_caption() if online.is_host() else ""
	menu.live = online.shared_race
	menu.watching = watching
	menu.gather_frames = close_frame_stats
	get_window().size_changed.connect(close_frame_stats)
	menu.session_exit = race_exit_action
	menu.season_deletable = can_delete_season
	Input.joy_connection_changed.connect(controller_changed)
	apply_options()
	set_weather(false)
	refresh_night()
	reset_grid()
	var interrupted := score_interrupted_round()
	open_home()
	if interrupted!="":
		menu.notice = interrupted
		menu.show_page("home")

# Gives each car its team's pit box and dresses the garages to match. The boxes follow the latest
# finished championship's standings; online they follow the shared grid, so that every computer
# puts each car in the same box.
func assign_boxes() -> void:
	var order: Array = profile.box_teams(team_ids,not online_setup.has("teams"))
	pit_slot.resize(team_ids.size())
	for i in range(team_ids.size()): pit_slot[i] = order.find(team_ids[i])
	if is_instance_valid(track):
		track.paint_teams(order)
		track.mark_player_box(pit_slot[0])

# Metres into the pit lane of car i's box.
func box_of(i: int) -> float:
	return track.pit_box_at(pit_slot[i] if i<pit_slot.size() else i)

func configure_grid() -> void:
	var teams: Array = profile.season_teams if championship else Teams.entrants(profile.options.team,profile.options.grid_size)
	if online_setup.has("teams"): teams = online_setup.teams
	var ids: Array = online_setup.get("driver_ids",Teams.driver_ids(teams))
	if team_ids==teams and driver_ids==ids:
		assign_boxes()
		return
	team_ids = teams.duplicate()
	driver_ids = ids.duplicate()
	# A driver can change seats without a new speed plan.
	if _driver_previews.is_empty():
		for style: Vector4 in Teams.TRAITS:
			_driver_previews.append(0.12+(0.5-style.x)*0.09)
	while car_pool.size()<teams.size():
		var car := Car.new()
		car.air_density = track.air_density if is_instance_valid(track) else 1.0
		car.wind = track.wind if is_instance_valid(track) else Vector3.ZERO
		car.player_audio = car_pool.is_empty()
		car.setup(Color(Teams.BASE[teams[car_pool.size()]]),sounds)
		add_child(car)
		car.pace = PACE[car_pool.size()%PACE.size()]
		car.touched.connect(judge_contact.bind(car))
		car.struck.connect(contact_burst.bind(car))
		car.part_lost.connect(wing_debris.bind(car))
		car_pool.append(car)
		if car_pool.size()>1: name_tags.append(new_tag(car))
		else: own_tag = new_tag(car)
	cars.clear()
	for i in range(car_pool.size()):
		var car := car_pool[i]
		if i>=teams.size():
			car.set_parts_batched(false)
			car.hide()
			car.freeze = true
			car.collision_layer = 0
			car.collision_mask = 0
			car.stop_audio()
			continue
		cars.append(car)
		car.set_team(teams[i])
		car.set_parts_batched(not _is_headless and (i>0 or session_active))
		car.engine_gain = float(profile.options.engine)
		car.effects_gain = float(profile.options.effects)
		if i>0:
			name_tags[i-1].text = Teams.driver(driver_ids[i]).to_upper()
			car.hide()
	if _wake_positions.size()!=cars.size(): _wake_positions.resize(cars.size())
	next_compound.resize(cars.size())
	pit_phase.resize(cars.size())
	remote_pitting.clear()
	pit_timer.resize(cars.size())
	pit_total.resize(cars.size())
	pit_called.resize(cars.size())
	for list in [pit_extra,pit_delay,pit_slow_wheel,pit_wing,pit_retire,called_heat,pit_day,pit_slow_chance,fault_chance,fault_at]: list.resize(cars.size())
	events.prepare(team_ids)
	assign_boxes()
	tyre_metres.resize(cars.size())
	rival_bias.resize(cars.size())
	lap_pace.resize(cars.size())
	pressure.resize(cars.size())
	rejoining.resize(cars.size())
	clear_time.resize(cars.size())
	defended.resize(cars.size())
	pass_side.resize(cars.size())
	passing.resize(cars.size())
	cover_lane.resize(cars.size())
	defend_until.resize(cars.size())
	for list in [mistake_kind,mistake_apex,mistake_extra,mistake_timer,next_roll,mistakes]: list.resize(cars.size())
	qualifying_done.resize(cars.size())
	# A new field starts with the rival AI in every car but the player's; spectating, in every car.
	drivers.resize(cars.size())
	remotes.resize(cars.size())
	for i in range(cars.size()):
		drivers[i] = Driver.LOCAL if i==0 and not spectate else Driver.AI
		remotes[i] = null
	for car in car_pool:
		car.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		car.gravity_scale = 1.0
	if is_instance_valid(track): plan_rivals()

func load_circuit() -> void:
	load_course(load(COURSE_PATHS[profile.circuit]))

# Builds a circuit from its script. Tests also load circuits that are not in the game.
func load_course(script: GDScript) -> void:
	_remove_course()
	track = _new_course(script)
	add_child(track)
	_prepare_course()

func _remove_course() -> void:
	if is_instance_valid(track):
		for voice in crowd_voices: voice.stop()
		remove_child(track)
		track.free()

func _new_course(script: GDScript) -> Track:
	var course: Track = script.new()
	course.wet = wetness>0.3
	course.wetness = wetness
	course.line_wetness = line_wetness
	return course

func _prepare_course() -> void:
	cached_qualifying_start = NAN
	track.scenery.extras.visible = profile.options.detail>=1
	track.set_far_trees(profile.options.detail>=ULTRA)
	track.set_ultra_scenery(profile.options.detail>=ULTRA)
	track.set_setup(track.default_setup())
	track.bake_lut()
	_ground_ready = false
	_track_frames_ready = false
	_plans_ready = false
	_plan_count = 0
	if _has_native_ground:
		var geom := track.collect_ground_geometry()
		var tris: PackedFloat32Array = geom[0]
		var boxes: PackedFloat32Array = geom[1]
		ClassDB.class_call_static(&"FormulaWheels",&"set_ground",PackedFloat64Array([tris.size(),boxes.size()]),tris,boxes)
		_ground_ready = true
	if _has_native_frames:
		var packed := track.pack_native_track()
		var res: PackedFloat64Array = ClassDB.class_call_static(&"FormulaWheels",&"set_track",packed[0],packed[1])
		_track_frames_ready = res.size()>0 and res[0]>0.5
	apply_air()
	if env!=null: refresh_night()
	planned_key = ""
	style_cache.clear()
	plan_rivals()
	guide_key = ""
	refresh_guide()
	build_crowd()
	if not team_ids.is_empty(): assign_boxes()

# The guide and the school targets use the player's plan for the current weather.
func refresh_guide() -> void:
	guide_water_step = roundi(line_wetness*20.0)
	var compound := cars[0].compound if mode=="race" and session_active and not cars.is_empty() else Tyres.suited(line_wetness)
	var own := player_setup()
	# The hybrid changes the plan's acceleration and adds the active aero marks.
	var key := "%d %d %d %d %s %s %s" % [track.get_instance_id(),guide_water_step,int(profile.options.racing_line),compound,air_key(),str(own),str(hybrid_cars)]
	if key==guide_key: return
	guide_key = key
	var grip := Tyres.road_grip(compound,guide_water_step/20.0)
	track.set_setup(own)
	player_plan = track.speed_plan(PLAYER_GRIP*grip,PLAYER_BRAKING*grip)
	guide.build(track,player_plan,int(profile.options.racing_line),hybrid_cars)
	track.set_setup(track.default_setup())

# The driver's setup for the selected circuit: the one saved in the profile, or the circuit's
# usual setup.
func player_setup() -> Dictionary:
	return CarSetup.checked(profile.setups.get(profile.circuit),track.default_setup())

# For the setup page: what the driver's setup gives against the circuit's usual one, from the
# speed plan in the dry at the circuit's usual air: top speed, cornering grip at 200 km/h and
# the guide's lap.
func setup_report(circuit := "") -> String:
	if circuit!="" and (not is_instance_valid(track) or circuit!=track.circuit_id or circuit!=profile.circuit): return ""
	var own := player_setup()
	var usual := track.default_setup()
	var figures := []
	for setup in [own,usual]:
		track.set_setup(setup)
		var plan := track.speed_plan(PLAYER_GRIP,PLAYER_BRAKING)
		var corner := track.lateral_limit(200.0/3.6,1.0)
		figures.append([track.top_speed,corner,track.estimate_plan(plan,track.line_length)])
	track.set_setup(usual)
	var lines := PackedStringArray()
	lines.append("Top speed %d km/h    ·    cornering at 200 km/h %.1f g" % [roundi(figures[0][0]*3.6),figures[0][1]/Car.GRAVITY])
	var gap: float = figures[0][2]-figures[1][2]
	if own==usual: lines.append("Guide lap %s    ·    the circuit's usual setup" % Profile.clock_time(figures[0][2]))
	else: lines.append("Guide lap %s    ·    %s%.2f s against the usual setup (%s)" % [Profile.clock_time(figures[0][2]),"+" if gap>=0.0 else "−",absf(gap),CarSetup.describe(usual)])
	return "\n".join(lines)

func build_crowd() -> void:
	finish_crowd = null
	if crowd_stream==null: crowd_stream = Sound.crowd_sample()
	crowd_voices.clear()
	for spot in track.crowd_spots:
		var voice := AudioStreamPlayer3D.new()
		voice.stream = crowd_stream
		voice.position = spot
		voice.max_db = -14
		voice.unit_size = 22
		voice.max_distance = 260
		voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.3*track.venue.occupancy,0.00001))
		track.add_child(voice)
		crowd_voices.append(voice)
		if ambience_on and not _is_headless: play_crowd(voice)

# Starts a crowd voice at a point in the loop set by where it stands, so that crowds near each other
# do not swell and cheer in step.
func play_crowd(voice: AudioStreamPlayer3D) -> void:
	voice.play(fposmod(voice.position.x*0.37+voice.position.z*0.11,crowd_stream.get_length()))

func plan_rivals() -> void:
	var skill := int(profile.options.rival_skill)
	# Hybrid cars have the 2026 chassis; the plans, aero zones and maps below follow it.
	track.set_chassis(hybrid_cars)
	var key := "%d %d %s %s %s %s" % [skill,int(session_wet),str(team_ids),air_key(),str(hybrid_cars),str(spectate)]
	# The active aero zones follow the circuit's line, usual setup and air.
	if key!=planned_key or track.aero_zones.is_empty():
		track.build_aero_zones()
		# A session that starts wet runs without Straight Mode (straight_mode_allowed), and is
		# planned and fuelled so.
		aero_zones_wet_disabled = session_wet
		if session_wet: track.aero_zones.fill(0)
	# So do the hybrid's deployment maps, built at load when the cars are hybrids (otherwise the
	# first hybrid on track builds them).
	if hybrid_cars and track.ers_price.is_empty(): track.build_ers_maps()
	if track.hybrid_plan!=hybrid_cars or (hybrid_cars and track.ers_drive.is_empty()): track.set_hybrid_plan(hybrid_cars)
	if key==planned_key:
		if not _plans_ready: _sync_native_plans()
		return
	planned_key = key
	var grip := Car.WET_GRIP if session_wet else 1.0
	track.plan_speeds(SKILL_GRIP[skill]*grip,SKILL_BRAKING[skill]*grip)
	var lap := track.estimate_lap()
	driver_lines.resize(team_ids.size())
	driver_plans.resize(team_ids.size())
	driver_pedal.resize(team_ids.size())
	for i in range(team_ids.size()):
		# Spectating, the AI in car 0 drives its team's style like every other rival.
		if i==0 and not spectate:
			driver_lines[i] = track.line
			driver_plans[i] = track.speed_limits
			driver_pedal[i] = 0.40
			continue
		var style: Vector4 = Teams.STYLE[team_ids[i]]
		var cache_key := "%d %d %d %s %s" % [skill,int(session_wet),team_ids[i],air_key(),str(hybrid_cars)]
		if not style_cache.has(cache_key):
			var braking := minf(SKILL_BRAKING[skill]*style.z,0.95)*grip
			style_cache[cache_key] = track.styled_driver(style.x,style.y,SKILL_GRIP[skill]*grip,braking,lap)
		driver_lines[i] = style_cache[cache_key][0]
		driver_plans[i] = style_cache[cache_key][1]
		driver_pedal[i] = style.w
	_sync_native_plans()

func _sync_native_plans() -> void:
	_plans_ready = false
	_plan_count = 0
	if not _has_native_plans or not _track_frames_ready or driver_plans.is_empty(): return
	var count := mini(driver_plans.size(),Traffic.CAPACITY)
	var hdr := PackedFloat64Array()
	hdr.resize(2+Traffic.CAPACITY)
	var data := PackedFloat32Array()
	for i in range(count):
		var plan: PackedFloat32Array = driver_plans[i]
		hdr[2+i] = plan.size()
		data.append_array(plan)
	hdr[0] = count
	hdr[1] = data.size()
	var res: PackedFloat64Array = ClassDB.class_call_static(&"FormulaWheels",&"set_plans",hdr,data)
	if res.size()>0 and res[0]>0.5:
		_plans_ready = true
		_plan_count = count

# The hybrid's map where the car is, for its mode, and Manual Override: it ends where its
# straight ends, and arms at a detection point when the car may use it and is close enough.
func update_hybrid(i: int, previous: float) -> void:
	var car := cars[i]
	var unit := car.power_unit
	if track.ers_price.is_empty(): track.build_ers_maps()
	var Mode = Car.PowerUnit.Mode
	if is_ai(i):
		var wanted: int = Mode.BALANCED if control.state==RaceControl.GREEN else Mode.HARVEST
		if mode=="qualify": wanted = Mode.QUALIFYING
		if unit.mode!=wanted: unit.mode = wanted
	car.map_value = track.ers_value_at(unit.mode,car.s)
	car.map_clip = track.energy_plan.clip
	car.map_clip_seconds = track.energy_plan.get("clip_seconds",Car.CLIP_FAST_SECONDS)
	car.map_main = track.on_main_straight(car.s)
	car.map_reserve = track.ers_reserve_at(unit.mode,car.s)
	car.map_price = track.ers_price_at(unit.mode,car.s)
	var window: float = Car.PowerUnit.STORE_WINDOW
	# Balanced follows the plan's own level (track.ers_level, as low in the store as the lap allows),
	# so it settles there from any start. Harvest and Push follow their plan's change from where the
	# lap began, but Harvest never aims below its level and Push never above it (down to its floor).
	# Qualifying follows its plan from where the lap began.
	var change := track.ers_change_at(unit.mode,car.s)
	var target := unit.lap_start+change
	var level := track.ers_level[unit.mode]
	if unit.mode==Mode.BALANCED: target = level+change
	elif unit.mode==Mode.HARVEST: target = maxf(target,level+change)
	elif unit.mode==Mode.PUSH: target = maxf(minf(target,level+change),window*Track.ERS_LOW)
	car.map_target = clampf(target,0.0,window)
	car.ers_dump = unit.mode==Mode.QUALIFYING and track.ers_dump_at(car.s)
	if is_ai(i): rival_energy(i)
	var player := player_drives(i)
	# The player holds Boost; not while choosing on the team radio, which uses the same button.
	if player: unit.boost = not manual_start and (Input.is_action_pressed("key_boost") or Input.is_action_pressed("pad_boost")) and not radio.selecting and countdown<=0
	for point in track.override_points:
		if passed(previous,car.s,point.z):
			if unit.override_armed: unit.set_override(false)
			if player: override_offer = -1.0
		if not unit.override_armed and passed(previous,car.s,point.x) and override_allowed(i) and seconds_behind(i)<OVERRIDE_GAP:
			# A rival uses Override at once; the player is offered it for this straight.
			if player:
				override_offer = point.z
				if mode=="race": radio.override_offered()
			else: unit.set_override(true)

# Whether the player drives car i here: car 0, not handed to the AI or to another computer.
func player_drives(i: int) -> bool:
	return i==0 and not is_ai(0) and not is_remote(0)

# The player's energy controls: cycle the mode, use an offered Override, ask for Straight Mode.
func energy_control(event: InputEvent) -> bool:
	var car := cars[0]
	if event.is_action_pressed("key_aero") or event.is_action_pressed("pad_aero"):
		if not car.active_aero: return false
		car.aero_request = true
		return true
	if not car.power_unit: return false
	if event.is_action_pressed("key_ers_mode") or event.is_action_pressed("pad_ers_mode"):
		var unit := car.power_unit
		unit.mode = posmod(unit.mode+1,Car.PowerUnit.Mode.size()) as Car.PowerUnit.Mode
		car.map_price = track.ers_price_at(unit.mode,car.s)
		return true
	if event.is_action_pressed("key_override") or event.is_action_pressed("pad_override"):
		if override_offer>=0.0 and override_allowed(0):
			car.power_unit.set_override(true)
			override_offer = -1.0
		return true
	return false

# A rival's energy management: Qualifying in qualifying; in other sessions Balanced, but Harvest
# behind the safety car or VSC. Its skill sets how well it follows its map (SKILL_ERS_NOISE), and
# in a race it Boosts to defend when another car is alongside on a straight, and to attack a car
# close ahead on the main straight. Above the ease speed of the circuit's energy plan it neither
# Boosts nor keeps Override on.
func rival_energy(i: int) -> void:
	var car := cars[i]
	var unit := car.power_unit
	var Mode = Car.PowerUnit.Mode
	var wanted: int = Mode.BALANCED if control.state==RaceControl.GREEN else Mode.HARVEST
	if mode=="qualify": wanted = Mode.QUALIFYING
	if unit.mode!=wanted:
		unit.mode = wanted
		car.map_value = track.ers_value_at(unit.mode,car.s)
		car.map_price = track.ers_price_at(unit.mode,car.s)
	if unit.override_armed and car.map_value<=0.0: unit.set_override(false)
	var noise: float = SKILL_ERS_NOISE[int(profile.options.rival_skill)]
	if car.map_value>0.0 and noise>0.0:
		var hashed := fposmod(sin(track.ers_block(car.s)*12.9898+i*78.233)*43758.5453,1.0)*2.0-1.0
		car.map_value *= exp(noise*hashed)
	var boost := false
	if car.aero_zone and car.map_value>0.0 and unit.charge()>minf(DEFEND_STORE,ATTACK_STORE) and control.racing_session() and control.state==RaceControl.GREEN:
		var half_lap := track.length_m*0.5
		var behind := DEFEND_GAP if unit.charge()>DEFEND_STORE else 0.0
		var ahead := maxf(behind,ATTACK_GAP if unit.charge()>ATTACK_STORE and track.on_main_straight(car.s) else 0.0)
		for j in range(cars.size()):
			if j==i or not cars[j].visible or clocks[j].out_of_race(): continue
			var along := wrapf(cars[j].s-car.s,-half_lap,half_lap)
			if along<=-behind or along>=ahead: continue
			var gap := gap_to(car,cars[j])
			if gap>-behind and gap<ahead:
				boost = true
				break
	unit.boost = boost

# Whether a car that moved from station previous to now passed station point.
func passed(previous: float, now: float, point: float) -> bool:
	var moved := wrapf(now-previous,-track.length_m/2,track.length_m/2)
	return moved>0.0 and fposmod(point-previous,track.length_m)<=moved

# Whether car i may use Manual Override now, whatever the gap: only racing, from lap
# OVERRIDE_FROM_LAP, under green flags, and once the leader has done OVERRIDE_AFTER_RESTART laps
# since the last restart.
func override_allowed(i: int) -> bool:
	if not control.racing_session() or control.state!=RaceControl.GREEN: return false
	if clocks[i].lap<OVERRIDE_FROM_LAP or control.yellow_at(cars[i].s): return false
	var first := control.leader()
	return first<0 or clocks[first].lap>=control.restart_lap+OVERRIDE_AFTER_RESTART

# Race control closes Straight Mode on a wet road, under yellow flags and behind the safety car
# or the virtual one.
const STRAIGHT_MODE_WET := 0.3
func straight_mode_allowed(i: int) -> bool:
	if line_wetness>STRAIGHT_MODE_WET or control.state!=RaceControl.GREEN: return false
	return not control.yellow_at(cars[i].s)

# Seconds car i runs behind the nearest car ahead on track (lapped or not), INF with none.
func seconds_behind(i: int) -> float:
	var car := cars[i]
	var nearest := INF
	for j in range(cars.size()):
		if j==i or not cars[j].visible or clocks[j].out_of_race(): continue
		var gap := gap_to(car,cars[j])
		if gap>0.0: nearest = minf(nearest,gap)
	return nearest/maxf(car.speed,10.0)

# Metres from car to other along the track, negative when other is behind. Near by, the
# straight distance between the cars is used when it is shorter: on the inside of a hairpin
# the centreline distance is much longer than the cars' real distance apart.
func gap_to(car: Car, other: Car) -> float:
	var gap := wrapf(other.s-car.s,-track.length_m/2,track.length_m/2)
	return close_gap(car,other,gap) if absf(gap)<40.0 else gap

func close_gap(car: Car, other: Car, gap: float) -> float:
	return signf(gap)*minf(absf(gap),car.global_position.distance_to(other.global_position))

# Heading change over each 20 m of the next 40 m from car; each half of a chicane counts on its own.
func path_turning(car: Car) -> float:
	return maxf(absf(track.turn_ahead(car.s,20.0)),absf(track.turn_ahead(car.s+20.0,20.0)))

# A car's own racing line and target speed at station s.
func line_for(i: int, s: float) -> float:
	return track.sample(driver_lines[i],s) if i<driver_lines.size() else track.line_at(s)

func speed_for(i: int, s: float) -> float:
	return track.sample(driver_plans[i],s) if i<driver_plans.size() else track.target_speed(s)

func select_circuit(id: String, save: bool) -> void:
	profile.circuit = id
	if save: profile.save_driver()
	load_circuit()
	_reset_for_course()

func _reset_for_course() -> void:
	grid_order.clear()
	hud.set_course(track.centres,Profile.CIRCUITS[profile.circuit])
	reset_grid()
	if not session_active: show_showroom()

# Loading pauses the race node, so the overlay owns its cancel input.
class CircuitLoadingLayer extends CanvasLayer:
	signal cancelled

	func _input(event: InputEvent) -> void:
		if visible and event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			cancelled.emit()

func _build_circuit_loading_overlay() -> void:
	circuit_loading_layer.layer = 10
	circuit_loading_layer.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	circuit_loading_layer.cancelled.connect(func(): _circuit_load_cancelled = true)
	circuit_loading_layer.hide()
	add_child(circuit_loading_layer)
	var background := ColorRect.new()
	background.color = Color("#121a26")
	circuit_loading_layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.add_child(circuit_loading_label)
	circuit_loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	circuit_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	circuit_loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	circuit_loading_label.add_theme_font_size_override("font_size",26)
	background.add_child(circuit_cancel)
	circuit_cancel.text = "Cancel   ·   Esc / B"
	circuit_cancel.add_theme_font_size_override("font_size",19)
	circuit_cancel.set_anchors_preset(Control.PRESET_CENTER)
	circuit_cancel.offset_left = -115
	circuit_cancel.offset_right = 115
	circuit_cancel.offset_top = 68
	circuit_cancel.offset_bottom = 112
	for state in ["normal","hover","pressed","focus"]:
		circuit_cancel.add_theme_stylebox_override(state,Menu.row_style(state))
	circuit_cancel.pressed.connect(circuit_loading_layer.cancelled.emit)

func _menu_requested(action: String) -> void:
	if circuit_loading: return
	if menu.page=="circuits" and menu.visible and not session_active and not online.is_host() and not online.is_guest() and action.begins_with("circuit_"):
		var id := action.trim_prefix("circuit_")
		if Profile.CIRCUITS.has(id) and id!=profile.circuit:
			_load_circuit_from_picker(id)
			return
	menu_command(action)

func _load_circuit_from_picker(id: String) -> void:
	var tree := get_tree()
	var viewport := get_viewport()
	var was_paused := tree.paused
	var picker_scroll := menu.scroll.scroll_vertical
	circuit_loading = true
	_circuit_load_cancelled = false
	_circuit_previous_disable_3d = viewport.disable_3d
	tree.paused = true
	# Track builders inspect inherited visibility. Pause rendering without hiding their nodes.
	viewport.disable_3d = true
	menu.hide()
	circuit_loading_layer.show()
	var title := "Loading %s\n" % Profile.CIRCUITS[id]
	circuit_loading_label.text = title+"Opening the circuit"
	apply_frame_limit()
	await tree.process_frame
	var course: Track
	if not _circuit_load_cancelled:
		course = _new_course(load(COURSE_PATHS[id]))
		course.defer_build = true
		add_child(course)
		var steps := course.build_steps()
		for phase: String in steps:
			circuit_loading_label.text = title+phase
			await tree.process_frame
			if _circuit_load_cancelled: break
			steps[phase].call()
	if not _circuit_load_cancelled:
		circuit_loading_label.text = title+"Preparing the grid"
		await tree.process_frame
	if _circuit_load_cancelled:
		if is_instance_valid(course): course.free()
		menu.show()
		var preview := menu.find_row("circuit_"+id)
		if preview!=null:
			preview.grab_focus()
			menu.scroll.scroll_vertical = picker_scroll
			menu.scroll.ensure_control_visible(preview)
	else:
		_remove_course()
		track = course
		profile.circuit = id
		_prepare_course()
		_reset_for_course()
		profile.save_driver()
		menu.close_page()
	viewport.disable_3d = _circuit_previous_disable_3d
	circuit_loading_layer.hide()
	circuit_loading = false
	tree.paused = was_paused
	if not _circuit_load_cancelled: showroom_frame()
	apply_frame_limit()

func apply_options() -> void:
	# Frames from here on may belong to another graphics level or frame limit.
	close_frame_stats()
	profile.bind_controls()
	var detail := int(profile.options.detail)
	get_viewport().scaling_3d_scale = ULTRA_SCALE if detail>=ULTRA else (1.0 if detail>=1 else 0.72)
	get_viewport().msaa_3d = Viewport.MSAA_4X if detail>=ULTRA else (Viewport.MSAA_2X if detail>=2 else Viewport.MSAA_DISABLED)
	apply_grade()
	apply_ultra(detail>=ULTRA)
	# Standard and High graphics cast real shadows on dry days; Low, night and wet cast none.
	cast_sun_shadows()
	# Low graphics leaves out the extra scenery: most of the trees, the crowds, the paddock and the
	# far part of a town.
	if is_instance_valid(track):
		track.scenery.extras.visible = detail>=1
		track.set_far_trees(detail>=ULTRA)
	if not profile.options.vibration: stop_rumble()
	# Frame pacing: wait for the display, or cap the frame rate with the display not waited for.
	apply_frame_limit()
	hud.fps_enabled = bool(profile.options.fps_counter)
	wall_clock.enabled = bool(profile.options.wall_clock)
	if DisplayServer.get_name()!="headless":
		var fullscreen := DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if fullscreen!=bool(profile.options.fullscreen):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if profile.options.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	for car in cars:
		car.engine_gain = float(profile.options.engine)
		car.effects_gain = float(profile.options.effects)
	rain_voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*RAIN_LEVEL,0.00001))
	for voice in crowd_voices: voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.3*track.venue.occupancy,0.00001))
	if is_instance_valid(track):
		plan_rivals()
		refresh_guide()
	if not session_active: configure_grid()
	update_music()
	set_driver_aids()

# Ultra keeps 4x edge sampling and four shadow cascades. Concentrate the atlas near
# the driver and use the circuit's baked shade for the distant stands and forest.
const ULTRA := 3
const ULTRA_SCALE := 1.10
const ULTRA_SHADOW := 270.0
const ULTRA_SHADOW_MAP := 4096
const SHADOW_MAP := 4096

func apply_ultra(on: bool) -> void:
	if air!=null and (air.get_shader_parameter("ultra_detail")==true)!=on:
		air.set_shader_parameter("ultra_detail",on)
		apply_weather_light()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = ULTRA_SHADOW if on else 180.0
	RenderingServer.directional_shadow_atlas_set_size(ULTRA_SHADOW_MAP if on else SHADOW_MAP,true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if on else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	if is_instance_valid(track) and track.has_method("set_ultra_scenery"):
		track.set_ultra_scenery(on)
	if not on:
		for pool in night_pools: pool.visible = false
		if tail_glow!=null: tail_glow.visible = false
	if Car.Body.detailed==on: return
	Car.Body.detailed = on
	for car in car_pool: car.refresh_model()
	ghost.refresh_model()

# Rivals always drive with every aid; the player chooses in Settings. Spectating, the AI in car 0
# has every aid too.
func set_driver_aids() -> void:
	if cars.is_empty(): return
	if spectate:
		cars[0].aids = {"steering":true,"traction":true,"abs":true,"stability":true}
		cars[0].aero_assist = true
		return
	cars[0].aids = {"steering":profile.options.steering_aid,"traction":profile.options.traction_aid,"abs":profile.options.abs,"stability":profile.options.stability_aid}
	cars[0].aero_assist = bool(profile.options.aero_aid)

const FRAME_US := 1000000.0/60.0
var _frame_due := 0.0
var _frame_start := 0

func _start_tick_group() -> void:
	if _frame_start==0: _frame_start = Time.get_ticks_usec()

func _pace_race() -> void:
	# Sleep after submitting the picture, never between simulation ticks.
	# Track an absolute cadence so a late wakeup doesn't shift every frame.
	var now := Time.get_ticks_usec()
	if _frame_start>0:
		# Wake inside the next tick instead of on the boundary where small
		# clock errors alternate between zero and two physics passes.
		var phase := Engine.get_physics_interpolation_fraction()
		var next_tick := _frame_start+(1.08-phase)*FRAME_US
		# The interpolation fraction is the time already accumulated toward
		# the next step. A missed deadline can put us a whole tick behind.
		# Never wrap that debt back into the following frame's sleep.
		var error := next_tick-_frame_due
		if _frame_due==0.0 or absf(error)>FRAME_US*0.5:
			_frame_due = next_tick
		else:
			_frame_due += clampf(error*0.25,-250.0,250.0)
			_frame_due = minf(_frame_due,next_tick+500.0)
	_frame_start = 0
	if _frame_due==0.0: return
	var slack := roundi(_frame_due-now)
	if slack>0: OS.delay_usec(mini(slack,ceili(FRAME_US)))
	_frame_due += FRAME_US

func _set_race_pacing(active: bool) -> void:
	if active==RenderingServer.frame_post_draw.is_connected(_pace_race): return
	_frame_start = 0
	_frame_due = 0.0
	if active:
		get_tree().physics_frame.connect(_start_tick_group)
		RenderingServer.frame_post_draw.connect(_pace_race)
	else:
		get_tree().physics_frame.disconnect(_start_tick_group)
		RenderingServer.frame_post_draw.disconnect(_pace_race)

func apply_frame_limit() -> void:
	var paced := session_active and window_focused and not world_frozen and not circuit_loading \
			and not replay.video.active and int(profile.options.frame_limit)==2 and DisplayServer.get_name()=="Windows" \
			and Engine.physics_ticks_per_second==60
	_set_race_pacing(paced)
	# A video being saved keeps its own rate, also while another window is in front.
	if replay.video.active:
		if DisplayServer.get_name()!="headless": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = replay.video.fps
		return
	if not window_focused and DisplayServer.get_name()!="headless":
		Engine.max_fps = 12
		return
	var frame_limit := int(profile.options.frame_limit)
	var wanted: int = [0,30,60,0][frame_limit]
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if frame_limit==0 else DisplayServer.VSYNC_DISABLED)
		if circuit_loading or (not session_active and menu.visible):
			var menu_cap := 60 if menu.page=="teams" else 30
			if wanted==0 or wanted>menu_cap: wanted = menu_cap
		elif world_frozen and not podium.playing:
			if wanted==0 or wanted>30: wanted = 30
	Engine.max_fps = 0 if paced else wanted

# backdrop false hides the world without the still behind the menu, for the podium, which
# takes the still when it ends.
func freeze_world(backdrop := true) -> void:
	if world_frozen or DisplayServer.get_name()=="headless" or online.shared_race(): return
	if backdrop: capture_backdrop()
	world_frozen = true
	if is_instance_valid(track): track.visible = false
	frozen_car_vis.resize(cars.size())
	for i in range(cars.size()):
		frozen_car_vis[i] = cars[i].visible
		cars[i].visible = false
	effects.visible = false
	rain.visible = false
	sun.visible = false
	control.visible = false
	ghost.visible = false
	guide.visible = false
	events.visible = false
	apply_frame_limit()

# The last frame drawn becomes the still behind the paused menu.
func capture_backdrop() -> void:
	if DisplayServer.get_name()=="headless": return
	var tex := get_viewport().get_texture()
	if tex!=null:
		var img := tex.get_image()
		if img!=null and not img.is_empty():
			pause_shot.texture = ImageTexture.create_from_image(img)
			pause_layer.visible = true

func podium_entries() -> Array:
	var entries := []
	for i in ordered_grid():
		if entries.size()==3: break
		if clocks[i].retired.is_empty(): entries.append({"team":team_ids[i],"name":driver_name(i)})
	return entries

# The top three of a race or sprint whose results are final, on the podium. Retired cars are
# left off. After the championship's last round the finale follows. Returns false when there
# is nothing to show: online, or no car classified and no finale.
func start_podium() -> bool:
	if not podium_on or not (mode in ["race","sprint"]) or online.shared_race(): return false
	finale_due = season_complete()
	var entries := podium_entries()
	if entries.is_empty() and not finale_due: return false
	podium_picture = null
	menu.picture_note = ""
	podium.playing = true
	podium.pad = hud.using_pad
	freeze_world(false)
	menu.hide()
	hud.hide()
	bay.show()
	camera.environment = bay.lighting
	DrivingView.hide_mirrors(camera)
	camera.near = 0.05
	if crowd_stream==null: crowd_stream = Sound.crowd_sample()
	if entries.is_empty():
		start_finale()
		return true
	var note := "Sprint" if mode=="sprint" else "Race"
	if championship: note = "Round %d of %d" % [current_round,Profile.SEASON.size()]
	podium.play(entries,camera,Profile.CIRCUITS[profile.circuit],note,crowd_stream,float(profile.options.effects),false,menu.driver_of_the_day)
	return true

# The last round of a championship has been scored.
func season_complete() -> bool:
	return championship and mode=="race" and awarded and current_round>=Profile.SEASON.size()

# Championship finale on the results of the last round: back to the bay for the season's
# top three, then the championship table.
func play_finale() -> void:
	if not season_complete(): return
	if not podium_on:
		set_finale_report()
		menu.show_page("season_final")
		return
	if not finale_due: return
	podium_picture = null
	menu.picture_note = ""
	podium.playing = true
	podium.pad = hud.using_pad
	menu.hide()
	hud.hide()
	pause_layer.visible = false
	bay.show()
	camera.environment = bay.lighting
	DrivingView.hide_mirrors(camera)
	camera.near = 0.05
	if crowd_stream==null: crowd_stream = Sound.crowd_sample()
	start_finale()
	apply_frame_limit()

func set_finale_report() -> void:
	menu.season_report = season_report()
	var table := standings()
	if profile.has_team_championship():
		# The player's two final places first, then the two champions.
		var teams := profile.team_standings()
		menu.summary = "%s\nChampion %s   ·   %d points\nConstructors' champion %s   ·   %d points" % [menu.final_places(),
			driver_name(table[0]),int(profile.season_points[table[0]]),Teams.NAMES[teams[0][0]],teams[0][1]]
		return
	menu.summary = "Champion %s   ·   %d points" % [driver_name(table[0]),int(profile.season_points[table[0]])]
	if table[0]!=0: menu.summary += "    ·    You P%d, %d points" % [table.find(0)+1,int(profile.season_points[0])]

# The season's top three by the final standings, with their points, and both champions named.
func start_finale() -> void:
	finale_due = false
	var entries := []
	for i in standings():
		if entries.size()==3: break
		entries.append({"team":int(profile.season_teams[i]),"name":driver_name(i),"points":int(profile.season_points[i])})
	var note := "%d rounds   ·   Champion %s" % [Profile.SEASON.size(),entries[0].name]
	if profile.has_team_championship(): note += "\nConstructors' champion %s" % Teams.NAMES[profile.team_standings()[0][0]]
	podium.play(entries,camera,"Championship",note,crowd_stream,float(profile.options.effects),true)

# After the race podium come the race results, which offer the finale after the last round;
# after the finale comes the championship table.
func end_podium() -> void:
	var was_finale := podium.finale
	var page := "season_final" if was_finale else "results"
	if was_finale: set_finale_report()
	if DisplayServer.get_name()!="headless":
		# A clean picture first: the drivers up, the trophy raised and no hints. The clock
		# stays out of it and out of the still behind the table, which the results picture uses.
		wall_clock.picture_hold = true
		podium.pose_for_picture()
		await RenderingServer.frame_post_draw
		if not finished or not world_frozen:
			wall_clock.picture_hold = false
			return
		var shot := get_viewport().get_texture().get_image()
		if shot!=null and not shot.is_empty(): podium_picture = shot
		# The still behind the table is the podium again, framed in the space right of it.
		var width: int = menu.STANDINGS_WIDTH if was_finale else menu.RESULTS_WIDTH
		podium.frame_beside(float(width)/get_viewport().get_visible_rect().size.x)
		await RenderingServer.frame_post_draw
		if not finished or not world_frozen:
			wall_clock.picture_hold = false
			return
	capture_backdrop()
	wall_clock.picture_hold = false
	results_backdrop = pause_shot.texture
	podium.stop()
	bay.hide()
	camera.environment = null
	menu.backdrop.color = PODIUM_TINT
	menu.finale_ready = finale_due
	menu.picture_ready = podium_picture!=null
	menu.show_page(page)
	apply_frame_limit()

# Saves the clean podium picture from the results or the championship table.
func save_podium_picture() -> void:
	var path := podium.save_picture(podium_picture)
	last_picture_path = path
	# Only the file name: the folder (Pictures\Formula Racer) is the same every time.
	menu.picture_saved("Saved  "+path.get_file() if path!="" else "The picture could not be saved.")

# Saves the results, or the championship table, whole, with the podium beside them as they
# stand on the page.
func save_results_picture() -> void:
	var still: Image = results_backdrop.get_image() if results_backdrop!=null else podium_picture
	var card: Image = await menu.results_card(still)
	var path := podium.save_picture(card,"results")
	last_picture_path = path
	menu.picture_saved("Saved  "+path.get_file() if path!="" else "The picture could not be saved.")

# The championship table after the finale: final standings, then each round's top three.
func season_report() -> String:
	var rows := PackedStringArray(["Pos\tDriver\tPoints\tWins\tPodiums"])
	var table := standings()
	for place in range(table.size()):
		var i := table[place]
		var finishes: Array = profile.season_places[i]
		var podiums := 0
		for k in range(mini(3,finishes.size())): podiums += int(finishes[k])
		rows.append("%d\t%s\t%d\t%d\t%d" % [place+1,driver_name(i),int(profile.season_points[i]),int(finishes[0]) if not finishes.is_empty() else 0,podiums])
	if profile.has_team_championship():
		rows.append("")
		rows.append("Teams")
		rows.append(menu.team_table(profile.team_standings()))
	rows.append("")
	rows.append("Round podiums")
	rows.append("Round\tCircuit\tP1\tP2\tP3")
	var rounds: Array = profile.championship_history[-1] if not profile.championship_history.is_empty() else []
	for row: Dictionary in rounds:
		var names := PackedStringArray()
		var top: Array = row.get("podium",[])
		for k in range(3): names.append(podium_name(top[k],row.team) if k<top.size() else "—")
		rows.append("%d\t%s\t%s" % [row.round,Profile.CIRCUITS[row.circuit],"\t".join(names)])
	var awards := menu.season_awards_report(rounds)
	if not awards.is_empty():
		rows.append("")
		rows.append(awards)
	return "\n".join(rows)

# A driver in a round's top three, by number. The player drives their team's first car.
func podium_name(id: int, player_team: int) -> String:
	return profile.shown_name() if id==player_team else Teams.driver(id)

func unfreeze_world() -> void:
	if not world_frozen: return
	world_frozen = false
	pause_layer.visible = false
	pause_shot.texture = null
	if is_instance_valid(track): track.visible = true
	for i in range(mini(cars.size(),frozen_car_vis.size())):
		cars[i].visible = frozen_car_vis[i]
	frozen_car_vis.clear()
	effects.visible = true
	rain.visible = wet
	sun.visible = true
	control.visible = true
	events.visible = true
	refresh_guide()
	apply_frame_limit()

func open_home() -> void:
	menu_confirmation.clear()
	menu.final_player_result = {}
	menu.new_records = []
	menu.driver_of_the_day = {}
	podium.stop()
	finale_due = false
	menu.finale_ready = false
	menu.picture_ready = false
	podium_picture = null
	results_backdrop = null
	unfreeze_world()
	flush_race_log()
	save_frame_stats()
	online.session_ended()
	radio.dismiss()
	reset_trackside()
	var retired := score_left_round()
	session_active = false
	rain_voice.stop()
	stop_ambience()
	championship = false
	set_spectate(false)
	configure_grid()
	menu.championship = false
	# A round's title ("Round 3 of 16") belongs to the championship; other modes show the circuit.
	hud.set_course(track.centres,Profile.CIRCUITS[profile.circuit])
	stop_rumble()
	grid_order.clear()
	get_tree().paused = true
	hud.visible = false
	menu.notice = "Retired from round %d · no points" % current_round if retired else ""
	menu.show_page("home")
	show_showroom()
	apply_frame_limit()
	update_music()

# The menu shows the player's car alone before the start gantry, with the camera circling it.
func show_showroom() -> void:
	# No race batches run in the menu. Draw the preview's own parts.
	effects.clear()
	cars[0].set_parts_batched(false)
	bay.hide()
	sun.show()
	camera.environment = null
	DrivingView.hide_mirrors(camera)
	camera.near = 0.05
	for i in range(1,cars.size()): cars[i].visible = false
	for tag in name_tags: tag.visible = false
	if own_tag!=null: own_tag.visible = false
	var car := cars[0]
	car.visible = true
	var station := Track.LINE-16.0
	car.place(track.road(station),track.direction(station),station,0.0,track.surface_up(station))
	car.stop_audio()
	hud.visible = false
	menu.backdrop.color = Color("#0a0d1226")
	showroom_clock = Time.get_ticks_msec()/1000.0
	showroom_frame()

func showroom_frame() -> void:
	if circuit_loading or session_active or not menu.visible or cars.is_empty() or not is_instance_valid(track): return
	if menu.page!=last_menu_page:
		last_menu_page = menu.page
		apply_frame_limit()
	var in_bay := menu.page=="teams"
	if in_bay!=bay.visible:
		bay.visible = in_bay
		sun.visible = not in_bay
		camera.environment = bay.lighting if in_bay else null
		if in_bay:
			cars[0].place(bay.position,Vector3.BACK,0,0)
		else:
			var station := Track.LINE-16.0
			cars[0].place(track.road(station),track.direction(station),station,0,track.surface_up(station))
	var now := Time.get_ticks_msec()/1000.0
	orbit = fmod(orbit+clampf(now-showroom_clock,0.0,0.1)*0.22,TAU)
	showroom_clock = now
	var centre := cars[0].global_position+Vector3.UP*0.55
	camera.fov = 50
	camera.global_position = centre+Vector3(cos(orbit)*6.4,1.6,sin(orbit)*6.4)
	camera.look_at(centre)
	# Shift the view so the car sits right of the menu panel.
	camera.global_position -= camera.global_transform.basis.x*2.3
	if wet and not in_bay: rain.global_position = centre+Vector3.UP*16.0

# Headless runs (the tests) only record that music is wanted: a stream still playing at exit
# there leaves its playback object behind.
var music_wanted := false

func update_music() -> void:
	var level := float(profile.options.music)
	music_wanted = level>0 and not session_active and menu.visible
	if music_wanted and DisplayServer.get_name()!="headless":
		if music_voice.stream==null: music_voice.stream = Sound.music_sample()
		music_voice.volume_db = linear_to_db(level*0.55)
		if not music_voice.playing: music_voice.play()
	else:
		music_voice.stop()

var ambience_on := false

func start_ambience() -> void:
	ambience_on = true
	if DisplayServer.get_name()=="headless": return
	track_audio.start()
	for voice in crowd_voices:
		voice.stream_paused = false
		play_crowd(voice)
	for voice in [wind_voice,fast_wind_voice,road_voice,gravel_voice,flat_voice]:
		voice.stream_paused = false
		voice.volume_db = -80
		voice.play()

func stop_ambience() -> void:
	ambience_on = false
	track_audio.stop()
	for voice in crowd_voices:
		voice.stream_paused = false
		voice.stop()
	wind_voice.stop()
	fast_wind_voice.stop()
	road_voice.stop()
	gravel_voice.stop()
	flat_voice.stop()

func update_wind(dt := 1.0/60.0) -> void:
	var car := cars[watch_car]
	var speed := maxf(0.0,car.speed-car.wind.dot(car.global_transform.basis.z))
	var exposure := track.acoustics.exposure_at(car.s) if track.acoustics!=null else 1.0
	var rush := smoothstep(10.0,78.0,speed)*(0.72+0.28*exposure)
	var upper := smoothstep(46.0,82.0,speed)
	var gain := float(profile.options.effects)*(1.0 if int(profile.options.camera)!=DrivingView.Mount.CHASE else 0.72)
	var contact := 0.0
	for wheel in range(4):
		if car.wheel_grounded[wheel]:
			var rough := car.wheel_surface[wheel]>=Car.GRASS
			contact += (0.52 if rough else 0.25)+0.10*car.wheel_water[wheel]
	var rolling := smoothstep(1.0,52.0,car.speed)
	if replay.playing: gain = 0.0
	var gravel_gain := 0.36*car.grit*smoothstep(1.0,18.0,car.speed)*gain
	if gravel_gain<=0.0:
		if not gravel_voice.stream_paused: gravel_voice.stream_paused = true
	else:
		if gravel_voice.stream_paused: gravel_voice.stream_paused = false
		gravel_voice.pitch_scale = 0.68+0.67*rolling
		gravel_voice.volume_db = linear_to_db(maxf(0.00001,gravel_gain))
	var flat_gain := 0.28*car.flat_strength*gain
	if flat_gain<=0.0:
		if not flat_voice.stream_paused: flat_voice.stream_paused = true
	else:
		if flat_voice.stream_paused: flat_voice.stream_paused = false
		flat_voice.pitch_scale = clampf(car.flat_hz/10.0,0.10,5.0)
		flat_voice.volume_db = linear_to_db(maxf(0.00001,flat_gain))
	var texture := 1.0
	if track.pavement_profile!=null:
		var mixes := track.pavement_profile.mix_at
		texture = TrackAudio.TEXTURE[mixes[posmod(floori(car.s/Track.STEP),mixes.size())]]
	road_voice.pitch_scale = (0.58+0.8*rolling)*sqrt(texture)
	road_voice.volume_db = linear_to_db(maxf(0.00001,0.12*contact*rolling*gain*texture))
	wind_voice.volume_db = linear_to_db(maxf(0.00001,0.14*rush*gain))
	wind_voice.pitch_scale = 0.74+0.36*rush
	fast_wind_voice.volume_db = linear_to_db(maxf(0.00001,0.105*upper*gain))
	fast_wind_voice.pitch_scale = 0.85+0.30*upper
	if ambience_on and not _is_headless:
		track_audio.update(self,car,dt,gain)
		var listener_pos := camera.global_position
		for voice in crowd_voices:
			var d2 := voice.global_position.distance_squared_to(listener_pos)
			if not voice.stream_paused:
				if d2 > 300.0 * 300.0: voice.stream_paused = true
			elif d2 < 280.0 * 280.0:
				voice.stream_paused = false
		if rain_voice.playing:
			var rain_silent := not wet or wetness <= 0.001 or rain_voice.volume_db <= -79.0
			if rain_voice.stream_paused != rain_silent:
				rain_voice.stream_paused = rain_silent

func stop_cheer() -> void:
	if is_instance_valid(cheer_voice):
		cheer_voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.3*track.venue.occupancy,0.00001))
		cheer_voice.pitch_scale = 1.0
	cheer_voice = null
	cheer_left = 0

func cheer(at: Vector3) -> void:
	if finished or countdown>0 or cheer_left>1.4: return
	stop_cheer()
	var distance := 240.0*240.0
	for voice in crowd_voices:
		var d := voice.global_position.distance_squared_to(at)
		if d<distance:
			distance = d
			cheer_voice = voice
	if cheer_voice!=null: cheer_left = 2.0

func update_crowd(dt: float) -> void:
	if cheer_left>0:
		cheer_left -= dt
		if cheer_left<=0 or not is_instance_valid(cheer_voice): stop_cheer()
		else:
			var rise := smoothstep(0.0,1.4,cheer_left)
			cheer_voice.pitch_scale = 1.0+0.09*rise
			cheer_voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*track.venue.occupancy*(0.3+0.65*rise),0.00001))
	if finished or mode!="race" or elapsed<3 or elapsed<next_crowd: return
	next_crowd = elapsed+0.35
	var order := ordered_grid()
	if crowd_order.size()==order.size():
		for k in range(order.size()-1):
			var i := order[k]
			var j := order[k+1]
			if i!=crowd_order[k+1] or j!=crowd_order[k]: continue
			if pit_phase[i]+pit_phase[j]>0 or clocks[i].out_of_race() or clocks[j].out_of_race(): continue
			if absf(cars[i].s-cars[j].s)<25 and cars[j].speed>10:
				cheer(cars[i].global_position)
				break
	crowd_order = order.duplicate()

func reset_trackside() -> void:
	stop_cheer()
	crowd_order.clear()
	next_crowd = 0.0
	formation = false
	cooling_lap = false
	manual_start = false
	for car in cars: car.lower_car()
	events.reset()
	finish_reveal = -1.0
	if is_instance_valid(finish_crowd):
		finish_crowd.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.3*track.venue.occupancy,0.00001))
	finish_crowd = null

func start_session(kind: String) -> void:
	menu_confirmation.clear()
	podium.stop()
	finale_due = false
	menu.finale_ready = false
	menu.picture_ready = false
	podium_picture = null
	results_backdrop = null
	unfreeze_world()
	flush_race_log()
	save_frame_stats()
	bay.hide()
	sun.show()
	camera.environment = null
	reset_trackside()
	# The car is chosen before the grid is built: the plans, aero zones and fuel follow it.
	hybrid_cars = hybrid_forced or bool(online_setup.get("hybrid",profile.options.hybrid))
	configure_grid()
	cars[0].set_parts_batched(not _is_headless)
	if is_instance_valid(track): plan_rivals()
	mode = kind
	race_laps = int(online_setup.get("laps",profile.options.laps))
	override_offer = -1.0
	online.before_grid()
	menu.mode = mode
	menu.visible = false
	menu.notice = ""
	menu.backdrop.color = Color("#0a0d1280")
	hud.visible = true
	session_active = true
	get_tree().paused = false
	apply_frame_limit()
	if wet and not rain_voice.playing and DisplayServer.get_name()!="headless": rain_voice.play()
	update_music()
	start_ambience()
	reset_grid()
	begin_player_race_record()
	mark_running_round()
	online.after_grid()

func reset_grid() -> void:
	_spectator_order = []
	_player_hud_order = []
	override_offer = -1.0
	restart_stations.clear()
	restart_tyres = false
	menu.restart_note = ""
	player_race_start.clear()
	menu.final_player_result = {}
	menu.new_records = []
	menu.driver_of_the_day = {}
	driver_of_the_day_finalized = false
	race_grid_positions.clear()
	radio.reset()
	gap_trends.clear()
	countdown_total = 3.0+(start_rng.randf_range(0.2,1.2) if mode=="race" or mode=="sprint" else 0.0)
	countdown_total = float(online_setup.get("countdown",countdown_total))
	countdown = countdown_total
	grid_intro = GRID_SHOT if session_active and mode in ["race","sprint"] else 0.0
	var local_race := session_active and mode=="race" and not watching() and not online.shared_race() and online_setup.is_empty()
	formation = local_race and profile.options.formation
	formation_time = 0.0
	manual_start = local_race and profile.options.manual_launch
	launch_armed = false
	cooling_lap = false
	reset_weather()
	# Use fixed conditions for timed comparisons and school targets.
	surface_map = Evolution.new(track) if session_active and mode in ["race","sprint","qualify"] else null
	if surface_map==null:
		for material: ShaderMaterial in track.pavement_materials.values():
			material.set_shader_parameter("lap_metres",0.0)
			material.set_shader_parameter("evolution",null)
			material.set_shader_parameter("residue",null)
	for car in car_pool:
		car.surface_map = surface_map
		car.wind = track.wind
	reaction = -1.0
	throttle_at_out = false
	start_reported = mode!="race" or spectate
	winner_told = false
	crash_car = 0
	set_driver_aids()
	passes.clear()
	lap_trace = PackedFloat32Array()
	session_trace = PackedFloat32Array()
	trace_lap = -1
	delta = NAN
	trial_reference = PackedFloat32Array()
	trial_reference_best = 0.0
	telemetry.reset()
	watch_car = 0
	watch_order = []
	hear_from(0)
	log_lap_seen = 0
	log_slide = 0.0
	log_ticks = 0
	log_hot = 0.0
	telemetry_reference = {}
	ghost.visible = false
	replay.clear()
	menu.graph = {}
	if mode=="trial" and not wet:
		var saved: PackedFloat32Array = profile.best_traces.get(profile.record_key(profile.circuit),PackedFloat32Array())
		if profile.best>0 and saved.size()>=floori(track.length_m/TRACE_BIN)-2:
			trial_reference = saved.duplicate()
			trial_reference_best = profile.best
			if Telemetry.valid(profile.best_telemetry.get(profile.record_key(profile.circuit)),track.length_m):
				telemetry_reference = profile.best_telemetry[profile.record_key(profile.circuit)].duplicate(true)
	spark_pairs.clear()
	elapsed = 0
	finished = false
	frozen_result = 0
	classification_clock = 0
	awarded = false
	judged.clear()
	results.clear()
	clocks.clear()
	input_steer = 0
	rival_bias.fill(0.0)
	lap_pace.fill(1.0)
	pressure.fill(0.0)
	rejoining.fill(0)
	clear_time.fill(0.0)
	defended.fill(-1)
	pass_side.fill(0.0)
	passing.fill(-1)
	cover_lane.fill(0.0)
	defend_until.fill(0.0)
	# Restarting during a lock or slide must restore the aids that mistake disabled.
	for i in range(cars.size()):
		if is_ai(i): end_mistake(i)
	mistake_kind.fill(-1)
	mistake_timer.fill(-1.0)
	next_roll.fill(-INF)
	mistakes.fill(0)
	# The randomized start varies offline races without drawing another start
	# or weather value. Shared grids retain the same seeds on every machine.
	var variation := start_rng.state if online_setup.is_empty() else 0
	mistake_rng.seed = 404 ^ variation
	qualifying_done.fill(false)
	qualifying_final = false
	qualifying_done_at = -1.0
	qualifying_clock = 0.0
	qualifying_times.clear()
	pit_phase.fill(0)
	remote_pitting.clear()
	pit_called.fill(false)
	pit_timer.fill(0.0)
	pit_total.fill(PIT_SERVICE)
	pit_extra.fill(0.0)
	pit_delay.fill(0.0)
	pit_slow_wheel.fill(-1)
	pit_wing.fill(0)
	pit_retire.fill(0)
	called_heat.fill(0.0)
	# Each computer in a shared race times the stops and breaks down only the cars it drives, so
	# this luck need not agree between them.
	var luck := variation if online_setup.is_empty() else randi()
	pit_rng.seed = 2611 ^ luck
	fault_rng.seed = 733 ^ luck
	draw_luck()
	tyre_metres.fill(0.0)
	pace_rng.seed = 2026 ^ variation
	clear_banner()
	effects.clear()
	control.reset()
	stop_rumble()
	var solo := mode=="trial" or mode=="qualify" or mode=="school"
	var award_eligible := session_active and mode=="race" and online.role==Online.Role.OFF and online_setup.is_empty()
	for i in range(cars.size()):
		var car := cars[i]
		var enabled := not solo or i==0
		car.visible = enabled
		# Prepare the particle resources on the grid, before anyone brakes or hits a kerb.
		if session_active and enabled:
			effects.dust_for(car)
			if wet or rain_change_at>=0.0: effects.spray_for(car)
		# A car driven at another computer is moved by the states received for it, with no
		# gravity of its own; it can still be pushed (Car.chase()).
		car.freeze = not enabled
		car.gravity_scale = 0.0 if drivers[i]==Driver.REMOTE else 1.0
		car.collision_layer = 2 if enabled else 0
		car.collision_mask = 3 if enabled else 0
		car.stop_audio()
		var slot := grid_slot(i)
		if award_eligible: race_grid_positions.append(cars.size()-slot)
		slot = start_slot(i)
		var station := Track.grid_station(slot)
		var offset := -2.4 if posmod(slot,2)==0 else 2.4
		if mode=="trial" and i==0:
			station = Track.LINE-12
			offset = 0
		if mode=="qualify" and i==0:
			station = qualifying_start()
			offset = track.line_at(station)
		if mode=="school" and i==0:
			station = challenges[school_index].start
			offset = track.line_at(station)
		car.place(track.road(station,offset),track.direction(station),station,offset,track.surface_up(station))
		if drivers[i]==Driver.REMOTE:
			# It waits on its grid slot until states arrive for the new session.
			remotes[i] = RemoteDriver.new()
			remotes[i].push(car.snapshot(race_clock()))
		var times := PackedFloat32Array()
		# A car that starts behind the 0 m mark has yet to pass it, so it has no times.
		times.resize(maxi(floori(station/GAP_BIN)+1,0))
		times.fill(0.0)
		passes.append(times)
		# Races start with fuel for the distance and new tyres; other sessions carry a
		# light, fixed load and do not wear tyres, so their lap times compare.
		# On a wet road every car starts on the rain tyre that suits it, the player too when a
		# slick was chosen. A race starts after a formation lap, a little below the tyres'
		# window; other sessions start on warm tyres.
		car.wetness = wetness
		car.line_wetness = line_wetness
		# The driver runs their own setup for this circuit; the rivals run the circuit's usual one.
		car.set_setup(player_setup() if i==0 and not spectate else track.default_setup())
		# The 2026 hybrid power unit and active aero, while they are being built: off unless
		# hybrid_cars is set. The hybrid starts with fuel for its own consumption at the circuit.
		car.set_hybrid(hybrid_cars,mode in ["qualify","trial"])
		car.set_active_aero(hybrid_cars)
		var lap_fuel := track.hybrid_fuel_per_lap(track.speed_limits) if hybrid_cars else FUEL_PER_LAP_KG
		car.curb_at_contact = track.curb_at_contact
		car.road_profile = track.profile_edges
		car.boundaries = track.boundaries
		if mode=="race":
			var compound := int(profile.options.start_tyre) if i==0 and not spectate else Tyres.SOFT
			if i>0 and i%3==0 and race_laps>Tyres.estimated_laps(Tyres.SOFT): compound = Tyres.HARD
			if Tyres.is_slick(compound): compound = suited_tyre(compound)
			car.prepare(lap_fuel*(race_laps*FUEL_MARGIN+FUEL_SPARE_LAPS),lap_fuel/track.length_m,WEAR_PER_LAP/track.length_m,compound)
			car.set_tyre_temperature(Tyres.window_centre(compound)-FORMATION_BELOW)
		else:
			car.prepare(lap_fuel,0.0,0.0,suited_tyre(Tyres.SOFT))
			car.set_tyre_temperature(Tyres.window_centre(car.compound))
		# The player starts a qualifying session or time trial in Qualifying mode; prepare() leaves
		# every other car in Balanced.
		if car.power_unit and i==0 and mode in ["qualify","trial"]: car.power_unit.mode = Car.PowerUnit.Mode.QUALIFYING
		next_compound[i] = car.compound
		var clock := Timing.new()
		clock.sector_splits = track.sector_splits
		clock.last_legal = station
		clocks.append(clock)
	if mode=="qualify":
		qualifying_queue.clear()
		for i in range(1,cars.size()): qualifying_queue.append(i)
		for k in range(qualifying_queue.size()-1,0,-1):
			var j := qualifying_rng.randi_range(0,k)
			var swap := qualifying_queue[k]
			qualifying_queue[k] = qualifying_queue[j]
			qualifying_queue[j] = swap
	refresh_guide()
	camera_direction = track.direction(cars[0].s)
	update_camera(1.0,true)
	refresh_hud()
	if has_player_radio() and not formation: radio.grid_plan()
	if session_active: warmup.run(self)

# The session's clock for car states: elapsed once the lights are out, and before that negative,
# counting up through the grid shot and the lights, so that the clocks of two computers can be
# matched before the start.
func race_clock() -> float:
	return elapsed-countdown-grid_intro

# Before the lights go out: moves the start so that race_clock() reads this now. Online, a
# player's computer starts with the host's.
func set_start_clock(clock: float) -> void:
	if countdown<=0: return
	var left := maxf(-clock,0.001)
	countdown = minf(countdown_total,left)
	grid_intro = maxf(0.0,left-countdown_total)

# A race joined to watch where its clock stands: before the lights, or part way through.
func join_clock(clock: float) -> void:
	if clock<0.0:
		set_start_clock(clock)
		return
	grid_intro = 0.0
	countdown = 0.0
	elapsed = clock
	start_reported = true

# Watching, the clock is set again to the host's: each car's states are then drawn by the new
# clock at once, rather than easing over to it.
func watch_clock(clock: float) -> void:
	if countdown>0:
		set_start_clock(clock)
	else:
		elapsed = maxf(clock,0.0)
	for remote in remotes: if remote!=null: remote.forget_lag()

# Watching a race no one drives at this computer: the host's online, or spectating one here.
func watching() -> bool:
	return spectate or bool(online_setup.get("watch",false))

func has_player_radio() -> bool:
	return session_active and mode=="race" and player_drives(0) and not watching()

# A car's place on the grid, counted from the front: its number, or after qualifying its place.
func grid_slot(i: int) -> int:
	if mode=="race" and grid_order.size()==cars.size(): return cars.size()-1-grid_order.find(i)
	return i

# The painted slot a car starts from: fields larger than six extend back from the front rows.
func start_slot(i: int) -> int:
	return painted_slot(grid_slot(i))

func painted_slot(place: int) -> int:
	return place-2*ceili((cars.size()-6)/2.0)

func start_station(i: int) -> float:
	return Track.grid_station(start_slot(i))

func end_formation() -> void:
	formation = false
	for i in range(cars.size()):
		var car := cars[i]
		var station := start_station(i)
		var offset := -2.4 if posmod(start_slot(i),2)==0 else 2.4
		car.place(track.road(station,offset),track.direction(station),station,offset,track.surface_up(station))
		car.repair_all()
		car.punctured.fill(false)
		car.brake_wear = 0.0
		car.wear.fill(0)
		car.flat_spot.fill(0)
		car.debris.fill(0)
		car.stones.fill(0)
		car.collision_layer = 2
		car.collision_mask = 3
		if car.power_unit: car.power_unit.reset()
	spark_pairs.clear()
	effects.clear()
	input_steer = 0
	update_camera(1.0,true)
	if has_player_radio(): radio.grid_plan()

# After a red flag the cars still racing line up on the grid in the order race control took,
# repaired and on new tyres, for another standing start. Penalties, strikes and fuel stay as
# they were, and a lapped car stays that many laps behind.
func red_flag_restart() -> void:
	override_offer = -1.0
	var order := control.red_order.filter(func(i: int) -> bool: return not clocks[i].out_of_race())
	var behind := {}
	var lap := 0
	for i: int in order:
		behind[i] = maxi(0,floori((control.red_distance[order[0]]-control.red_distance[i])/track.length_m))
		lap = maxi(lap,clocks[i].lap+behind[i])
	for i in range(cars.size()):
		if order.has(i): continue
		var wreck := cars[i]
		wreck.visible = false
		wreck.freeze = true
		wreck.collision_layer = 0
		wreck.collision_mask = 0
		wreck.stop_audio()
	if order.is_empty():
		effects.clear()
		return
	restart_stations.clear()
	# The crews repair the cars before the restart, and find what was about to break.
	fault_at.fill(INF)
	for place in range(order.size()):
		var i: int = order[place]
		var car := cars[i]
		var slot := painted_slot(cars.size()-1-place)
		var target: int = lap-behind[i]
		var station := Track.grid_station(slot)+target*track.length_m
		var offset := -2.4 if posmod(slot,2)==0 else 2.4
		var laps_left := race_laps-target
		var compound := suited_tyre(Tyres.SOFT if laps_left<=Tyres.estimated_laps(Tyres.SOFT) else Tyres.HARD)
		if i==0 and player_drives(0) and pit_called[0] and tyre_suits(next_compound[0]): compound = next_compound[0]
		reset_rival_focus(i)
		end_mistake(i)
		car.place(track.road(station,offset),track.direction(station),station,offset,track.surface_up(station))
		car.repair_all()
		car.brake_wear = 0.0
		car.fit_new_tyres(compound)
		car.collision_layer = 2
		car.collision_mask = 3
		if car.power_unit: car.power_unit.reset()
		clocks[i].restart_in_lap(target,station,elapsed)
		restart_stations[i] = station
		var marks := floori(station/GAP_BIN)+1
		var times := passes[i]
		while times.size()>maxi(marks,0): times.remove_at(times.size()-1)
		while times.size()<marks: times.append(elapsed)
		passes[i] = times
	pit_phase.fill(0)
	pit_called.fill(false)
	pit_timer.fill(0.0)
	pit_wing.fill(0)
	pit_retire.fill(0)
	tyre_metres.fill(0.0)
	passing.fill(-1)
	pass_side.fill(0.0)
	defended.fill(-1)
	defend_until.fill(0.0)
	cover_lane.fill(0.0)
	rival_bias.fill(0.0)
	pressure.fill(0.0)
	rejoining.fill(0)
	clear_time.fill(0.0)
	judged.clear()
	spark_pairs.clear()
	effects.clear()
	clear_banner()
	control.ready_to_restart(clocks[order[0]].lap)
	countdown_total = 3.0+start_rng.randf_range(0.2,1.2)
	countdown = countdown_total
	grid_intro = GRID_SHOT
	manual_start = player_drives(0) and not watching() and profile.options.manual_launch
	launch_armed = false
	input_steer = 0
	update_camera(1.0,true)
	mark_running_round()
	if not player_drives(0) or watching() or not order.has(0): return
	radio.pending_calls.clear()
	radio.reset_gap_trend()
	clear_hold()
	radio.dismiss()
	stop_rumble()
	restart_tyres = true
	var left := race_laps-clocks[0].lap
	menu.restart_note = "Red flag. You restart P%d with %d %s to go. Your car is repaired and has new %s tyres. Choose others, or keep them." % [order.find(0)+1,left,"lap" if left==1 else "laps",Tyres.NAMES[cars[0].compound]]
	get_tree().paused = true
	menu.show_page("pit_tyres")

# The race clock stays stopped. Keep grid order by staggering departure and
# matching the car ahead, then seat the field in its assigned boxes.
func drive_formation(dt: float) -> void:
	formation_time += dt
	for i in range(cars.size()):
		var car := cars[i]
		update_progress(i,dt)
		if track.acoustics!=null: car.wind = track.wind*track.acoustics.exposure_at(car.s)
		var rank := cars.size()-1-grid_slot(i)
		var speed := minf(35.0,track.target_speed(car.s+car.speed*0.45)*0.76)
		if rank>0:
			var ahead := cars[grid_order[rank-1] if grid_order.size()==cars.size() else i+1]
			speed = minf(speed,maxf(0.0,ahead.speed+(ahead.s-car.s-10.0)*0.65))
		if formation_time<rank*0.28: speed = 0.0
		var look := clampf(5.0+car.speed*0.4,6,22)
		var lane := track.line_at(car.s+look)*0.65
		var aim := car.to_local(track.road(car.s+look,lane))
		var command := driver(dt) if i==0 else Vector3(car.aim_turn(atan2(-aim.x,aim.z)),0.65,0)
		command.y = minf(command.y,clampf((speed-car.speed)*0.45,0,1))
		command.z = maxf(command.z,clampf((car.speed-speed)*0.3,0,1))
		var fuel_rate := car.burn_per_metre
		car.burn_per_metre = 0.0
		var cam_pos := camera.global_position
		car.drive(command.x,command.y,command.z,dt,false,car.global_position.distance_squared_to(cam_pos))
		car.burn_per_metre = fuel_rate
		effects.update_car(car,cam_pos)
		if DisplayServer.get_name()!="headless": car.update_audio(car.curb_beside,dt,int(profile.options.camera)!=DrivingView.Mount.CHASE,cam_pos,cars[watch_car].linear_velocity)
	update_wind(dt)
	if cars[0].s>=start_station(0)+track.length_m-3.0: end_formation()

func launch_input(command: Vector3, pedals_in: Vector3, dt: float) -> Vector3:
	var car := cars[0]
	if countdown>0:
		launch_armed = pedals_in.z>0.65
		car.clutch = 0.0
		command = Vector3(0,pedals_in.y if launch_armed else 0.0,1)
	else:
		if not launch_armed:
			car.clutch = 0.0
			launch_armed = pedals_in.z>0.65
			return Vector3(0,0,1)
		car.clutch = move_toward(car.clutch,1.0-pedals_in.z,dt*6.0)
		command.z = 0.0
		if reaction<0 and car.clutch>0.05: reaction = since_start()
		if car.clutch>=1 or car.speed>12:
			manual_start = false
			car.clutch = 1.0
	car.launch_rpm = move_toward(car.launch_rpm,command.y*Car.LIMITER_RPM*(1.0-car.clutch),dt*17000.0)
	if not manual_start: car.launch_rpm = 0.0
	return command

func end_return() -> void:
	cooling_lap = false
	pit_phase[0] = 0
	finish_reveal = elapsed

func player_entered_pits() -> bool:
	var car := cars[0]
	return track.inside_pit_entry(car.s,car.lane) and car.linear_velocity.dot(track.direction(car.s))>0.0

func return_input(dt: float) -> Vector3:
	var car := cars[0]
	# The finish line can be crossed while driving through or leaving a box.
	if pit_phase[0] in [3,PIT_THROUGH]:
		update_pit(0,dt)
		if pit_phase[0]!=0: return pit_input(0)
	var remaining := return_entry-car.s
	if pit_phase[0]==0:
		if remaining < -track.pit_taper:
			return_entry += track.length_m
		elif remaining<=0.0 and player_entered_pits():
			pit_phase[0] = 1
	if pit_phase[0]==1:
		if remaining+box_of(0)<1.5 and car.speed<2.0 or remaining+box_of(0)< -3.0:
			end_return()
			return Vector3(0,0,1)
		return pit_input(0)
	return driver(dt)

# Start the reaction clock and set the speed for rolling school starts.
func lights_out() -> void:
	reaction = -1.0
	throttle_at_out = driver(0.0).y>0.5
	control.started_at = elapsed
	# Places gained count from the first start, not from a restart after a red flag.
	if restart_stations.is_empty(): start_place = ordered_grid().find(0)+1
	if mode=="school" and challenges[school_index].speed>0:
		cars[0].launch_at(challenges[school_index].speed)

func lit_lamps() -> int:
	if countdown<=0: return 0
	return clampi(floori((countdown_total-countdown)/LAMP_STEP),0,5)

# Each car's race time at every GAP_BIN metres it covers for the first time.
func record_passes(i: int, previous: float, dt: float) -> void:
	var s := cars[i].s
	var times := passes[i]
	if times.size()*GAP_BIN<=s and s>previous:
		passes[i] = PackedFloat32Array()
		while times.size()*GAP_BIN<=s:
			var mark := times.size()*GAP_BIN
			var when := elapsed-dt+dt*clampf((mark-previous)/(s-previous),0.0,1.0)
			times.append(when if times.is_empty() else maxf(when,times[times.size()-1]))
		passes[i] = times

static func time_at(times: PackedFloat32Array, distance: float, bin: float) -> float:
	var k := floori(distance/bin)
	if k<0 or k+1>=times.size(): return NAN
	return lerpf(times[k],times[k+1],distance/bin-k)

# Seconds from the car ahead to the car behind it, or NAN when unknown. Within one bin, and for
# a moving car still behind the 0 m mark, there is no pass time yet: the gap is then the distance
# at the following car's speed.
func gap_seconds(leader: int, follower: int) -> float:
	var when := time_at(passes[leader],cars[follower].s,GAP_BIN)
	if not is_nan(when): return elapsed-when
	var metres := maxf(0.0,cars[leader].s-cars[follower].s)
	var speed := cars[follower].speed
	return metres/maxf(speed,1.0) if metres<GAP_BIN*2.0 or (cars[follower].s<0.0 and speed>8.0) else NAN

# The cars ahead and behind in race order as [text, rival, seconds]: how far up the road the one
# ahead is and how far down it the one behind. The leader's first row has no rival.
func gap_rows(order: Array[int]) -> Array:
	var place := order.find(0)
	var rows := []
	if place==0: rows.append(["LEADING",-1,NAN])
	else:
		var ahead := order[place-1]
		var gap := gap_seconds(ahead,0)
		if not is_nan(gap): rows.append(["AHEAD  "+driver_name(ahead).to_upper(),ahead,gap])
	if place+1<order.size():
		var behind := order[place+1]
		if not clocks[behind].out_of_race() and cars[behind].visible:
			var gap := gap_seconds(0,behind)
			if not is_nan(gap): rows.append(["BEHIND  "+driver_name(behind).to_upper(),behind,gap])
	return rows

# How each gap has moved, by rival: [seconds, when they were read, direction]. The colour follows
# the last change of GAP_STEP seconds and goes once the gap has held for GAP_HOLD seconds.
const GAP_STEP := 0.1
const GAP_HOLD := 20.0
var gap_trends := {}

# Green while the gap changes in the player's favour, red while it changes against them.
func gap_color(rival: int, seconds: float, ahead: bool) -> Color:
	if not gap_trends.has(rival): gap_trends[rival] = [seconds,elapsed,0.0]
	var trend: Array = gap_trends[rival]
	var change: float = seconds-trend[0]
	if absf(change)>=GAP_STEP: gap_trends[rival] = [seconds,elapsed,signf(change)]
	elif elapsed-trend[1]>GAP_HOLD: gap_trends[rival] = [seconds,elapsed,0.0]
	var direction: float = gap_trends[rival][2]
	if direction==0.0: return hud.CREAM
	return hud.AHEAD_GREEN if (direction<0.0)==ahead else hud.BEHIND_RED

func show_live_gaps(order: Array[int]) -> void:
	var rows := gap_rows(order)
	var shown := []
	var rivals := []
	for row in rows:
		rivals.append(row[1])
		shown.append([row[0],"" if row[1]<0 else "%.1f S" % row[2],hud.CREAM if row[1]<0 else gap_color(row[1],row[2],order.find(row[1])<order.find(0))])
	for rival in gap_trends.keys():
		if not rivals.has(rival): gap_trends.erase(rival)
	hud.show_gap_rows(shown)

# Race log: one line per player lap in user://race_log.txt (tyre wear and temperature, grip,
# damage, fuel, road water, contacts), to see why a lap felt different. Not written when the
# profile does not persist.
const RACE_LOG := "user://race_log.txt"
var log_slide := 0.0
var log_ticks := 0
var log_hot := 0.0

var log_lap_seen := 0

# Every tick of a race: gathers the lap's slide and peak tyre heat, and logs a lap when the
# player starts the next one.
func watch_race_lap() -> void:
	var lap: int = clocks[0].lap
	if lap!=log_lap_seen:
		if log_lap_seen>=1: log_lap("lap %d" % log_lap_seen)
		log_lap_seen = lap
	for k in range(4):
		log_slide += cars[0].wheel_slide[k]
		log_hot = maxf(log_hot,cars[0].tyre_temp[k])
	log_ticks += 4

func log_lap(tag: String) -> void:
	if not profile.persist or cars.is_empty(): return
	var car := cars[0]
	var clock := clocks[0]
	var text := "%s  %s  time %s%s  wear %.2f/%.2f/%.2f/%.2f  temp %d/%d/%d/%d (peak %d)  tyre grip %.3f  mean slide %.2f  fuel %.1f kg  road water %.2f line %.2f  wing %.2f floor %.2f punctured %s  contacts %d  recoveries %d" % [
		profile.circuit,tag,Profile.clock_time(clock.last_lap),"" if clock.last_was_valid else " (invalid)",
		car.wear[0],car.wear[1],car.wear[2],car.wear[3],car.tyre_temp[0],car.tyre_temp[1],car.tyre_temp[2],car.tyre_temp[3],log_hot,
		car.tyre_grip(),log_slide/maxf(log_ticks,1),car.fuel,wetness,line_wetness,car.front_wing,car.floor_damage,str(car.punctured),car.car_contacts,clock.recoveries]
	race_log_buffer.append(text)
	log_slide = 0.0
	log_ticks = 0
	log_hot = 0.0

# Times each frame driven, for the recorded frame rates. Left out: menus, loads, replays, the
# countdown and the time after the flag, and a window without focus, which runs at 12 FPS.
func record_frame() -> void:
	if not frame_stats.enabled: return
	if not session_active or countdown>0 or grid_intro>0 or finished or menu.visible or not window_focused \
		or warmup.busy or circuit_loading or replay.playing or podium.playing or world_frozen or cars.is_empty():
		frame_stats.skip()
		return
	if frame_stats.is_open and (frame_stats.setting.wet!=wet or frame_stats.setting.night!=night): close_frame_stats()
	if not frame_stats.is_open:
		frame_stats.open({"circuit":track.circuit_id,"detail":int(profile.options.detail),
			"gpu":RenderingServer.get_video_adapter_name(),"size":DisplayServer.window_get_size(),
			"limit":int(profile.options.frame_limit),"cars":cars.size(),"night":night,"wet":wet},
			track.corner_starts(),track.length_m,Track.LINE,track.sector_splits)
	frame_stats.record(cars[watch_car].s)

func close_frame_stats() -> void:
	profile.add_frames(frame_stats.take())

func save_frame_stats() -> void:
	close_frame_stats()
	profile.save_frames_async()

func flush_race_log() -> void:
	if race_log_buffer.is_empty() or not profile.persist:
		race_log_buffer.clear()
		return
	var stored := FileAccess.open(RACE_LOG,FileAccess.READ_WRITE if FileAccess.file_exists(RACE_LOG) else FileAccess.WRITE)
	if stored!=null:
		stored.seek_end()
		for line in race_log_buffer:
			stored.store_line(line)
		stored.close()
	race_log_buffer.clear()

# The player's lap time at every TRACE_BIN metres, and the delta to the best lap's.
func record_lap(previous: float, dt: float) -> void:
	var clock := clocks[0]
	delta = NAN
	if clock.lap<1: return
	if clock.lap!=trace_lap:
		var best_so_far := trace_lap>=1 and clock.last_was_valid and clock.last_lap>0 and is_equal_approx(clock.last_lap,clock.session_best)
		if best_so_far:
			session_trace = lap_trace
		telemetry.next_lap(clock.lap,best_so_far)
		trace_lap = clock.lap
		lap_trace = PackedFloat32Array([0.0])
	var base := Track.LINE+(clock.lap-1)*track.length_m
	var d := cars[0].s-base
	var before := previous-base
	telemetry.record(cars[0],d,before,track.length_m)
	while lap_trace.size()*TRACE_BIN<=d and d>before:
		var mark := lap_trace.size()*TRACE_BIN
		var crossing := elapsed-dt+dt*clampf((mark-before)/(d-before),0.0,1.0)
		lap_trace.append(maxf(crossing-clock.lap_start,lap_trace[lap_trace.size()-1]))
	var reference := best_trace()
	if clock.valid and reference.size()>0:
		var then := time_at(reference,d,TRACE_BIN)
		if not is_nan(then): delta = (elapsed-clock.lap_start)-then

# The Time Trial ghost drives the lap the delta is measured against: the saved personal best,
# or this session's best lap until there is one, from its start at each crossing of the line.
func update_ghost() -> void:
	var clock := clocks[0]
	var player := cars[0]
	if mode!="trial" or not profile.options.ghost or clock.lap<1 or finished:
		ghost.visible = false
		return
	ghost.learn_ride(track,player,player.s,player.lane)
	var times := best_trace()
	var saved: PackedFloat32Array = profile.best_traces.get(profile.record_key(profile.circuit),PackedFloat32Array())
	var data: Dictionary = profile.best_telemetry.get(profile.record_key(profile.circuit),{}) if saved.size()>=floori(track.length_m/TRACE_BIN)-2 else telemetry.best
	ghost.set_team(team_ids[0])
	var start := Track.LINE+(clock.lap-1)*track.length_m
	ghost.follow(track,times,TRACE_BIN,data.get("lane",PackedFloat32Array()),Telemetry.BIN,elapsed-clock.lap_start,start,player)

# The saved personal-best lap when it covers this circuit, otherwise this session's best lap.
func best_trace() -> PackedFloat32Array:
	var saved: PackedFloat32Array = profile.best_traces.get(profile.record_key(profile.circuit),PackedFloat32Array())
	if saved.size()>=floori(track.length_m/TRACE_BIN)-2: return saved
	return session_trace

func driver_name(i: int) -> String:
	if shown_names.has(i): return shown_names[i]
	return profile.shown_name() if i==0 and not spectate else Teams.driver(driver_ids[i])

# A car's driver name as the race engineer says it.
func spoken_name(i: int) -> String:
	var said: String = spoken_names.get(i,"")
	return said if said!="" else Teams.spoken(driver_name(i))

# The text as the race engineer says it: every driver name in it in its spoken form.
func speech_text(text: String) -> String:
	var names := {}
	for i in range(cars.size()):
		var shown := driver_name(i)
		var said := spoken_name(i)
		if said!=shown and shown!="": names[shown] = said
	return Teams.speech_text(text,names)

# Driving school: three challenges built from the circuit's own corners and the player's plan.
func build_challenges() -> void:
	refresh_guide()
	var corners := track.slow_corners(player_plan)
	if corners.is_empty(): corners.append(Track.LINE+track.length_m*0.25)
	challenges.clear()
	add_challenge("First corner","Brake at the boards","Standing start. Brake at the marker boards and carry speed out of the first corner.",Track.LINE-12.0,false,corners[0]+80.0)
	var first := corners[mini(1,corners.size()-1)]
	var last := corners[mini(3,corners.size()-1)]
	add_challenge("Corner sequence","Link the corners","Rolling start. Brake in a straight line, turn in late and use all the road on the way out.",first-140.0,true,last+80.0)
	add_challenge("Clean lap","One clean lap","Rolling start. One full lap without leaving the track.",Track.LINE-60.0,true,Track.LINE-60.0+track.length_m)

func plan_speed(station: float) -> float:
	var n := player_plan.size()
	return player_plan[floori(fposmod(station,track.length_m)/Track.STEP)%n]

func add_challenge(title: String, cue: String, brief: String, start: float, rolling: bool, finish: float) -> void:
	var speed := plan_speed(start)*0.95 if rolling else 0.0
	var target := ceilf(track.estimate_run(player_plan,start,finish-start,speed)*SCHOOL_MARGIN*10.0)/10.0
	challenges.append({"title":title,"cue":cue,"brief":brief,"start":start,"speed":speed,"finish":finish,"target":target})

func open_school() -> void:
	if session_active: open_home()
	set_spectate(false)
	calm_air()
	set_weather(false)
	build_challenges()
	var bests := profile.school_times()
	menu.school_list = []
	for k in range(challenges.size()):
		var challenge := challenges[k]
		menu.school_list.append({"title":challenge.title,"brief":challenge.brief,"target":challenge.target,"best":bests[k]})
	if menu.page=="more": menu.open("school","school")
	else: menu.show_page("school")

func start_school(index: int) -> void:
	if session_active: open_home()
	set_spectate(false)
	calm_air()
	set_weather(false)
	build_challenges()
	school_index = clampi(index,0,challenges.size()-1)
	start_session("school")

func school_progress(previous: float, outside: bool, dt: float) -> void:
	var car := cars[0]
	var challenge := challenges[school_index]
	if outside or car.position.y<(track.pit_road(car.s,car.lane) if car.on_pit_route else track.road(car.s,car.lane)).y-1.0:
		end_school(false,"Off the track    ·    keep the car between the curbs")
	elif car.s>=challenge.finish:
		clocks[0].finished_at = elapsed-dt+dt*clampf((challenge.finish-previous)/maxf(car.s-previous,0.001),0.0,1.0)
		end_school(true)
	elif elapsed>challenge.target*2.0+5.0:
		end_school(false,"Out of time")

func end_school(completed: bool, reason := "") -> void:
	finished = true
	stop_rumble()
	var challenge := challenges[school_index]
	var t := clocks[0].finished_at
	var target: float = challenge.target
	var bests: Array = profile.school_times().duplicate()
	if completed and (bests[school_index]<=0 or t<bests[school_index]):
		bests[school_index] = t
		profile.school_best[profile.circuit] = bests
		profile.save_driver()
	if completed and t<=target: menu.summary = "Passed    ·    %s" % Profile.clock_time(t)
	elif completed: menu.summary = "Missed by %.2f s    ·    %s" % [t-target,Profile.clock_time(t)]
	else: menu.summary = reason
	menu.report = "Challenge %d    %s\nTarget    %s\nBest    %s" % [school_index+1,challenge.title,Profile.clock_time(target),Profile.clock_time(bests[school_index])]
	menu.school_next = school_index+1<challenges.size()
	menu.school_passed = completed and t<=target
	hud.visible = false
	get_tree().paused = true
	menu.show_page("results")

# Sparks fly where a car hits another car or a barrier at more than 4 m/s.
func contact_burst(body: Node, closing: float, car: Car) -> void:
	if not session_active or closing<4.0: return
	if not (body is Car or Car.is_barrier(body)): return
	# Spectating, the crash kept is the watched car's, and its replay follows that car.
	var followed := watch_car if spectate else 0
	if car==cars[followed] and closing>=HEAVY_HIT:
		replay.mark_crash()
		crash_car = followed
	var key :="%d %d" % [mini(car.get_instance_id(),body.get_instance_id()),maxi(car.get_instance_id(),body.get_instance_id())]
	if spark_pairs.has(key) and elapsed-float(spark_pairs[key])<0.3: return
	spark_pairs[key] = elapsed
	if closing>=HEAVY_HIT: cheer(car.global_position)
	var at := car.contact_point(body)+Vector3.UP*0.2
	effects.burst(at,car.linear_velocity,clampf((closing-4.0)/14.0,0.1,1.0))

# A wing that breaks off throws its carbon pieces, whatever the hit's sparks were.
func wing_debris(at: Vector3, car: Car) -> void:
	if not session_active: return
	effects.burst(at,car.linear_velocity,0.6)
	control.add_debris(at,car)

# The qualifying run starts at the slowest point of the last corner before the line.
func qualifying_start() -> float:
	if not is_nan(cached_qualifying_start): return cached_qualifying_start
	var slowest := Track.LINE-12.0
	var lowest := INF
	for back in range(60,420,2):
		var station := Track.LINE-float(back)
		var limit := track.target_speed(station)
		if limit<lowest-0.5:
			lowest = limit
			slowest = station
	cached_qualifying_start = slowest
	return slowest

# How much faster a qualifying lap is than the planned lap: with hybrid cars, by the ratio of the
# Qualifying map's lap to the Balanced map's (track.gd build_ers_maps); otherwise the same.
func qualifying_scale() -> float:
	if not hybrid_cars or track.ers_lap.size()<4: return 1.0
	var Mode = Car.PowerUnit.Mode
	return track.ers_lap[Mode.QUALIFYING]/track.ers_lap[Mode.BALANCED]

# Ends qualifying now. A rival that has not finished keeps its best clean lap so far, or is
# given an estimate from the planned lap and its pace.
func finish_qualifying() -> void:
	finished = true
	qualifying_final = true
	stop_rumble()
	if not qualifying_done[0]: qualifying_times[0] = clocks[0].session_best

	for i in range(1,cars.size()):
		if qualifying_done[i]: continue
		var best := clocks[i].session_best
		qualifying_times[i] = best if best>0 else track.estimate_lap()*qualifying_scale()*RIVAL_LAP_FACTOR/cars[i].pace*pace_variation(i,qualifying_rng)
	show_qualifying(true)
	if championship:
		menu.new_records = profile.commit_lap_records("qualify",championship_laps(),Time.get_unix_time_from_system())
		if not menu.new_records.is_empty(): profile.save_driver_async()
	hud.visible = false
	get_tree().paused = true
	menu.show_page("results")

# The grid from the laps set so far: timed cars by lap time, then the rest.
func show_qualifying(final: bool) -> void:
	grid_order.clear()
	for i in range(cars.size()): grid_order.append(i)
	grid_order.sort_custom(func(a: int,b: int) -> bool:
		var ta: float = qualifying_times.get(a,0.0)
		var tb: float = qualifying_times.get(b,0.0)
		if ta>0 and tb>0: return ta<tb
		if ta>0 or tb>0: return ta>0
		return a<b
	)
	var place := grid_order.find(0)+1
	var own: float = qualifying_times.get(0,0.0)
	menu.summary = "Grid position P%d%s    ·    %s" % [place,"" if final else " provisional",Profile.clock_time(own) if own>0 else "No valid lap"]
	var rows := PackedStringArray(["Pos\tDriver\tLap"+speed_headings()])
	for position in range(grid_order.size()):
		var i := grid_order[position]
		var t: float = qualifying_times.get(i,0.0)
		var shown := Profile.clock_time(t) if t>0 else "No time"
		if t<=0 and not final and not qualifying_done[i]: shown = "On track" if cars[i].visible else "In the pits"
		# The average is over the qualifying lap.
		rows.append("%d\t%s\t%s\t%s\t%s" % [position+1,driver_name(i),shown,kmh(clocks[i].top_speed),kmh(track.length_m/t if t>0 else 0.0,1)])
	menu.report = "\n".join(rows)

# The driver's qualifying is over: a clean lap, or a retirement. The car leaves the track and
# the provisional grid shows while the rivals finish their laps.
func player_qualified() -> void:
	qualifying_times[0] = clocks[0].session_best
	qualifying_done[0] = true
	qualifying_done_at = elapsed
	stop_rumble()
	park(0)
	if not qualifying_done.has(false):
		finish_qualifying()
		return
	show_qualifying(false)
	hud.visible = false
	menu.show_page("results")

# A rival has set a clean lap, or used its attempts: it leaves the track.
func rival_qualified(i: int) -> void:
	qualifying_times[i] = clocks[i].session_best
	qualifying_done[i] = true
	park(i)

func park(i: int) -> void:
	var car := cars[i]
	car.visible = false
	car.freeze = true
	car.collision_layer = 0
	car.collision_mask = 0
	car.stop_audio()

# Sends each rival out in turn once the start is clear, refreshes the provisional grid, and
# ends qualifying when everyone is done or the wait runs out.
func run_qualifying(dt: float) -> void:
	var station := qualifying_start()
	var lane := track.line_at(station)
	var spacing := FULL_FIELD_GAP if cars.size()>Teams.NAMES.size() else QUALIFYING_GAP
	var spot := track.road(station,lane)
	for k in range(qualifying_queue.size()):
		var i := qualifying_queue[k]
		var car := cars[i]
		if car.visible or qualifying_done[i] or elapsed<(k+1)*spacing: continue
		var clear := true
		for other in cars:
			if other.visible and other.global_position.distance_to(spot)<25.0: clear = false
		if not clear: break
		car.place(spot,track.direction(station),station,lane,track.surface_up(station))
		car.visible = true
		car.freeze = false
		car.collision_layer = 2
		car.collision_mask = 3
		car.set_tyre_temperature(Tyres.window_centre(car.compound))
		clocks[i].last_legal = station
		break
	if not qualifying_done[0]: return
	if not qualifying_done.has(false) or elapsed-qualifying_done_at>QUALIFYING_WAIT:
		finish_qualifying()
		return
	qualifying_clock += dt
	if qualifying_clock>=0.5:
		qualifying_clock = 0.0
		show_qualifying(false)

func stop_rumble() -> void:
	rumble = Vector2.ZERO
	if rumble_sent!=Vector2.ZERO:
		for device in Input.get_connected_joypads(): Input.stop_joy_vibration(device)
	rumble_sent = Vector2.ZERO

# Curbs buzz the weak motor, grass and impacts shake the strong one, and slides add to both.
func update_rumble() -> void:
	var car := cars[0]
	rumble = Vector2.ZERO
	if profile.options.vibration and countdown<=0 and not clocks[0].out_of_race() and not is_remote(0) and not spectate:
		var curb := 0
		var grass := 0
		for i in range(4):
			if not car.wheel_grounded[i]: continue
			if car.wheel_surface[i]==Car.CURB: curb += 1
			elif car.wheel_surface[i]==Car.GRASS: grass += 1
			elif car.wheel_surface[i]==Car.GRAVEL: grass += 2
		var moving := clampf(car.speed/20.0,0,1)
		rumble.x = minf(1.0,curb*0.16*moving+car.slipped*0.35*moving+car.front_scrub*0.13*moving+car.flat_strength*(0.25+0.19*sin(flat_phase)))
		rumble.y = minf(1.0,grass*0.10*moving+car.slipped*0.15*moving+car.impact+car.bump*0.55)
	rumble_age += 1
	if rumble==Vector2.ZERO:
		if rumble_sent!=Vector2.ZERO: stop_rumble()
		return
	if rumble.distance_to(rumble_sent)>0.06 or rumble_age>=6:
		rumble_age = 0
		rumble_sent = rumble
		for device in Input.get_connected_joypads():
			Input.start_joy_vibration(device,rumble.x,rumble.y,0.15)

func toggle_camera() -> void:
	grid_intro = 0.0
	profile.options.camera = (int(profile.options.camera)+1)%DrivingView.Mount.size()
	profile.save_driver()
	update_camera(1.0,true)

# Dry, rain, or rain by chance, as Weather asks; a session keeps its weather through restarts
# and from qualifying into the race.
func roll_weather() -> void:
	var choice := int(profile.options.weather)
	var rain_falls := choice==1 or (choice==2 and qualifying_rng.randf()<RAIN_CHANCE) or (choice==3 and qualifying_rng.randf()<0.5)
	session_air_offset = qualifying_rng.randf_range(-AIR_SPREAD_C,AIR_SPREAD_C)
	session_wind = Vector3.FORWARD.rotated(Vector3.UP,qualifying_rng.randf_range(0.0,TAU))*qualifying_rng.randf_range(0.0,MOST_WIND)
	set_weather(rain_falls)

# Usual temperature and still air, for the driving school's fixed targets.
func calm_air() -> void:
	session_air_offset = 0.0
	session_wind = Vector3.ZERO

# Gives the circuit and every car the session's air, and describes it for the start banner.
# The caller plans the speeds again.
func apply_air() -> void:
	if not is_instance_valid(track): return
	var usual := track.usual_temp_c if not is_nan(track.usual_temp_c) else 15.0-0.0065*track.altitude_m
	track.set_air(usual+session_air_offset-(RAIN_COOLING if wet else 0.0),session_wind)
	for car in car_pool:
		car.air_density = track.air_density
		car.wind = track.wind
	air_report = "Air %d °C" % roundi(track.air_temp_c)
	var strength := track.wind.length()
	if strength<0.5:
		air_report += " · still air"
		return
	var straight := track.direction(Track.LINE)
	var along := track.wind.dot(Vector3(straight.x,0,straight.z).normalized())/strength
	var kind := "tailwind" if along>0.7 else "headwind" if along< -0.7 else "crosswind"
	air_report += " · wind %d km/h, %s on the main straight" % [roundi(strength*3.6),kind]

# The session's air as text, so plans made for other air are not reused.
func air_key() -> String:
	if not is_instance_valid(track): return ""
	return "%.4f %.2f %.2f" % [track.air_density,track.wind.x,track.wind.z]

func set_weather(value: bool) -> void:
	session_wet = value
	set_raining(value)
	wetness = 1.0 if wet else 0.0
	line_wetness = wetness
	for car in car_pool:
		car.plan_grip = Car.WET_GRIP if wet else 1.0
		car.wetness = wetness
		car.line_wetness = line_wetness
	if is_instance_valid(track):
		track.set_wetness(wetness,line_wetness)
		apply_air()
		plan_rivals()

# Rain starts or stops: the sky, the falling rain and its sound. The water on the road follows
# over time.
func set_raining(value: bool, gradual := false) -> void:
	wet = value
	if not gradual: sky_wetness = float(wet)
	sky_update_time = 0.0
	apply_sky()
	rain.emitting = wet
	rain.visible = wet
	if wet and session_active and not rain_voice.playing and DisplayServer.get_name()!="headless": rain_voice.play()
	elif not wet: rain_voice.stop()

# Commit the field together after driving so car order cannot change grip in a tick.
func update_surface(dt: float) -> void:
	for i in range(cars.size()):
		var car := cars[i]
		if not car.visible or pit_phase[i]!=0 or car.speed<1.0:
			car.last_surface_s.fill(INF)
			continue
		var remote := is_remote(i)
		var pose := car.global_transform if remote else Transform3D.IDENTITY
		for w in range(4):
			var offset: Vector3
			var station: float
			if remote:
				# The remote snapshot carries suspension extension but no tyre forces.
				var wheel := car.wheel_nodes[w].position
				if wheel.y<=Car.MOUNTS[w].y-Car.SPRING_LENGTH+0.001:
					car.last_surface_s[w] = INF
					continue
				offset = pose.basis*wheel
				station = car.wheel_station(offset)
			else:
				if not car.wheel_grounded[w] or car.wheel_surface[w]!=Car.ROAD:
					car.last_surface_s[w] = INF
					continue
				station = car.contact_station[w]
			var previous := car.last_surface_s[w]
			car.last_surface_s[w] = station
			if station<=previous or station-previous>Evolution.ROW_METRES: continue
			var row := floori(station*surface_map.rows_per_metre)
			if row==floori(previous*surface_map.rows_per_metre): continue
			if not remote: offset = car.wheel_contact[w]-car.global_position
			var lane := car.lane+offset.dot(car.road_right)
			var depth := car.wheel_water[w]
			if remote:
				depth = Evolution.water(surface_map.sample_at(station,lane,true),car.water_at(lane),wetness,surface_map.sampled_residue.g)
			var braking := 0.0 if remote else car.brake_pedal*smoothstep(1.0,18.0,-car.long_accel)
			var spin := 0.0 if remote or w<2 else smoothstep(0.12,0.75,car.slip_ratios[w])
			surface_map.cross_row(posmod(row,surface_map.rows),lane,0.3 if remote else car.wheel_slide[w],
				depth,car.speed,braking,spin,0.0 if remote else car.debris[w])
	surface_map.advance(dt,wet,wetness,true)

# Broad drying rates remain the forecast for strategy and the driving guide.
# Each contact adds local drainage and water cleared by earlier cars.
func update_weather(dt: float) -> void:
	if rain_change_at>=0.0 and elapsed>=rain_change_at:
		rain_change_at = -1.0
		set_raining(not wet,true)
		notify_driver("Rain starting" if wet else "Rain stopping · the line will dry first")
		if has_player_radio() and not finished and not clocks[0].out_of_race(): radio.rain_changed()
	if sky_wetness!=float(wet):
		sky_update_time += dt
		if sky_update_time>=0.1:
			sky_wetness = move_toward(sky_wetness,float(wet),sky_update_time/SKY_CHANGE_SECONDS)
			sky_update_time = 0.0
			apply_weather_light()
	if wet:
		wetness = minf(1.0,wetness+dt/RAIN_SOAK)
		line_wetness = minf(1.0,line_wetness+dt/RAIN_SOAK)
	else:
		wetness = maxf(0.0,wetness-dt/DRY_OFF_LINE)
		line_wetness = minf(wetness,maxf(0.0,line_wetness-dt/DRY_LINE))
	track.set_wetness(wetness,line_wetness)
	if aero_zones_wet_disabled and line_wetness<=STRAIGHT_MODE_WET:
		aero_zones_wet_disabled = false
		track.build_aero_zones()
	if roundi(line_wetness*20.0)!=guide_water_step: refresh_guide()

# Whether this compound suits the road's water now: any slick on a dry line.
func tyre_suits(compound: int) -> bool:
	var best := suited_tyre(Tyres.SOFT)
	return best==compound or (Tyres.is_slick(best) and Tyres.is_slick(compound))

# The rain tyre or slick that suits the road's racing line now, with a slick of the given kind.
func suited_tyre(slick: int) -> int:
	return Tyres.suited(line_wetness,slick)

# Each session starts in the weather rolled for it; with Weather on "Changing", a race may get
# one change of rain.
func reset_weather() -> void:
	if wet!=session_wet or sky_wetness!=float(session_wet): set_raining(session_wet)
	wetness = 1.0 if wet else 0.0
	line_wetness = wetness
	if is_instance_valid(track): track.set_wetness(wetness,line_wetness)
	rain_change_at = -1.0
	if mode=="race" and int(profile.options.weather)==3 and start_rng.randf()<CHANGE_CHANCE:
		rain_change_at = race_laps*track.estimate_lap()*start_rng.randf_range(CHANGE_FROM,CHANGE_TO)
	rain_change_at = float(online_setup.get("rain_change",rain_change_at))

# Time of day: Circuit (night only where the real race runs at night), Day or Night.
func refresh_night() -> void:
	var choice := int(profile.options.time_of_day)
	var circuit_night := is_instance_valid(track) and track.night_race
	night = choice==2 or (choice==0 and circuit_night)
	night = bool(online_setup.get("night",night))
	menu.night_circuit = circuit_night
	if is_instance_valid(track): track.set_night(night)
	apply_sky()

# Sun shadows need Standard or High graphics, a dry day and the sun itself.
func sun_shadows() -> bool:
	return profile.options.detail>=1 and not wet and not night

# The ground needs to know too: it lightens its baked shade where the real shadow also falls.
func cast_sun_shadows() -> void:
	sun.shadow_enabled = sun_shadows()
	if not is_instance_valid(track): return
	for mat: ShaderMaterial in track.ground_materials.values()+track.pavement_materials.values():
		mat.set_shader_parameter("cast_shadows",sun.shadow_enabled)

# The picture's grade: Filmic on Low, AgX on Standard+, plus selective Glow on High+.
const GRADE_EXPOSURE := 0.94
const GRADE_CONTRAST := 1.06
const GRADE_SATURATION := 0.98
const GRADE_EXPOSURE_HIGH := 0.98
const GRADE_CONTRAST_HIGH := 1.08
const GRADE_SATURATION_HIGH := 1.01

func apply_grade() -> void:
	if env==null: return
	var detail := int(profile.options.detail)
	var high := detail>=2
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if detail>=1 else Environment.TONE_MAPPER_FILMIC
	apply_daylight_grade(smoothstep(0.0,1.0,sky_wetness))
	env.glow_enabled = high
	if is_instance_valid(bay): bay.lighting.glow_enabled = high

# Leave the floodlights and rain at their original grade. Follow the sky
# transition so paint and vegetation do not jump when the first drops fall.
func apply_daylight_grade(blend: float) -> void:
	var high := int(profile.options.detail)>=2
	var daylight := 0.0 if night else 1.0-blend
	# Filmic reaches white sooner than AgX. Preserve cloud detail on Low.
	env.tonemap_white = 1.0+0.65*daylight if env.tonemap_mode==Environment.TONE_MAPPER_FILMIC else 1.0
	env.tonemap_exposure = (GRADE_EXPOSURE_HIGH if high else GRADE_EXPOSURE)+0.055*daylight
	env.adjustment_contrast = (GRADE_CONTRAST_HIGH if high else GRADE_CONTRAST)+0.05*daylight
	env.adjustment_saturation = (GRADE_SATURATION_HIGH if high else GRADE_SATURATION)+0.085*daylight
	if int(profile.options.detail)>=ULTRA:
		# Hold detail in sunlit paint. Fade back to the shared rain and night grade.
		env.tonemap_exposure -= 0.043*daylight
		env.adjustment_contrast += 0.028*daylight
		env.adjustment_saturation -= 0.073*daylight

func day_mood() -> Dictionary:
	return Track.CircuitLight.mood(track.circuit_id if is_instance_valid(track) else profile.circuit)

# Sky, ambient light, mist and the main light for the weather and time of day. At night the
# main light stands in for the floodlights: high overhead, warm white, with no single shadow,
# and dark mist hides what lies beyond their reach.
func apply_sky() -> void:
	if env==null: return
	apply_weather_light()
	air.set_shader_parameter("daylight",not night)
	if is_instance_valid(track):
		air.set_shader_parameter("has_backdrop",not track.backdrop().is_empty())
		air.set_shader_parameter("backdrop",track.backdrop_texture())
		air.set_shader_parameter("land_tint",track.land_tint)
		air.set_shader_parameter("city_tint",track.city_tint)
		air.set_shader_parameter("sea_tint",track.sea_tint)
	cast_sun_shadows()

func apply_weather_light() -> void:
	var blend := smoothstep(0.0,1.0,sky_wetness)
	apply_daylight_grade(blend)
	var daylight := 0.0 if night else 1.0-blend
	air.set_shader_parameter("clear_day",daylight)
	var mood := day_mood()
	if night:
		air.set_shader_parameter("zenith",Color("#080e20"))
		air.set_shader_parameter("horizon",Color("#172038").lerp(mood.lamp,0.045+12.0*mood.mist).lerp(Color("#403e43"),blend))
		env.ambient_light_color = Color("#9aa6c0")
		env.ambient_light_energy = lerpf(0.31,0.28,blend)
		env.ambient_light_sky_contribution = 0.2
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_light_color = Color("#0a0e15").lerp(Color("#151a21"),blend)
		env.fog_density = lerpf(mood.mist,0.0055+0.22*mood.mist,blend)
		env.fog_sky_affect = 0.0
		sun.rotation_degrees = Vector3(-72,-31,0)
		sun.light_color = mood.lamp
		sun.light_energy = lerpf(0.68,0.49,blend)
		sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	else:
		var horizon_col: Color = mood.horizon
		air.set_shader_parameter("zenith",mood.zenith.lerp(Color("#606e83"),blend))
		air.set_shader_parameter("horizon",horizon_col.lerp(Color("#b6bdc4"),blend))
		env.ambient_light_color = Color("#dce4f1").lerp(horizon_col,0.26).lerp(Color("#bfc8cc"),blend)
		env.ambient_light_energy = lerpf(0.405+mood.cover*0.215,0.50,blend)
		env.ambient_light_sky_contribution = lerpf(0.54,0.68,blend)
		# Rain brings mist. A dry day has haze that thickens with distance, so the land fades
		# into the horizon's colour where it meets the distant scenery in the sky.
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		var land: Color = track.land_tint if is_instance_valid(track) else horizon_col
		env.fog_light_color = horizon_col.lerp(land.darkened(0.18),0.20).lerp(Color("#9aa3a5"),blend)
		env.fog_density = lerpf(0.71/mood.visibility,0.0045,blend)
		env.fog_sky_affect = 0.24*blend
		sun.rotation_degrees = mood.sun_rot
		sun.light_color = mood.sun_col.lerp(Color("#dbe2ec"),blend)
		sun.light_energy = lerpf(2.05-mood.cover*0.85,0.45,blend)
		if int(profile.options.detail)>=ULTRA:
			env.ambient_light_color = env.ambient_light_color.lerp(Color("#b7cbed"),0.34*daylight)
			env.ambient_light_energy *= 1.0-0.105*daylight
			sun.light_color = sun.light_color.lerp(Color("#ffebd1"),0.27*daylight)
			env.fog_light_color = env.fog_light_color.lerp(Color("#a8bed1"),0.42*daylight)
			env.fog_density *= 1.0+0.38*daylight
		sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	air.set_shader_parameter("cloud_tint",Color("#303543") if night else mood.cloud.lerp(Color("#a6abb4"),blend))
	air.set_shader_parameter("cover",lerpf(mood.cover,0.52,blend))
	if is_instance_valid(track):
		track.tree_material.set_shader_parameter("clear_day",daylight)
		var strength: float = 0.07+0.62*mood.cover
		if int(profile.options.detail)>=ULTRA: strength *= 1.18
		track.set_cloud_shadow(0.0 if night else strength*(1.0-blend))
		for mat: ShaderMaterial in track.ground_materials.values()+track.pavement_materials.values():
			mat.set_shader_parameter("sun_fraction",1.0-blend)

# Falling streaks in a box around the camera, drawn as thin quads that turn to face it.
func build_rain() -> void:
	var fall := Effects.motion(rain)
	fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(24,0.5,24)
	fall.direction = Vector3(0.05,-1,0)
	fall.spread = 3
	fall.initial_velocity_min = 24
	fall.initial_velocity_max = 28
	fall.gravity = Vector3.ZERO
	rain.visible = false
	var streak := QuadMesh.new()
	streak.size = Vector2(0.025,0.7)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	look.albedo_color = Color(0.85,0.9,0.95,0.32)
	# Drops passing right by the camera would show as thick bars, so they fade out up close.
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 1.5
	look.distance_fade_max_distance = 5.0
	streak.material = look
	rain.draw_pass_1 = streak
	add_child(rain)
	rain_voice.stream = Sound.rain_sample()
	add_child(rain_voice)

func open_pause() -> void:
	if (finish_reveal>=0 and not cooling_lap) or replay.playing or podium.playing: return
	if session_active and not menu.visible:
		clear_hold()
		radio.dismiss()
		stop_rumble()
		# An online race runs on behind the menu, and the player's car brakes.
		get_tree().paused = not online.shared_race()
		freeze_world()
		menu.show_page("pause")

# A seated player can leave while the host has the overlay open.
func refresh_pause_state() -> void:
	if menu.visible and menu.page=="pit_tyres" and online.shared_race():
		menu_command("resume")
		if can_order_pit(): radio.open_orders(hud.using_pad)
		return
	if not menu.visible or not menu.is_pause_overlay(): return
	var should_pause := not online.shared_race()
	if get_tree().paused==should_pause: return
	get_tree().paused = should_pause
	if should_pause: freeze_world()
	else: unfreeze_world()
	if menu.page=="pause": menu.show_page("pause")

func controller_changed(_device: int,connected: bool) -> void:
	profile.invalidate_binding_cache()
	if not connected:
		open_pause()

# Streams still playing at exit keep their playback objects alive, so stop every sound first.
func _exit_tree() -> void:
	_set_race_pacing(false)
	if circuit_loading: get_viewport().disable_3d = _circuit_previous_disable_3d
	flush_race_log()
	save_frame_stats()
	profile.flush_io()
	show_cursor()
	if get_tree()!=null and get_tree().process_frame.is_connected(showroom_frame):
		get_tree().process_frame.disconnect(showroom_frame)
	if Input.joy_connection_changed.is_connected(controller_changed):
		Input.joy_connection_changed.disconnect(controller_changed)
	radio.dismiss()
	music_voice.stop()
	rain_voice.stop()
	stop_ambience()
	for car in cars: car.stop_audio()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		window_focused = false
		if session_active: open_pause()
		apply_frame_limit()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		window_focused = true
		apply_frame_limit()
	# Closing the window scores the round before the game quits, so it cannot be redone.
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if circuit_loading: _circuit_load_cancelled = true
		score_left_round()
		flush_race_log()
		save_frame_stats()
		profile.flush_io()

# Leaving a championship race before it is scored (main menu, next round or closing the
# window) retires a player still racing: no points, and the rivals score in their running
# order. The round then counts, so it cannot be retried. Returns whether the player retired.
func score_left_round() -> bool:
	if not (championship and mode=="race" and session_active and not awarded and clocks.size()==cars.size()): return false
	var retired := clocks[0].finished_at<0 or not clocks[0].retired.is_empty()
	award_points(retired,"abandoned")
	return retired

func can_retire_round() -> bool:
	return championship and mode=="race" and session_active and not finished and not awarded \
		and current_round>0 and current_round==profile.season_round and not clocks.is_empty() \
		and clocks.size()==cars.size() and not clocks[0].out_of_race()

func can_end_shared_race() -> bool:
	if not online.is_host() or not online.watchable() or (finished and results.size()==cars.size()): return false
	for peer in online.peers:
		if peer.seat>0 or (peer.greeted and peer.watching): return true
	return false

# A championship race may be run again until its round is scored; the championship then moves on.
func can_restart_session() -> bool:
	var scored := championship and mode=="race" and (awarded or current_round!=profile.season_round)
	return not scored and not online.in_race and not can_end_shared_race() and (spectate or not watching())

# A race the player has finished is recorded once every car is classified.
func result_pending() -> bool:
	return mode=="race" and finished and not player_race_start.is_empty() and profile.last_player_race.get("id")!=player_race_start.id

# Whether restarting from a menu would lose something: a session under way, a qualifying result
# or a finished race not recorded yet. Time Trial and the driving school restart at once.
func restart_needs_confirmation() -> bool:
	if mode in ["trial","school"]: return false
	return not finished or mode=="qualify" or result_pending()

func restart_warning() -> String:
	if mode=="qualify": return "Your qualifying times and grid place are lost."
	if championship:
		if finished: return "Round %d is not scored yet. Restarting drops this result and runs the race again from the same grid place." % current_round
		return "Round %d starts again from the same grid place. Your place and lap times in this race are lost. No points have been given yet." % current_round
	if finished: return "Your result is not saved yet. It is saved once every car is classified. Restarting now loses it."
	return "Your place and lap times in this race are lost, and it starts again from the grid."

# Leaving for the main menu loses the same things. A watched race has no result of the player's.
func leave_needs_confirmation() -> bool:
	return not watching() and restart_needs_confirmation()

func leave_warning() -> String:
	if mode=="qualify": return "Your qualifying times and grid place are lost."
	if finished: return "Your result is not saved yet. It is saved once every car is classified. Leaving now loses it."
	return "This race ends without a result. Your place and lap times are lost."

# Off the road, nearly stopped or facing the wrong way, returning to the track costs little.
func recovery_due() -> bool:
	var car := cars[0]
	return clocks[0].off_time>0 or car.linear_velocity.length()<RECOVER_AT_ONCE_BELOW or car.global_transform.basis.z.dot(track.direction(car.s)) < -0.35

func in_pit_stop() -> bool:
	return pit_phase[0]==1 or pit_phase[0]==2

func recovery_needs_confirmation() -> bool:
	if countdown>0 or clocks[0].out_of_race(): return false
	return in_pit_stop() or not recovery_due()

func recovery_warning() -> String:
	if in_pit_stop(): return "This ends your pit stop now. Any work the crew has not finished is lost."
	return "Your car is put back at the side of the track, at a standstill. This lap becomes invalid."

func press_recover() -> void:
	if hold_action=="recover": return
	if formation: end_formation()
	elif cooling_lap: end_return()
	elif hold_allowed("recover"):
		begin_hold("recover")
		if recovery_due():
			hold_spent = true
			recover(0)
	elif countdown<=0 and in_pit_stop() and not clocks[0].out_of_race():
		hold_hint = "No return to track during a pit stop"
		hold_hint_left = HOLD_HINT_SECONDS

func begin_hold(action: String) -> void:
	if hold_action==action: return
	clear_hold()
	hold_action = action

func clear_hold() -> void:
	hold_action = ""
	hold_time = 0.0
	hold_spent = false
	hold_hint_left = 0.0
	hud.show_hold("",0.0)

func hold_allowed(action: String) -> bool:
	if menu.visible or replay.playing or (finish_reveal>=0 and not cooling_lap): return false
	if action=="restart": return can_restart_session()
	return mode!="school" and countdown<=0 and not watching() and not clocks[0].out_of_race() and not in_pit_stop()

func hold_text(action: String) -> String:
	var control_name := profile.binding_name("pads" if hud.using_pad else "keys",action)
	return "Hold %s to %s" % [control_name,"restart" if action=="restart" else "return to track"]

func update_hold(dt: float) -> void:
	# A slow frame must not turn a press into a hold.
	dt = minf(dt,0.1)
	hold_hint_left = maxf(hold_hint_left-dt,0.0)
	if hold_action!="":
		if not (Input.is_action_pressed("key_"+hold_action) or Input.is_action_pressed("pad_"+hold_action)):
			var hint := "" if hold_spent else hold_text(hold_action)
			clear_hold()
			if hint!="":
				hold_hint = hint
				hold_hint_left = HOLD_HINT_SECONDS
		elif not hold_spent:
			if not hold_allowed(hold_action): clear_hold()
			else:
				hold_time += dt
				if hold_time>=HOLD_SECONDS:
					hold_spent = true
					if hold_action=="restart":
						if championship and mode=="race": ask_restart_from_track()
						else: start_session(mode)
					else: recover(0)
	if hold_action!="" and not hold_spent: hud.show_hold(hold_text(hold_action),hold_time/HOLD_SECONDS)
	else: hud.show_hold(hold_hint if hold_hint_left>0 else "",0.0)

# A championship race asks even after a hold. Keeping it goes straight back to the track.
func ask_restart_from_track() -> void:
	open_pause()
	if not menu.visible or menu.page!="pause": return
	menu_command("restart")
	menu_confirmation.resume = true

func race_exit_action() -> String:
	if can_end_shared_race(): return "end_shared_race"
	if online.is_guest() and online.shared_race(): return "leave_shared_race"
	if can_retire_round(): return "retire"
	return "home"

func can_replace_season() -> bool:
	return not session_active and profile.season_round>0

func season_replacement_target() -> Array:
	return [profile.season_round,profile.championship_history.size(),profile.season_teams.duplicate(),
		profile.season_points.duplicate(),profile.options.team,profile.options.grid_size]

func can_delete_season(index: int) -> bool:
	return not session_active and profile.can_delete_season(index)

func season_deletion_target() -> Array:
	return [menu.history_index,profile.season_round,profile.championship_history.duplicate(true)]

func open_confirmation(page: String, origin: String, message: String, target: Variant) -> void:
	menu_confirmation = {"page":page,"target":target}
	menu.confirmation_message = message
	menu.open(page,origin)

func confirm_menu_action(page: String, eligible: bool, target: Variant) -> bool:
	if not menu.visible or menu.page!=page or menu_confirmation.get("page")!=page: return false
	var valid: bool = eligible and menu_confirmation.target==target
	menu_confirmation.clear()
	if not valid: menu.close_page()
	return valid

# Every circuit's shape for the circuit picker, from its map points.
func course_outlines() -> Dictionary:
	return CourseOutlines.get_outlines()

# A saved option changed in the menu: laps and qualifying take effect at the next start.
func option_changed(key: String) -> void:
	match key:
		"laps","qualifying","hybrid": pass
		"weather": roll_weather()
		"time_of_day": refresh_night()
		_: apply_options()

func menu_command(action: String) -> void:
	if circuit_loading: return
	if menu.visible and menu.page=="results" and championship and mode=="race" and finished and not awarded:
		if action in ["home","championship","championship_continue","start_race","finale"]: return
	if action=="home" and menu.visible:
		if menu.page in ["pause","results"]: action = race_exit_action()
		elif menu.page in menu.CONFIRMATIONS: return
	if action.begins_with("school_") and action.trim_prefix("school_").is_valid_int():
		start_school(int(action.trim_prefix("school_")))
		return
	# A circuit chosen in the picker is loaded once, and only when it differs.
	if action.begins_with("circuit_"):
		var id := action.trim_prefix("circuit_")
		if Profile.CIRCUITS.has(id) and id!=profile.circuit: select_circuit(id,true)
		menu.close_page()
		return
	if action=="home" and menu.visible and menu.page in ["pause","results"] and leave_needs_confirmation():
		open_confirmation("leave_confirm","home",leave_warning(),clocks[0].get_instance_id())
		return
	if action=="recover" and menu.visible and menu.page=="pause" and recovery_needs_confirmation():
		open_confirmation("recover_confirm","recover",recovery_warning(),clocks[0].get_instance_id())
		return
	match action:
		"box_soft","box_hard","box_inter","box_wet":
			if restart_tyres:
				if not menu.visible or menu.page!="pit_tyres": return
				cars[0].fit_new_tyres(["box_soft","box_hard","box_inter","box_wet"].find(action))
				menu_command("resume")
			elif menu.visible and menu.page=="pit_tyres" and not online.shared_race() \
					and book_pit(["box_soft","box_hard","box_inter","box_wet"].find(action)):
				menu_command("resume")
				notify_driver(radio.pit_confirmation(next_compound[0]))
		"race":
			set_spectate(false)
			if grid_order.is_empty(): roll_weather()
			# A hosted lobby goes straight to the race: players waiting take part in no qualifying.
			start_session("qualify" if profile.options.qualifying and grid_order.is_empty() and not online.is_host() else "race")
		"watch_race": start_spectating()
		"start_race":
			if mode=="qualify" and not qualifying_final: finish_qualifying()
			start_session("race")
		"trial","sprint":
			set_spectate(false)
			roll_weather()
			start_session(action)
		"end_qualifying":
			menu.visible = false
			finish_qualifying()
		"restart":
			if can_restart_session():
				if menu.visible and menu.page in ["pause","results"] and restart_needs_confirmation():
					open_confirmation("restart_confirm","restart",restart_warning(),clocks[0].get_instance_id())
				else: start_session(mode)
		"restart_confirm":
			if confirm_menu_action(action,can_restart_session(),clocks[0].get_instance_id()): start_session(mode)
		"leave_confirm":
			if confirm_menu_action(action,race_exit_action()=="home",clocks[0].get_instance_id()): open_home()
		"recover_confirm":
			if confirm_menu_action(action,not clocks[0].out_of_race(),clocks[0].get_instance_id()): menu_command("recover")
		"championship":
			# A season started with another field or team: offer a new one with the options.
			if not session_active and profile.season_differs(): menu.open("new_season","championship")
			else: next_round()
		"championship_continue": next_round()
		"championship_new":
			var offered := menu.page=="championship_details" or (menu.page=="new_season" and profile.season_differs())
			if menu.visible and offered and can_replace_season():
				var round := profile.season_round
				var points: int = profile.season_points[0]
				var message := "Replace the championship at round %d of %d (%s)? This drops your %d %s. Completed rounds stay in Championship history. The new season starts at round 1 with %s and a new circuit order." % [round,Profile.SEASON.size(),Profile.CIRCUITS[profile.season_order[round-1]],points,"point" if points==1 else "points",menu.options_field()]
				open_confirmation("replace_season_confirm","championship_new",message,season_replacement_target())
		"replace_season_confirm":
			if confirm_menu_action(action,can_replace_season(),season_replacement_target()):
				# The dropped season ended at its last scored round, or at its first if it had none.
				profile.draw_season_order(profile.season_order[maxi(0,profile.season_round-2)])
				profile.season_round = 0
				next_round()
		"delete_season":
			var index := menu.history_index
			if menu.visible and menu.page=="history" and can_delete_season(index):
				var rounds: int = profile.championship_history[index].size()
				var message := "Permanently delete season %d (%d %s) from Championship history? Your career totals, race history and lap records are kept." % [index+1,rounds,"round" if rounds==1 else "rounds"]
				if index+1<profile.championship_history.size(): message += " Later seasons move up one number."
				open_confirmation("delete_season_confirm","delete_season",message,season_deletion_target())
		"delete_season_confirm":
			if confirm_menu_action(action,can_delete_season(menu.history_index),season_deletion_target()):
				profile.delete_season(menu.history_index)
				menu.season_deleted()
		"retire":
			if menu.visible and menu.page=="pause" and can_retire_round():
				var advance := "The championship advances to round %d." % (current_round+1) if current_round<Profile.SEASON.size() else "This completes the championship."
				var message := "Retiring from round %d of %d at %s gives you 0 points for this race. %s Your earlier points and Championship history are kept." % [current_round,Profile.SEASON.size(),Profile.CIRCUITS[profile.season_order[current_round-1]],advance]
				open_confirmation("retire_confirm","retire",message,[current_round,clocks[0].get_instance_id()])
		"retire_confirm":
			var eligible := can_retire_round()
			var target := [current_round,clocks[0].get_instance_id()] if eligible else []
			if confirm_menu_action(action,eligible,target): open_home()
		"end_shared_race":
			if menu.visible and menu.page in ["pause","results"] and can_end_shared_race():
				open_confirmation("end_shared_race_confirm","end_shared_race","This ends the race for other drivers and spectators. Your lobby stays open for the next race.",online.session)
		"end_shared_race_confirm":
			if confirm_menu_action(action,can_end_shared_race(),online.session): open_home()
		"leave_shared_race":
			if menu.visible and menu.page in ["pause","results"] and race_exit_action()==action: open_home()
		"cancel_confirmation":
			if menu.visible and menu.page in menu.CONFIRMATIONS:
				var resume: bool = menu_confirmation.get("resume",false)
				menu_confirmation.clear()
				menu.close_page()
				if resume: menu_command("resume")
		"school_menu": open_school()
		"school_next": start_school(school_index+1)
		"resume","recover":
			unfreeze_world()
			menu.visible = false
			get_tree().paused = false
			if restart_tyres:
				restart_tyres = false
				menu.restart_note = ""
				radio.grid_plan()
			if action=="recover": recover(0)
		"end_trial": finish_session()
		"finale": play_finale()
		"podium_picture": save_podium_picture()
		"results_picture": save_results_picture()
		"replay","replay_crash":
			if not menu.visible or menu.find_row(action)==null: return
			if not (replay.has_crash() if action=="replay_crash" else replay.has_frames()): return
			unfreeze_world()
			replay_page = menu.page
			replay_focus = action
			replay_scroll = menu.scroll.scroll_vertical
			replay_hud = hud.visible
			menu.visible = false
			hud.visible = false
			ghost.visible = false
			# The skid marks stay; the smoke, spray and sparks of the live cars do not.
			var live_effects := effects.get_children().filter(func(item: Node) -> bool: return item!=effects.marks)
			live_effects.append(control)
			# Spectating, the replay follows the car watched (the crash replay, the car that hit).
			var follow := (crash_car if action=="replay_crash" else watch_car) if spectate else 0
			replay.driving_fov = float(profile.options.field_of_view)
			replay.play(track,cars,"crash" if action=="replay_crash" else "last",live_effects,[effects,control],follow)
		"home": open_home()
		"quit": get_tree().quit()

# Spectating on or off: the menu hides the driver's own commands, and the next grid puts the AI
# in car 0 or the player back in it.
func set_spectate(on: bool) -> void:
	spectate = on
	menu.spectating = on
	# configure_grid() keeps the drivers when the field is unchanged, so car 0 changes hands here.
	if not drivers.is_empty() and not is_remote(0):
		if is_ai(0) and not on:
			end_mistake(0)
			reset_rival_focus(0)
		drivers[0] = Driver.AI if on else Driver.LOCAL
	if own_tag!=null and not on: own_tag.visible = false
	set_driver_aids()

# Watch a race: a Quick Race on the selected circuit with the race options, every car driven by
# the rival AI. With qualifying on, the grid is set by the laps each car's pace would bring, as
# for a rival that sets no lap in a qualifying session.
func start_spectating() -> void:
	set_spectate(true)
	online_setup = {}
	championship = false
	menu.championship = false
	grid_order.clear()
	roll_weather()
	configure_grid()
	if is_instance_valid(track) and profile.options.qualifying:
		plan_rivals()
		qualifying_times.clear()
		for i in range(cars.size()):
			qualifying_times[i] = track.estimate_lap()*qualifying_scale()*RIVAL_LAP_FACTOR/cars[i].pace*pace_variation(i,qualifying_rng)
		grid_order.clear()
		for i in range(cars.size()): grid_order.append(i)
		grid_order.sort_custom(func(a: int,b: int) -> bool: return qualifying_times[a]<qualifying_times[b])
	start_session("race")
	if own_tag!=null: own_tag.text = driver_name(0).to_upper()
	# The camera starts on the car on pole: the highest grid slot.
	watch_car = 0
	for i in range(cars.size()): if grid_slot(i)>grid_slot(watch_car): watch_car = i
	hear_from(watch_car)
	update_camera(1.0,true)
	refresh_hud()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton: show_cursor()
	# Online, every computer shows the grid for the same time before the lights.
	if session_active and not menu.visible and grid_intro>0 and not online.shared_race() and (event.is_action_pressed("ui_accept") or event.is_action_pressed("key_gas") or event.is_action_pressed("pad_gas")):
		grid_intro = 0
		update_camera(0,true)
		refresh_hud()
		get_viewport().set_input_as_handled()
		return
	if not session_active or menu.visible or replay.playing or (finish_reveal>=0 and not cooling_lap) or (event is InputEventKey and event.echo):
		return
	if mode=="race" and countdown<=0 and not finished and not clocks[0].out_of_race() and not watching() and radio.handle(event):
		get_viewport().set_input_as_handled()
		return
	# Watching, left and right move the camera to the car ahead or behind in the running order.
	# A stick sends many events as it moves: it counts once as it passes the dead zone.
	if watching() and (event.is_action_pressed("key_left") or (event.is_action_pressed("pad_left") and Input.is_action_just_pressed("pad_left"))):
		watch_next(-1)
	elif watching() and (event.is_action_pressed("key_right") or (event.is_action_pressed("pad_right") and Input.is_action_just_pressed("pad_right"))):
		watch_next(1)
	elif watching() and not (event.is_action_pressed("key_camera") or event.is_action_pressed("pad_camera") or (event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and (event.button_index==JOY_BUTTON_BACK or event.button_index==JOY_BUTTON_START))):
		return
	elif event.is_action_pressed("key_restart") or event.is_action_pressed("pad_restart"):
		if hold_allowed("restart"): begin_hold("restart")
	elif event.is_action_pressed("key_recover") or event.is_action_pressed("pad_recover"):
		press_recover()
	elif event.is_action_pressed("key_camera") or event.is_action_pressed("pad_camera"):
		toggle_camera()
	elif event.is_action_pressed("key_pit") or event.is_action_pressed("pad_pit"):
		call_pit()
	elif player_drives(0) and not clocks[0].out_of_race() and energy_control(event):
		pass
	elif (event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and (event.button_index==JOY_BUTTON_BACK or event.button_index==JOY_BUTTON_START)):
		# Escape, controller Back and controller Start pause every mode; restarting has its own binding.
		open_pause()
	else:
		return
	get_viewport().set_input_as_handled()

# Rivals overlapping the player's car on the left and on the right, while racing: the car
# lengths overlap and the other car is no more than a lane away.
func side_traffic() -> Vector2i:
	var beside := Vector2i.ZERO
	if not (mode=="race" or mode=="sprint") or countdown>0 or clocks[0].out_of_race(): return beside
	var to_player := cars[0].global_transform.affine_inverse()
	for i in range(1,cars.size()):
		var other := cars[i]
		if not other.visible or clocks[i].out_of_race(): continue
		# The car looks along +Z, so +X is to its left.
		var local := to_player*other.global_position
		if absf(local.z)<6.0 and absf(local.x)>0.5 and absf(local.x)<4.8 and absf(local.y)<2.0:
			if local.x>0.0: beside.x = 1
			else: beside.y = 1
			if beside==Vector2i.ONE: break
	return beside

# The controls for the device the player last used: the driving controls before the start,
# then pausing and returning to the track.
func control_hints() -> String:
	var pad := hud.using_pad
	var group := "pads" if pad else "keys"
	var live := online.shared_race()
	var pause := ("Start" if pad else "Esc")+("  Menu" if live else "  Pause")
	var recover := profile.binding_name(group,"recover")
	if grid_intro>0 and not live:
		return "%s  Throttle / skip grid view     %s" % [profile.binding_name(group,"gas"),pause]
	if countdown>0 or since_start()<2.0:
		var steer := profile.binding_name(group,"left")+" / "+profile.binding_name(group,"right")
		return "%s  Throttle     %s  Brake     %s  Steer     %s" % [profile.binding_name(group,"gas"),profile.binding_name(group,"brake"),steer,pause]
	var hints := pause
	if mode=="race": hints += "     %s  Radio" % profile.binding_name(group,"radio")
	if mode!="school": hints += "     %s  Return to track" % recover
	if mode!="school" and can_restart_session():
		hints += "     Hold\u00a0%s\u00a0\u00a0Restart" % profile.binding_name(group,"restart")
	return hints

func driver(dt: float) -> Vector3:
	if menu.visible and online.shared_race(): return Vector3(0,0,1)
	var digital := Input.get_axis("key_left","key_right")
	var sensitivity := float(profile.options.sensitivity)
	input_steer = move_toward(input_steer,digital,3.7*dt*sensitivity)
	var stick := Input.get_axis("pad_left","pad_right")
	var turn := input_steer if is_zero_approx(stick) else signf(stick)*pow(absf(stick),1.0/sensitivity)
	return Vector3(turn,maxf(Input.get_action_strength("key_gas"),pedals.value("gas")),
		maxf(Input.get_action_strength("key_brake"),pedals.value("brake")))

func rival_input(car: Car, index := -1, dt := 1.0/60.0, use_snapshot := false) -> Vector3:
	# Rivals follow their own line and speed plan. They pass on the inside of the next bend,
	# keep a car's width of room when alongside, and cover the inside once a lap before a
	# braking zone.
	if index<0: index = cars.find(car)
	var ai := is_ai(index)
	var traits := traits_for(index)
	var held_back := control.restricted(index,car.s)
	# A live queue can crawl through a hairpin or be stationary at the start.
	var in_queue := control.state==RaceControl.SAFETY_CAR and held_back
	var pass_below := RaceControl.SLOW_CAR
	if in_queue: pass_below = 0.0
	var backwards := ai and car.speed<4.0 and car.global_basis.z.dot(track.direction(car.s))< -0.35
	var unstable := absf(car.body_slip)>0.24 or backwards
	var recovering := ai and (rejoining[index]!=0 or clocks[index].off_time>0.0 or unstable)
	# Cautious drivers look farther ahead on the braking curve. Lift earlier
	# to cool the discs, and leave more grip in reserve on worn or wet tyres.
	var heat := smoothstep(0.62,0.93,car.brake_heat) if ai else 0.0
	var wear := smoothstep(0.45,0.88,car.average_wear()) if ai else 0.0
	var preview := _driver_previews[driver_ids[index]] if ai and not _driver_previews.is_empty() else 0.12+(0.5-traits.x)*0.09
	var use_frame := _last_framed and _track_frames_ready and not car.on_pit_route and car.s==_frames_buf[TrackFrame.S+index] and car.speed==_frames_buf[TrackFrame.SPEED+index]
	var planned := _frames_buf[TrackFrame.PLANNED+index] if (use_frame and _plans_ready and index<_plan_count and preview==_frames_buf[TrackFrame.PREVIEW+index]) else speed_for(index,car.s+car.speed*preview)
	if heat>0 or wear>0:
		# Extra preview may start braking earlier, never accelerate sooner on exit.
		planned = minf(planned,speed_for(index,car.s+car.speed*(preview+0.18*heat+0.06*wear)))
	var damage := car.damage_pace()
	var target_speed := planned*car.pace*lap_pace[index]*car.condition_pace(damage)
	if ai and (held_back or recovering) and mistake_kind[index]>=0: end_mistake(index)
	if not held_back and not recovering: roll_mistake(index)
	if mistake_kind[index]==LATE_BRAKE and car.s<mistake_apex[index]: target_speed *= 1.0+mistake_extra[index]
	# Where the plan is flat out, keep the throttle open and let power and drag set the speed.
	# In another car's dirty air through a bend, slow down only when the grip left is less than the share
	# of the car's grip this skill level plans to use.
	var lut_ok := track._lut_n>0
	var batched := use_snapshot and _batched_traffic
	var lut_t := _traffic_line_t[index] if batched else fposmod(car.s,track.length_m)/Track.STEP
	var lut_i := floori(lut_t)%track._lut_n if lut_ok else 0
	var top := (track.top_speeds[lut_i%track.top_speeds.size()] if not track.top_speeds.is_empty() else track.top_speed) if lut_ok else track.top_speed_at(car.s)
	var flat_out := ai and planned>=top-0.5 and damage>FLAT_OUT_DAMAGE
	if flat_out:
		target_speed = maxf(target_speed,top+FLAT_OUT_MARGIN)
	elif planned<top-0.5 and car.wake>0.0:
		var airspeed := maxf((car.linear_velocity-car.wind).dot(car.global_transform.basis.z),0.0)
		var aero := Track.CAR_LATERAL_AERO*car.downforce_scale*track.air_density*airspeed*airspeed
		var grip_left := 1.0-Track.CAR_WAKE_LOSS*car.wake*aero/(Track.CAR_LATERAL+aero)
		target_speed *= minf(1.0,sqrt(grip_left/float(SKILL_GRIP[int(profile.options.rival_skill)])))
	if ai and planned<top-0.5:
		target_speed *= 1.0-0.026*wear-0.042*line_wetness*(1.0-traits.w)
	var bend := track._lut_turn150[lut_i] if lut_ok else track.turn_ahead(car.s,150.0)
	var inside := signf(bend) if absf(bend)>0.25 else 0.0
	var skill := int(profile.options.rival_skill)
	var pass_lane := NAN
	var pass_target: Car = null
	var nearest_ahead := INF
	var blocker := -1
	var traffic := 0
	var check_crowd := cars.size()>6
	if ai_gaps.size()!=cars.size():
		ai_gaps.resize(cars.size())
	# While rejoining, check farther back for fast traffic closing on a slow car.
	var rear_limit := -95.0 if recovering else -40.0
	ai_beside.clear()
	var half_lap := track.length_m*0.5
	var station := car.s
	var position := _wake_positions[index] if use_snapshot else car.global_position
	var own_drift := car.linear_velocity.dot(car.road_right)*0.4
	var close_range := 12.0 if in_queue else 40.0
	var row := index*cars.size()
	var threatened := false
	var pursuit := 0.0
	var overlap := false
	var conflict := false
	# A car overlapping alongside bounds the lanes this car may use, so both leave a car's width.
	var lookahead := clampf(5+car.speed*0.37,6,30)
	var ahead_t := _frames_buf[TrackFrame.AHEAD_T+index] if use_frame else fposmod(car.s+lookahead,track.length_m)/Track.STEP
	var here_limits := Vector2(_frames_buf[TrackFrame.HERE_LOW+index],_frames_buf[TrackFrame.HERE_HIGH+index]) if use_frame else track.limits_at_sample(lut_t)
	var ahead_limits := Vector2(_frames_buf[TrackFrame.AHEAD_LOW+index],_frames_buf[TrackFrame.AHEAD_HIGH+index]) if use_frame else track.limits_at_sample(ahead_t)
	var road_min := maxf(here_limits.x,ahead_limits.x)
	var road_max := minf(here_limits.y,ahead_limits.y)
	var lowest := road_min
	var highest := road_max
	var turning := track._lut_path_turn[lut_i] if lut_ok else path_turning(car)
	ai_follow.clear()
	var bias := rival_bias[index]
	var own_line := driver_lines[index] if index<driver_lines.size() else track.line
	var line_size := own_line.size()
	var candidates := int(_traffic[Traffic.NEIGHBORS+index]) if batched else cars.size()
	# Exceptional cases depend on live race-control state. The normal scan
	# only needs a driver's plan and the compact car snapshot.
	var scanned := batched and _scan_ready and ai and not held_back and not recovering and line_size>0
	var native_plan := scanned and _has_native_plan
	var follow_width := 0.0
	var room_beside := 0.0
	var decel := 0.0
	var reaction := 0.0
	if not native_plan:
		follow_width = lerpf(FOLLOW_APART,FOLLOW_APART_BENDS,clampf(turning/0.3,0.0,1.0))
		room_beside = 3.4/sqrt(car.weather_grip)+0.5*minf(turning,2.0)
		decel = (FOLLOW_BRAKING+FOLLOW_BRAKING_AERO*car.speed*car.speed)*car.weather_grip
		reaction = decel*FOLLOW_TIME
	if scanned:
		if _scan_buf.is_empty():
			_scan_buf.resize(Scan.SIZE)
			_scan_buf[Scan.APART] = FOLLOW_APART
			_scan_buf[Scan.BENDS] = FOLLOW_APART_BENDS
			_scan_buf[Scan.BRAKING] = FOLLOW_BRAKING
			_scan_buf[Scan.AERO] = FOLLOW_BRAKING_AERO
			_scan_buf[Scan.SECONDS] = FOLLOW_TIME
			_scan_buf[Scan.HAIRPIN_SPEED] = HAIRPIN_SPEED
		_scan_buf[Scan.DRIVER] = index
		_scan_buf[Scan.LINE_SIZE] = line_size
		_scan_buf[Scan.BIAS] = bias
		_scan_buf[Scan.PASSING] = passing[index]
		_scan_buf[Scan.DEFEND] = DEFEND_RANGE[skill]
		_scan_buf[Scan.TURN] = turning
		_scan_buf[Scan.GRIP] = car.weather_grip
		_scan_buf[Scan.LOW] = lowest
		_scan_buf[Scan.HIGH] = highest
		_scan_buf[Scan.TARGET] = target_speed
		if native_plan:
			_scan_buf[Scan.WET] = line_wetness
			_scan_buf[Scan.AHEAD_T] = ahead_t
			if _has_plan_slot:
				_grid_slot[0] = _scan_buf
				_scan_buf = PackedFloat64Array()
				ClassDB.class_call_static(&"FormulaWheels",&"plan_slot",_grid_slot,_traffic,own_line)
				_scan_buf = _grid_slot[0]
				_grid_slot[0] = null
			else:
				_scan_buf = ClassDB.class_call_static(&"FormulaWheels",&"plan",_scan_buf,_traffic,own_line)
			room_beside = _scan_buf[Scan.ROOM]
		else:
			_scan_buf[Scan.ROOM] = room_beside
			_scan_buf[Scan.FOLLOW_WIDTH] = follow_width
			_scan_buf[Scan.HAIRPIN] = float(turning>0.55 and (line_wetness>0.05 or car.speed<HAIRPIN_SPEED))
			_scan_buf[Scan.DECEL] = decel
			_scan_buf[Scan.REACTION] = reaction
			_scan_buf = ClassDB.class_call_static(&"FormulaWheels",&"scan",_scan_buf,_traffic,own_line)
		lowest = _scan_buf[Scan.LOW]
		highest = _scan_buf[Scan.HIGH]
		target_speed = _scan_buf[Scan.TARGET]
		threatened = _scan_buf[Scan.THREAT]!=0
		pursuit = _scan_buf[Scan.PURSUIT]
		overlap = _scan_buf[Scan.OVERLAP]!=0
		traffic = int(_scan_buf[Scan.CROWD])
		nearest_ahead = _scan_buf[Scan.NEAREST]
		blocker = int(_scan_buf[Scan.BLOCKER])
		for k in range(int(_scan_buf[Scan.BESIDE_COUNT])):
			ai_beside.append(cars[int(_scan_buf[Scan.BESIDE+k])])
		candidates = 0
	for k in range(candidates):
		var j := int(_traffic[Traffic.INDEX+row+k]) if batched else k
		if j==index: continue
		var along: float
		if batched: along = _traffic[Traffic.GAP+row+k]
		elif use_snapshot: along = _traffic_gaps[row+j]
		else: along = wrapf(cars[j].s-station,-half_lap,half_lap)
		if along<=rear_limit or along>150.0: continue
		var other := cars[j]
		if not other.visible: continue
		# The lane test uses track distance even when a hairpin shortens the physical gap.
		var distance_along := absf(along)
		if distance_along<11.0: ai_beside.append(other)
		var gap := along
		if batched and distance_along<close_range:
			gap = _traffic[Traffic.CLOSE+row+k]
		elif distance_along<close_range:
			var other_pos := _wake_positions[j] if use_snapshot else other.global_position
			gap = signf(along)*minf(distance_along,position.distance_to(other_pos))
		if check_crowd and absf(gap)<22.0: traffic += 1
		var apart := other.lane-car.lane
		if ai and gap< -5.0 and absf(apart)<5.0 and other.speed>15.0 and pit_phase[j]==0 and not clocks[j].out_of_race():
			pursuit = maxf(pursuit,1.0-smoothstep(0.20,0.78,-gap/other.speed))
		if recovering and pit_phase[j]==0 and gap<8.0:
			var same_side := clocks[index].off_time>0 and other.lane*car.lane>=0
			if backwards or absf(apart)<7.0 or same_side:
				if gap>=-8.0-maxf(0.0,other.speed-car.speed)*1.1: conflict = true
		# 3.4 m centre to centre leaves room for both cars to swing out through a chicane, and
		# more on a wet road where they slide. The other car counts where it is now or where its
		# sideways speed takes it in 0.4 s, whichever is closer.
		if absf(gap)<8.0:
			overlap = true
			var other_left := apart<0.0 if absf(apart)>0.1 else index>j
			var drift := other.linear_velocity.dot(other.road_right)*0.4
			# Start leaving room before sideways momentum carries the cars together.
			var approach := (own_drift-drift)*signf(apart)
			if absf(apart)-maxf(0.0,approach)<room_beside+0.2:
				if other_left: lowest = maxf(lowest,maxf(other.lane,other.lane+drift)+room_beside)
				else: highest = minf(highest,minf(other.lane,other.lane+drift)-room_beside)
				if ai and turning>YIELD_TURNING and gap>0.5 and not recovering and pit_phase[j]==0:
					target_speed = minf(target_speed,maxf(other.speed-YIELD_MARGIN,YIELD_SPEED))
		# Check the current lane first. Only sample the racing line if it could change the answer.
		var blocked := false
		if gap>0.0:
			blocked = absf(apart)<follow_width
			if not blocked and gap>7.5:
				var t := _traffic_line_t[j] if use_snapshot else fposmod(other.s,track.length_m)/Track.STEP
				var sample_index := int(t)%line_size
				var future_line := lerpf(own_line[sample_index],own_line[(sample_index+1)%line_size],t-floorf(t))
				blocked = absf(other.lane-future_line-bias)<follow_width
			# The inside line saves lateral separation times turn angle in
			# metres. Leave that room before turning into a tight bend.
			var converging := false
			if turning>0.55 and (line_wetness>0.05 or car.speed<HAIRPIN_SPEED) and gap>Car.BODY_SIZE.z and gap<22.0 and pit_phase[j]==0:
				var gain := absf(apart)*turning
				converging = gap-gain<room_beside+Car.BODY_SIZE.z
			# Under flags also follow nearby racing cars in other lanes.
			if blocked or converging or (held_back and not control.released.has(j) and gap<40.0 and other.speed>=pass_below and not clocks[j].out_of_race() and pit_phase[j]==0):
				ai_gaps[j] = gap
				ai_follow.append(j)
		# Keep the target while pulling alongside, even after clearing its lane.
		if gap>0.0 and gap<nearest_ahead and (blocked or (j==passing[index] and absf(apart)<4.5)):
			nearest_ahead = gap
			blocker = j
		if gap < -8.0 and -gap<DEFEND_RANGE[skill] and other.speed>car.speed+0.5:
			threatened = true

	var crowded := traffic>=3
	# Only these decisions consult the 120 m speed plan.
	var check_braking := in_queue or heat>0.0 or (threatened and inside!=0.0) or (skill==3 and blocker>=0)
	var braking_ahead := check_braking and ((_frames_buf[TrackFrame.BRAKE_120+index] if (use_frame and _plans_ready and index<_plan_count) else speed_for(index,car.s+120.0))<car.speed*0.8)
	var buffer := 4.0 if crowded else 0.0
	if ai:
		if held_back or recovering or countdown>0:
			pressure[index] = 0.0
		else:
			pressure[index] = move_toward(pressure[index],pursuit,dt*(0.55 if pursuit>pressure[index] else 0.35))
		if recovering:
			if rejoining[index]==0: clear_time[index] = 0.0
			rejoining[index] = 1
			clear_time[index] = 0.0 if (conflict and (clocks[index].off_time>0 or backwards)) or unstable else clear_time[index]+dt
			if clocks[index].off_time==0 and absf(car.body_slip)<0.15 and clear_time[index]>0.45:
				rejoining[index] = 0
	# Keep the normal traffic speed limits even while trying to recover.
	if blocker>=0 and not recovering:
		var other := cars[blocker]
		var slow := (in_queue and control.stranded(blocker)) or other.speed<pass_below or (clocks[blocker].out_of_race() and other.speed<RaceControl.SLOW_CAR)
		var committed := passing[index]==blocker
		var closing := car.speed-other.speed
		var close_enough := nearest_ahead<10.0+FOLLOW_TIME*car.speed
		var willingness := traits.y-0.5-0.32*wear-0.42*heat
		var attack: bool = closing>PASS_GAIN[skill]-0.48*willingness or (skill>0 and close_enough and closing> -1.5-2.0*willingness)
		var pursue := control.released.has(index) or attack or slow or (committed and closing>=-1.0)
		var reach: float = PASS_RANGE[skill]+(0.0 if committed or slow else 7.0*willingness)
		if nearest_ahead<reach and (not crowded or other.speed<5.0 or control.released.has(index)) and (not held_back or slow) and pursue:
			var apart := other.lane-car.lane
			var side := inside
			if side==0.0: side = -signf(apart) if absf(apart)>0.3 else (1.0 if other.lane<0 else -1.0)
			# When the inside is covered, Expert sets up wide for the next exit.
			if skill==3 and braking_ahead and inside*other.lane>1.5:
				side = -inside
			if committed: side = pass_side[index]
			for direction in 2:
				var attempt := side if direction==0 else -side
				var lane := clampf(other.lane+attempt*room_beside,road_min,road_max)
				if absf(lane-other.lane)>2.8 and lane_available(car,other,lane):
					pass_lane = lane
					pass_target = other
					pass_side[index] = attempt
					break
				# Abort a blocked move before considering a change of side.
				if committed: break
	passing[index] = blocker if pass_target!=null else -1
	# A car ahead in this car's path, now or where this car's line will be when it gets
	# there: hold a speed from which this car can still stop behind it if it brakes. The gap
	# is about 8 m centre to centre plus FOLLOW_TIME at speed, more in the rain and in a crowd.
	if held_back and not control.catching_tail.has(index): target_speed = control.rival_speed(car.s,target_speed)
	if in_queue and control.sc_gone:
		# The leader can launch anywhere between pit entry and the line.
		var to_line := control.next_line(car.s)-car.s
		if to_line>65.0+skill*18.0+traits.y*20.0 and control.leader(true)==index:
			target_speed = minf(target_speed,36.0)
	if scanned:
		target_speed = minf(target_speed,_scan_buf[Scan.PASS_HOLD if pass_target!=null else Scan.HOLD])
	var spacing := lerpf(7.0,(8.0+buffer)/car.weather_grip,clampf(car.speed/15.0,0.0,1.0))
	if in_queue and not control.sc_gone:
		spacing = maxf(spacing,10.0+3.0*smoothstep(0.55,1.5,turning))
	for j in ai_follow:
		var other := cars[j]
		var gap := ai_gaps[j]
		var room := gap-spacing
		if in_queue and other!=pass_target and not control.sc_gone and not clocks[j].out_of_race() and pit_phase[j]==0:
			target_speed = minf(target_speed,other.speed+0.55*room)
		var hold := maxf(0.0,sqrt(maxf(0.0,reaction*reaction+other.speed*other.speed+2.0*decel*room))-reaction)
		# A stopped or crawling car with room beside it is driven around, not waited for.
		if other==pass_target and gap>6.5: hold = maxf(hold,5.0)
		target_speed = minf(target_speed,hold)
	# Under the safety car: drive at a reduced pace to the queue and stay behind the car.
	var to_safety_car := control.gap_to_safety_car(car)
	if to_safety_car<150.0:
		var room := to_safety_car-17.0
		if not control.released.has(index):
			target_speed = minf(target_speed,control.sc_speed+0.45*room)
		else:
			var side := -signf(control.sc_lane) if absf(control.sc_lane)>0.2 else 1.0
			var lane := clampf(control.sc_lane+side*4.0,road_min,road_max)
			if to_safety_car<60.0 and absf(lane-control.sc_lane)>3.0 and lane_available(car,null,lane):
				pass_lane = lane
				if absf(car.lane-control.sc_lane)>2.9: room = INF
		target_speed = minf(target_speed,maxf(0.0,sqrt(maxf(0.0,reaction*reaction+control.sc_speed*control.sc_speed+2.0*decel*room))-reaction))
	var line_here := _scan_buf[Scan.HERE_LINE] if native_plan else line_for(index,car.s)
	var chosen := line_here
	if (in_queue and not control.ending and to_safety_car>28.0 and to_safety_car<80.0
			and not crowded and not overlap and not recovering and not braking_ahead
			and inside==0.0 and nearest_ahead>22.0 and car.speed>18 and car.speed<42 and line_wetness<0.15):
		var warm_lane := line_here+0.85*sin(elapsed*1.8+index)
		if lane_available(car,null,warm_lane):
			chosen = warm_lane
			target_speed = minf(target_speed,control.sc_speed+6.0+3.0*sin(elapsed*1.8+index))
	if not is_nan(pass_lane):
		chosen = pass_lane
		defend_until[index] = 0.0
	elif held_back or crowded or recovering:
		defend_until[index] = 0.0
	elif elapsed<defend_until[index]:
		if lane_available(car,null,cover_lane[index]):
			chosen = cover_lane[index]
		else:
			defend_until[index] = 0.0
	elif threatened and inside!=0.0 and braking_ahead and defended[index]!=clocks[index].lap:
		var lane := clampf(inside*4.5,road_min,road_max)
		if lane_available(car,null,lane):
			chosen = lane
			cover_lane[index] = lane
			defend_until[index] = elapsed+DEFEND_HOLD[skill]
			defended[index] = clocks[index].lap
	var line_ahead := _scan_buf[Scan.AHEAD_LINE] if native_plan else line_for(index,car.s+lookahead)
	if recovering:
		# Stay on the same side while traffic passes. Aim just inside the
		# edge once clear, then blend back to the normal line.
		var edge := here_limits.x if car.lane<0 else here_limits.y
		if absf(car.lane)>absf(edge):
			chosen = car.lane if clear_time[index]<0.35 else edge
		else:
			chosen = car.lane
		target_speed = minf(target_speed,12.0 if clear_time[index]<0.35 else 22.0)
		rival_bias[index] = chosen-line_here
	else:
		# Where the line itself crosses the road quickly, a move the same way is slower, or
		# the two together carry the car over the edge.
		var move := chosen-line_here-rival_bias[index]
		var crossing := maxf((line_ahead-line_here)*signf(move),0.0)/lookahead*car.speed
		rival_bias[index] = move_toward(rival_bias[index],chosen-line_here,dt*(3.0+traits.y-0.5)*(1.0-smoothstep(LINE_CROSSING.x,LINE_CROSSING.y,crossing)))
	if lowest>highest:
		# Squeezed between two cars: hold the middle, on the road, and drop back.
		lowest = clampf((lowest+highest)/2,road_min,road_max)
		highest = lowest
		target_speed *= 0.94
	rival_bias[index] = clampf(rival_bias[index],lowest-line_ahead,highest-line_ahead)
	if absf(rival_bias[index])>1.5 and not flat_out: target_speed *= 0.96
	var aim_lane := line_ahead+rival_bias[index]
	# Leave room for the sideways motion already carrying the car toward the verge.
	var outward_speed := car.linear_velocity.dot(car.road_right)*signf(car.lane)
	var predicted_lane := absf(car.lane)+maxf(outward_speed,0.0)*0.6
	var overshoot := maxf(predicted_lane-(road_max if car.lane>=0 else -road_min),0.0)
	aim_lane = clampf(aim_lane-signf(car.lane)*overshoot,lowest,highest)
	if mistake_kind[index]==LATE_BRAKE and not overlap and blocker<0 and inside!=0.0:
		# A rushed turn-in clips less of the inside. Fade the error after the apex.
		var distance := absf(mistake_apex[index]-car.s-lookahead)
		aim_lane = clampf(aim_lane-inside*1.25*(1.0-smoothstep(0.0,40.0,distance)),lowest,highest)
	if recovering:
		aim_lane = chosen
		if car.lane>=here_limits.x and car.lane<=here_limits.y: aim_lane = clampf(chosen,lowest,highest)
	var pedal := driver_pedal[index] if index<driver_pedal.size() else 0.40
	var throttle := clampf((target_speed-car.speed)*0.42,0,1)
	# Running out of road on a corner's exit, the driver lifts so the tyres can turn the car,
	# without braking, which would unsettle it. A car put back beside the edge of a narrow road
	# at a standstill has to drive away. On a straight the car only crosses to the braking side.
	if recovering:
		throttle = minf(throttle,0.28)
		if backwards and (conflict or car.linear_velocity.length()>3.0):
			return Vector3(0,0,0.65)
		if absf(car.body_slip)>0.14:
			# Release the pedals and steer toward the direction of travel to catch the rear.
			return Vector3(car.aim_turn(-car.body_slip),0,0)
	var steer_cmd := 0.0
	var error := 0.0
	if not recovering and car.native_wheels and _track_frames_ready and car._has_aim_corner_slot and car.aids.steering and not car._corner.is_empty():
		steer_cmd = car.aim_turn_at(car.s+lookahead,clampf(aim_lane,road_min,road_max))
		error = car._aim_error
	else:
		var aim := track.road(car.s+lookahead,aim_lane if recovering else clampf(aim_lane,road_min,road_max))
		var local := car.to_local(aim)
		error = atan2(-local.x,local.z)
		steer_cmd = car.aim_turn(error)
	if not recovering and overshoot>0.3 and car.speed>8.0 and not car.aero_zone: throttle *= clampf(1.0-(overshoot-0.3)*3.0,0.0,1.0)
	if ai and not recovering:
		throttle *= 1.0-0.24*wear*smoothstep(0.08,0.40,absf(error)+car.front_scrub)
		if heat>0 and braking_ahead: throttle *= 1.0-0.85*heat
		if car.engine_heat>LIFT_HEAT.x and throttle>0.0 and coasts(index): throttle = 0.0
	# Never override a traffic brake with an exit mistake or steer across a car alongside.
	if mistake_kind[index]==EXIT_SLIDE and (overlap or nearest_ahead<10.0+car.speed*0.45): end_mistake(index)
	return apply_mistake(index,Vector3(steer_cmd,throttle,clampf((car.speed-target_speed)*pedal,0,1)),dt)

# Whether car i, its engine overheating, is close enough to its next braking point to coast there.
func coasts(i: int) -> bool:
	var car := cars[i]
	var reach := lerpf(LIFT_AHEAD.x,LIFT_AHEAD.y,smoothstep(LIFT_HEAT.x,LIFT_HEAT.y,car.engine_heat))
	for k in range(1,4):
		if speed_for(i,car.s+reach*k/3.0)<car.speed*0.9: return true
	return false

# The chance a rival makes a mistake at the next braking zone.
func mistake_chance(i: int) -> float:
	if not is_ai(i): return 0.0
	var car := cars[i]
	var traits := traits_for(i)
	var chance: float = MISTAKE_CHANCE[int(profile.options.rival_skill)]*(1.45-0.8*traits.z)
	chance *= 1.0+pressure[i]*(1.45-traits.z)
	chance *= 1.0+0.5*smoothstep(0.72,1.0,car.brake_heat)
	return chance*(1.0+MISTAKE_WET*line_wetness*(1.5-traits.w)+MISTAKE_WORN*maxf(0.0,car.average_wear()-0.4)+MISTAKE_DAMAGE*(1.0-car.damage_pace())+MISTAKE_TYRE_HEAT*(1.0-car.temperature_keep()))

# Where a rival starts braking for a corner, it may roll for a mistake there.
func roll_mistake(i: int) -> void:
	var car := cars[i]
	if not is_ai(i) or not rival_mistakes or countdown>0 or mistake_kind[i]>=0 or car.s<next_roll[i] or control.state!=RaceControl.GREEN: return
	if speed_for(i,car.s+car.speed*0.6+20.0)>=car.speed*0.85: return
	next_roll[i] = car.s+MISTAKE_SPACING
	var kind := forced_mistake
	if kind<0:
		if mistake_rng.randf()>=mistake_chance(i): return
		var traits := traits_for(i)
		var late: float = MISTAKE_KINDS[0]*(0.6+traits.x+0.4*pressure[i])
		var lock: float = MISTAKE_KINDS[1]*(1.0+car.brake_heat+car.average_wear())
		var exit: float = MISTAKE_KINDS[2]*(0.5+traits.y+line_wetness*(1.0-traits.w))
		var pick := mistake_rng.randf()*(late+lock+exit)
		kind = LATE_BRAKE if pick<late else (LOCK_UP if pick<late+lock else EXIT_SLIDE)
	forced_mistake = -1
	mistakes[i] += 1
	mistake_kind[i] = kind
	mistake_timer[i] = -1.0
	mistake_extra[i] = mistake_rng.randf_range(LATE_BRAKE_EXTRA.x,LATE_BRAKE_EXTRA.y)
	# The corner's slowest point in the next 250 m.
	var apex := car.s
	var slowest := INF
	for ahead in range(0,250,5):
		var limit := speed_for(i,car.s+ahead)
		if limit<slowest:
			slowest = limit
			apex = car.s+ahead
	mistake_apex[i] = apex

# A lock-up brakes hard without ABS for LOCK_UP_TIME once the rival starts braking; an exit
# slide opens the throttle without traction or stability aids until the rear steps out or EXIT_SLIDE_TIME past
# the corner's slowest point. A late brake ends 25 m past that point.
func apply_mistake(i: int, command: Vector3, dt: float) -> Vector3:
	var kind := mistake_kind[i]
	if kind<0: return command
	var car := cars[i]
	match kind:
		LATE_BRAKE:
			if car.s>mistake_apex[i]+25.0: end_mistake(i)
		LOCK_UP:
			if mistake_timer[i]<0.0 and command.z>0.2: mistake_timer[i] = 0.0
			if mistake_timer[i]>=0.0:
				mistake_timer[i] += dt
				car.aids.abs = false
				command = Vector3(command.x,0.0,LOCK_UP_PEDAL)
				if mistake_timer[i]>LOCK_UP_TIME: end_mistake(i)
			elif car.s>mistake_apex[i]+25.0: end_mistake(i)
		EXIT_SLIDE:
			if mistake_timer[i]<0.0 and car.s>mistake_apex[i]: mistake_timer[i] = 0.0
			if mistake_timer[i]>=0.0:
				if absf(car.body_slip)>0.12:
					end_mistake(i)
					return Vector3(car.aim_turn(-car.body_slip),0,0)
				mistake_timer[i] += dt
				car.aids.traction = false
				car.aids.stability = false
				command = Vector3(command.x,1.0,0.0)
				if mistake_timer[i]>EXIT_SLIDE_TIME: end_mistake(i)
	return command

func end_mistake(i: int) -> void:
	if i<0 or i>=mistake_kind.size() or not is_ai(i): return
	mistake_kind[i] = -1
	mistake_timer[i] = -1.0
	cars[i].aids = {"steering":true,"traction":true,"abs":true,"stability":true}

func can_order_pit() -> bool:
	return session_active and mode=="race" and countdown<=0 and not finished and control.state!=RaceControl.RED and player_drives(0) \
		and not watching() and not clocks[0].out_of_race() and pit_phase[0]==0

func book_pit(compound: int) -> bool:
	if not can_order_pit() or compound<0 or compound>=Tyres.NAMES.size(): return false
	next_compound[0] = compound
	pit_called[0] = true
	return true

# The player asks for a stop at the next pit entry, or cancels one not yet started.
func call_pit() -> void:
	if not can_order_pit(): return
	if pit_called[0]:
		pit_called[0] = false
		notify_driver("Pit stop cancelled")
		return
	# Online the race does not stop for the tyre choice: it is made on the radio's pit orders
	# while driving.
	if online.shared_race():
		radio.open_orders(hud.using_pad)
		return
	clear_hold()
	radio.dismiss()
	stop_rumble()
	get_tree().paused = true
	menu.show_page("pit_tyres")

# Moves a car through its stop: in at the entry, stopped at its box, out at the exit.
func update_pit(i: int, dt: float) -> void:
	if pit_phase[i]==0 and not pit_called[i] and not player_drives(i): return
	var car := cars[i]
	var d := track.pit_approach(car.s)
	match pit_phase[i]:
		0:
			var enter := player_entered_pits() if player_drives(i) else pit_called[i] and d>PIT_ENTRY_TRIGGER and d<10.0
			if enter:
				pit_phase[i] = 1 if pit_called[i] else PIT_THROUGH
				pit_called[i] = false
				clocks[i].pit_entry_laps.append(clocks[i].lap)
				reset_rival_focus(i)
				end_mistake(i)
				if i==0: notify_driver("Pit entry" if pit_phase[i]==1 else "Drive through · no stop booked")
				elif has_player_radio(): radio.rival_pitting(i)
		1:
			var box := box_of(i)
			# Stopped at the box once fully across in the box lane; a car still turning in creeps on
			# up to PIT_OVERRUN metres past the mark.
			var across := in_box_lane(car)
			if (box-d<1.5 and car.speed<1.5 and across) or (box-d<-1.5 and car.speed<0.5 and car.lane*track.pit_side>Track.PIT_BOX-1.5) or box-d<-PIT_OVERRUN:
				pit_phase[i] = 2
				if pit_retire[i]:
					pit_timer[i] = 0.0
					car.retire("engine")
					return
				pit_wing[i] = 1 if car.front_wing>=WING_CHANGE_FROM else 0
				pit_delay[i] = 0.0
				pit_slow_wheel[i] = -1
				var luck := pit_rng.randf()
				if luck<STUCK_NUT_CHANCE+pit_slow_chance[i]:
					var late := STUCK_NUT if luck<STUCK_NUT_CHANCE else SLOW_STOP
					pit_delay[i] = pit_rng.randf_range(late.x,late.y)
					pit_slow_wheel[i] = pit_rng.randi_range(0,3)
				pit_extra[i] = pit_day[i]+pit_rng.randf_range(PIT_SPREAD.x,PIT_SPREAD.y)+pit_delay[i]
				pit_total[i] = PIT_SERVICE+pit_extra[i]+(WING_CHANGE if pit_wing[i] else 0.0)
				pit_timer[i] = pit_total[i]
			elif d>track.pit_length():
				pit_phase[i] = 0
		2:
			var working := pit_timer[i]>0.0
			pit_timer[i] -= dt
			# Once the other three wheels are on, the player hears why the car is still held.
			var worked := pit_total[i]-pit_timer[i]
			if i==0 and pit_delay[i]>=STUCK_NUT.x and worked>=PIT_SERVICE and worked-dt<PIT_SERVICE:
				notify_driver("Wheel nut stuck · stay on the brakes")
			if working and pit_timer[i]<=0.0:
				car.fit_new_tyres(next_compound[i])
				var wing := pit_wing[i]==1
				if wing: car.repair_front_wing()
				tyre_metres[i] = 0.0
				clocks[i].stops += 1
				if clocks[i].capture_lap_details: clocks[i].pit_laps.append(maxi(1,clocks[i].lap))
				if i==0:
					mark_running_round()
					refresh_guide()
					notify_driver("New %s tyres%s · %.1f s%s" % [Tyres.NAMES[car.compound].to_lower()," and front wing" if wing else "",pit_total[i]," · stuck wheel nut" if pit_delay[i]>=STUCK_NUT.x else (" · slow stop" if pit_delay[i]>0.0 else " stop")])
			# The crew holds the car while another comes down the lane.
			if pit_timer[i]<=0.0 and release_clear(i):
				pit_phase[i] = 3
				if i==0 and pit_timer[i]<-0.3: notify_driver("Released · held %.1f s for traffic" % -pit_timer[i])
		3, PIT_THROUGH:
			if d>=track.pit_length()-1.0 or d<-1.0:
				pit_phase[i] = 0
				# Rejoin from this side of the road and drift back to the racing line.
				passing[i] = -1
				defend_until[i] = 0.0
				rival_bias[i] = car.lane-line_for(i,car.s+clampf(5+car.speed*0.37,6,30))
				if i==0: notify_driver("Pit exit")

# Whether car i may leave its box: no car coming down the pit lane behind it, and not going to
# stop at a box before this one, is alongside or would reach it within RELEASE_GAP seconds.
func release_clear(i: int) -> bool:
	var box := box_of(i)
	for j in range(cars.size()):
		var other := cars[j]
		if j==i or not other.visible or other.speed<1.0: continue
		var d := track.pit_approach(other.s)
		if d<-30.0 or d>box+4.0: continue
		# Only cars in the pit lane: cars racing down the straight beside it pass on the road.
		if is_remote(j):
			if other.lane*track.pit_side<Track.PIT_WALL+0.5: continue
		elif pit_phase[j]==0 or (pit_phase[j]==1 and box_of(j)<box-1.0): continue
		var behind := box-d
		if behind<8.0 or behind/minf(other.speed,Track.PIT_SPEED)<RELEASE_GAP: return false
	return true

# Whether a car is straight enough in the box lane that no corner of it reaches a car in the
# fast lane: its innermost corner at least PIT_ROOM clear of one, and within PIT_STRAIGHT of
# the lane's direction.
func in_box_lane(car: Car) -> bool:
	var lean := car.global_transform.basis.z.dot(across_way(car))
	return body_span(car,lean).x>=Track.PIT_FAST+Car.BODY_SIZE.x*0.5+PIT_ROOM and absf(lean)<sin(PIT_STRAIGHT)

# The direction to the driver's right across the way a car is on: the road, or the pit lane's path.
func across_way(car: Car) -> Vector3:
	return track.pit_frame(car.s).basis.x if car.on_pit_route else track.across(car.s)

# How far in and out from the centreline toward the pit lane a car's corners reach, given the
# sine of its angle to the road.
func body_span(car: Car, lean: float) -> Vector2:
	var middle := car.lane*track.pit_side
	var half := Car.BODY_SIZE.z*0.5*absf(lean)+Car.BODY_SIZE.x*0.5*sqrt(maxf(0.0,1.0-lean*lean))
	return Vector2(middle-half,middle+half)

# Whether a car d metres into the pit lane follows pitting car j in where the lane narrows at
# the entry: both still in the entry, j ahead.
func merging_behind(j: int, d: float) -> bool:
	if pit_phase[j]==0 or d>=track.pit_taper+10.0 or clocks[j].out_of_race(): return false
	var theirs := track.pit_approach(cars[j].s)
	return theirs>d and theirs<track.pit_taper+20.0

# Whether car i's team-mate is at their shared box, or gets there first.
func box_taken(i: int, d: float) -> bool:
	var slot := pit_slot[i] if i<pit_slot.size() else i
	for j in range(cars.size()):
		if j==i or pit_phase[j]==0 or not cars[j].visible or (pit_slot[j] if j<pit_slot.size() else j)!=slot: continue
		var theirs := track.pit_approach(cars[j].s)
		if pit_phase[j]==2 or (pit_phase[j]==1 and theirs>d) or (pit_phase[j]==3 and theirs<box_of(i)+PIT_QUEUE):
			return true
	return false

# How far out from the centreline, toward the pit lane, cars drive d metres into the lane;
# negative on the approach, where they move across from the racing line.
func pit_path(s: float, d: float) -> float:
	if d>=0.0: return track.pit_lane_at(d)*track.pit_side
	return lerpf(track.line_at(s)*track.pit_side,track.pit_join,smoothstep(track.pit_cross_from,-20.0,d))

# Whether a car stands where others drive into, along or out of the pit lane.
func blocks_pits(car: Car) -> bool:
	var d := track.pit_approach(car.s)
	var span := track.pit_length()
	if d< -100.0 or d>span+10.0: return false
	var reach := body_span(car,car.global_transform.basis.z.dot(across_way(car)))
	# Behind the pit wall every part of the lane is somebody's way through or box.
	if d>track.pit_taper and d<span-track.pit_merge(): return reach.y>Track.PIT_WALL and reach.x<Track.PIT_EDGE
	var path := pit_path(car.s,minf(d,span))
	var half := Car.BODY_SIZE.x*0.5+PIT_ROOM
	return reach.x<path+half and reach.y>path-half

# Where to pass car j, stopped ahead on the way into the pits: beside it on the side nearer to
# out, on tarmac. INF when there is no room on either side.
func way_round(j: int, out: float) -> float:
	var other := cars[j]
	var reach := body_span(other,other.global_transform.basis.z.dot(across_way(other)))
	var half := Car.BODY_SIZE.x*0.5
	var inside := reach.x-PIT_ROOM-half
	var outside := reach.y+PIT_ROOM+half
	var d := track.pit_approach(other.s)
	var paved := track.edge_at(other.s,track.pit_side)
	if d>=0.0 and d<=track.pit_length(): paved = maxf(paved,track.pit_width(d))
	var fits := outside+half<=paved
	if fits and absf(outside-out)<=absf(inside-out): return outside
	# On the road's side there must be room left to get back across before the pit wall.
	if d<track.pit_taper*0.5: return inside
	return outside if fits else INF

# A car making a stop that cannot move with nothing in its way, say knocked round against the
# pit wall, would close the lane to everyone: after PIT_STUCK seconds it is put straight.
func watch_pit_car(i: int, command: Vector3, dt: float) -> void:
	if pit_phase[i]==2 or cars[i].speed>0.5 or command.y<0.1:
		clocks[i].stalled = 0
		return
	clocks[i].stalled += dt
	if clocks[i].stalled>PIT_STUCK: straighten_in_pits(i)

# Puts a car back in the fast lane, facing along it, close to where it is and clear of the
# others. A car on its way to its box needs room before it to turn in. Tried again each tick
# until there is a clear place.
func straighten_in_pits(i: int) -> void:
	var car := cars[i]
	var d := track.pit_approach(car.s)
	var from := minf(d,box_of(i)-26.0) if pit_phase[i]==1 else d
	for shift: float in [0.0,-5.0,5.0,-10.0,10.0,-15.0,-20.0]:
		if pit_phase[i]==1 and from+shift>box_of(i)-26.0: continue
		var station := car.s+from+shift-d
		var out := pit_path(station,from+shift)
		var clear := true
		for other in cars:
			if other==car or not other.visible or absf(other.lane*track.pit_side-out)>2.6: continue
			var behind := track.pit_ahead(other.s,station)
			# Room to stop for a car coming down the lane behind.
			var room := PIT_GAP-2.0+other.speed*other.speed/(2.0*PIT_FOLLOW_BRAKE) if behind>0.0 else PIT_GAP-2.0
			if absf(behind)<room:
				clear = false
				break
		if not clear: continue
		var lane := out*track.pit_side
		var original_lane := car.home_lane
		car.place(track.pit_road(station,lane),track.pit_direction(station),station,lane,track.surface_up(station))
		car.on_pit_route = track.pit_stretch(station)!=null
		car.home_lane = original_lane
		clocks[i].last_legal = minf(clocks[i].last_legal,station)
		clocks[i].recoveries += 1
		clocks[i].stalled = 0
		return

# Drives a car through the pit lane: the fast lane at the limit, the box lane at its box. Lateral
# positions here are metres out from the centreline toward the pit lane.
func pit_input(i: int) -> Vector3:
	var car := cars[i]
	if pit_phase[i]==2: return Vector3(0,0,1)
	var d := track.pit_approach(car.s)
	var box := box_of(i)
	var span := track.pit_length()
	var side := track.pit_side
	# Near the box the car looks less far ahead, to turn in and out of it more sharply.
	var lookahead := clampf(4.0+car.speed*0.35,5.0,16.0)
	var turning_out := pit_phase[i]==3 and car.lane*side>Track.PIT_FAST+0.5
	if absf(d-box)<18.0 or turning_out: lookahead = clampf(2.5+car.speed*0.35,3.0,16.0)
	# From here on lookahead counts road metres; on the lane's own path they differ from those driven.
	var look := lookahead
	if track.pit_stretch(car.s)!=null: lookahead *= lookahead/maxf(1.0,track.pit_ahead(car.s,car.s+lookahead))
	var ahead := d+lookahead
	var out := track.pit_lane_at(ahead)*side
	# Its walls run to the taper: turn towards the road only past them.
	if track.pit_stretch(car.s)!=null and ahead>span-track.pit_merge(): out = maxf(out,Track.PIT_FAST)
	if player_drives(i) and d>=0.0 and d<track.pit_taper:
		# An early entrant is already outside the road. Don't steer back into traffic.
		out = maxf(out,track.edge_at(car.s+lookahead,side)+0.5)
	if ahead<0.0:
		# On the approach, follow the racing line, then move across to the pit lane's side of the road.
		out = lerpf(line_for(i,car.s+lookahead)*side,track.pit_join,smoothstep(track.pit_cross_from,-20.0,ahead))
	# Reach the target before the line. A falling target at the line leaves
	# the car above it while the proportional brake controller catches up.
	var braking_room := maxf(0.0,track.pit_limit_start()-d-Track.PIT_SPEED*PIT_BRAKE_LEAD)
	# Cars usually come in on worn tyres, which brake and corner less; a wet road needs more room.
	var pace := car.condition_pace()*(1.0-PIT_WET_MARGIN*line_wetness)
	var limit := sqrt(Track.PIT_SPEED*Track.PIT_SPEED+2.0*11.0*pace*pace*braking_room)
	var into_box := false
	var mine := car.lane*side
	var width := Car.BODY_SIZE.x
	if pit_phase[i]==1:
		if box_taken(i,d):
			# Its team-mate is at the box: wait in the fast lane short of it.
			limit = minf(limit,sqrt(maxf(0.0,2.0*4.5*(box-PIT_QUEUE-d-0.6))))
		else:
			into_box = true
			out = lerpf(out,Track.PIT_BOX,1.0-smoothstep(4.0,26.0,box-ahead)) if box-ahead>0.0 else Track.PIT_BOX
			# Aim beyond the box lane's line while well short of it, to get across sooner.
			if box-ahead<=4.0 and mine<Track.PIT_BOX-0.6: out = minf(Track.PIT_BOX+0.6*(Track.PIT_BOX-mine),Track.PIT_EDGE-width*0.5-0.1)
			# Stop at the mark once across; a car still turning in creeps on past it.
			if in_box_lane(car): limit = minf(limit,sqrt(maxf(0.0,2.0*4.5*(box-d-0.6))))
			else: limit = minf(limit,maxf(1.8,sqrt(maxf(0.0,2.0*4.5*(box+PIT_OVERRUN-0.6-d)))))
	elif pit_phase[i]==3:
		out = lerpf(Track.PIT_BOX,out,smoothstep(0.0,8.0,ahead-box))
		# Leave slowly until back in the fast lane, aiming a little inside it to get there sooner.
		if turning_out:
			limit = minf(limit,7.0)
			if ahead-box>=8.0: out = maxf(Track.PIT_FAST-0.4*(mine-Track.PIT_FAST),Track.PIT_FAST-0.3)
	if pit_phase[i] in [3,PIT_THROUGH] and d>track.pit_limit_end(): limit = 90.0
	if d>=track.pit_limit_start() and d<=track.pit_limit_end(): limit = minf(limit,Track.PIT_SPEED)
	if track.pit_route!=null: limit = minf(limit,track.pit_route.speed_at(d)*pace)
	limit = minf(limit,track.pit_bend_speed(d)*pace)
	if d<track.pit_taper and is_finite(track.pit_entry_speed):
		limit = minf(limit,sqrt((track.pit_entry_speed*pace)**2+2.0*Track.PitRoute.BRAKES*maxf(0.0,-track.pit_taper-d)))
	# Where the lane joins the road, also keep to a speed the bend allows on this line.
	if d<track.pit_taper or d>span-track.pit_merge(): limit = minf(limit,track.target_speed(car.s+lookahead)*0.9*pace)
	# Pass a car in the other pit lane beside it: from a car's length behind it to just ahead,
	# the aim stays a car's width and PIT_ROOM clear of it. A car leaving its box passes the car in
	# the next box on the fast lane's side, and stays in the box lane for a car in the fast lane
	# that would be beside it within PIT_YIELD seconds. Cars beyond the box a car is turning into
	# are not in its way.
	var reach := Car.BODY_SIZE.z+PIT_ROOM
	# Centre to centre, with room for either car to stand at an angle.
	var room := width+PIT_ROOM+0.4
	var lower := -INF
	var upper := INF
	var upper_ahead := INF
	var in_lane := mine>Track.PIT_WALL-1.0
	var leaving := pit_phase[i]==3 and mine>Track.PIT_FAST+1.2
	var my_span := body_span(car,car.global_transform.basis.z.dot(across_way(car)))
	# A stopped car on the way in is passed where there is room, whatever stopped it: a wreck, a
	# breakdown, or a car still in the race that is not making a stop itself.
	var rounding := -1
	if d<track.pit_taper and not in_lane:
		var nearest := PIT_FOLLOW
		for j in range(cars.size()):
			var other := cars[j]
			if j==i or not other.visible or other.speed>1.0 or (pit_phase[j]!=0 and not clocks[j].out_of_race()): continue
			var gap := track.pit_ahead(car.s,other.s)
			if gap< -reach or gap>nearest: continue
			var their_span := body_span(other,other.global_transform.basis.z.dot(across_way(other)))
			var path := pit_path(other.s,track.pit_approach(other.s))
			if their_span.x>path+width*0.5+PIT_ROOM or their_span.y<path-width*0.5-PIT_ROOM: continue
			var beside := way_round(j,mine if gap<reach else path)
			if beside==INF: continue
			nearest = gap
			rounding = j
			out = beside
			limit = minf(limit,sqrt(PIT_ROUND*PIT_ROUND+2.0*PIT_FOLLOW_BRAKE*maxf(0.0,gap-PIT_GAP-8.0)))
	pit_near.clear()
	pit_clear.clear()
	for j in range(cars.size()):
		var other := cars[j]
		if j==i or not other.visible: continue
		var gap := track.pit_ahead(car.s,other.s)
		var theirs := other.lane*side
		var fast := theirs>Track.PIT_WALL and theirs<Track.PIT_FAST+1.2
		if gap< -reach-(other.speed*PIT_YIELD if leaving and fast else 0.0) or gap>PIT_FOLLOW: continue
		pit_near.append(j)
		# The room between the two cars' nearest corners across the lane.
		var spare := absf(theirs-mine)-width
		if absf(theirs-mine)<6.0:
			var their_span := body_span(other,other.global_transform.basis.z.dot(across_way(other)))
			spare = their_span.x-my_span.y if theirs>mine else my_span.x-their_span.y
		pit_clear.append(spare)
		# In the pit lane only cars in it count; on the road into it, every car alongside does,
		# apart from a pitting car fully ahead where the lane narrows: that one is followed in.
		if (in_lane and theirs<Track.PIT_WALL) or gap>reach+look+2.0: continue
		if gap>reach and merging_behind(j,d): continue
		if into_box and gap>box-d+PIT_OVERRUN+Car.BODY_SIZE.z+0.3: continue
		if j==rounding: continue
		var apart := theirs-mine
		# When a racing car blocks the route across, brake to tuck in behind
		# it. Holding alongside all the way to the wall leaves no turn-in room.
		if d<track.pit_taper and pit_phase[j]==0 and gap>0.0 and apart>=0.0 and theirs<out+room:
			var closing := maxf(0.0,car.speed-other.speed)
			var safe_gap := PIT_GAP+closing*0.5
			limit = minf(limit,maxf(0.0,other.speed+gap-safe_gap))
			if gap>=safe_gap: continue
		if apart>=1.2 or (pit_phase[i]==3 and gap>0.0 and absf(apart)<1.2 and theirs>Track.PIT_FAST+1.5):
			upper = minf(upper,theirs-room)
			if gap>0.0: upper_ahead = minf(upper_ahead,theirs-room)
		elif apart<=-1.2: lower = maxf(lower,theirs+room)
	# Never inside the fast lane, toward the pit wall: a car in the way there is braked for below.
	if in_lane: upper = maxf(upper,Track.PIT_FAST-0.1)
	if lower<=upper: out = clampf(out,lower,upper)
	else:
		# Hemmed in on both sides: hold the line and go slowly.
		out = clampf(mine,upper,lower)
		limit = minf(limit,3.0)
	# A car that cannot turn into its box for a car in the way ahead waits short of it in the fast
	# lane. One in the way behind is left behind.
	if into_box and upper_ahead<Track.PIT_BOX-1.0 and box-d<12.0:
		limit = minf(limit,sqrt(maxf(0.0,2.0*4.5*(box-PIT_QUEUE-d))))
	# Brake for a car ahead in this car's way, early enough to stop PIT_GAP metres behind it. Where
	# the pit lane narrows to one lane at the entry, a pitting car gives way to one already ahead.
	# A car leaving its box, while still clear of the fast lane, lets a moving car in it go by
	# first; once it has started across, the car in the fast lane brakes for it instead. Beside a
	# stopped car it drives on in the box lane and crosses ahead of it.
	for k in range(pit_near.size()):
		var j := pit_near[k]
		var other := cars[j]
		var gap := track.pit_ahead(car.s,other.s)
		var theirs := other.lane*side
		var clear := pit_clear[k]>=PIT_CLEAR
		if leaving and theirs>Track.PIT_WALL and theirs<Track.PIT_FAST+1.2 and gap<=reach and clear and other.speed>3.0:
			limit = minf(limit,other.speed-3.0 if gap>=-reach else 3.0)
		if gap<=0.0: continue
		if j==rounding:
			# Not yet far enough across: stop short of it only when nearly there.
			if not clear: limit = minf(limit,maxf(2.0,sqrt(maxf(0.0,2.0*PIT_FOLLOW_BRAKE*(gap-reach-1.0)))))
			continue
		var merging := merging_behind(j,d)
		var beside := clear or (gap>PIT_GAP and absf(theirs-out)>=room)
		# A racing car can sweep across the entrance while the pitting car
		# closes from behind. Check lateral clearance at the projected overlap.
		if beside and d<track.pit_taper and pit_phase[j]==0 and gap>reach and car.speed>other.speed:
			var time_to_overlap := (gap-reach)/(car.speed-other.speed)
			if time_to_overlap<0.8:
				var drift := other.linear_velocity.dot(other.road_right)-car.linear_velocity.dot(car.road_right)
				if absf(theirs-mine)+signf(theirs-mine)*side*drift*time_to_overlap<room:
					beside = false
		if merging or not beside:
			var v := maxf(0.0,other.speed)
			limit = minf(limit,sqrt(maxf(0.0,v*v+2.0*PIT_FOLLOW_BRAKE*(gap-PIT_GAP))))
			# Drop back firmly behind a pitting car ahead before the lanes meet.
			if merging: limit = minf(limit,maxf(0.0,v+gap-PIT_GAP))
	# Short of a stretch where the lane is one car wide, a car still in the box lane lets those in the
	# fast lane go first.
	if leaving and lower>Track.PIT_FAST+1.5:
		var narrows := track.pit_narrows_after(d)-PIT_MERGE_ROOM-d
		limit = minf(limit,sqrt(maxf(0.0,2.0*4.5*narrows)))
	# The lane's own path is one car wide, between walls.
	if track.pit_stretch(car.s+lookahead)!=null: out = clampf(out,Track.PIT_FAST-1.5,Track.PIT_FAST+1.5)
	var aim := track.pit_road(car.s+lookahead,out*side)
	var local := car.to_local(aim)
	var error := atan2(-local.x,local.z)
	return Vector3(car.aim_turn(error),clampf((limit-car.speed)*0.42,0,1),clampf((car.speed-limit)*0.40,0,1))

# Whether car i stands in its own pit box.
func in_box(i: int) -> bool:
	var car := cars[i]
	return car.speed<1.5 and absf(car.lane*track.pit_side-Track.PIT_BOX)<1.5 and absf(box_of(i)-track.pit_approach(car.s))<PIT_OVERRUN+1.0

# Calls a car in to retire when its engine would not last another lap. Not on the last lap.
func heat_call(i: int) -> void:
	var heat := cars[i].engine_heat
	var rise := heat-called_heat[i]
	called_heat[i] = heat
	pit_retire[i] = 0
	if pit_phase[i]>0 or race_laps-clocks[i].lap<1: return
	if heat>=RETIRE_HEAT.x and rise>0.0 and heat+rise>=RETIRE_HEAT.y:
		pit_retire[i] = 1
		pit_called[i] = true

# Each race's luck: how good a day every crew and driver have at their stops, and how reliable
# every car is. Nobody is told, and no team is always good or bad.
func draw_luck() -> void:
	fault_at.fill(INF)
	var crews := {}
	for i in range(cars.size()):
		var box := pit_slot[i]
		if not crews.has(box):
			crews[box] = [pit_rng.randf_range(CREW_DAY.x,CREW_DAY.y),pit_rng.randf_range(SLOW_STOP_CHANCE.x,SLOW_STOP_CHANCE.y),fault_rng.randf_range(-1.0,1.0)]
		var crew: Array = crews[box]
		pit_day[i] = crew[0]+pit_rng.randf_range(DRIVER_MARKS.x,DRIVER_MARKS.y)
		pit_slow_chance[i] = crew[1]
		fault_chance[i] = FAULT_CHANCE*pow(FAULT_SPREAD,crew[2]+fault_rng.randf_range(-1.0,1.0))

# At the start of a lap: whether car i breaks down on it, and where. A car driven at another
# computer breaks down there.
func roll_fault(i: int) -> void:
	fault_at[i] = INF
	if not random_faults or is_remote(i) or clocks[i].out_of_race(): return
	if fault_rng.randf()<fault_chance[i]: fault_at[i] = cars[i].s+fault_rng.randf()*track.length_m

func break_down(i: int) -> void:
	fault_at[i] = INF
	var car := cars[i]
	var shares := PackedFloat32Array(FAULT_SHARES)
	if not car.ers_working(): shares[Fault.ERS] = 0.0
	var kind := forced_fault if forced_fault>=0 else int(fault_rng.rand_weighted(shares))
	match kind:
		Fault.ENGINE: car.retire("engine")
		Fault.COOLING: car.cooling = maxf(car.cooling,fault_rng.randf_range(FAULT_LEAK.x,FAULT_LEAK.y))
		Fault.ERS: car.ers_fault = maxf(car.ers_fault,Car.ERS_LIMP)
		Fault.BRAKES: car.brake_wear = maxf(car.brake_wear,fault_rng.randf_range(FAULT_BRAKES.x,FAULT_BRAKES.y))
	if i==0 and has_player_radio(): radio.fault_call(kind)

# Decide once on the approach, while there is still room to take the pit entry.
func plan_stop(i: int) -> void:
	var laps_left := race_laps-clocks[i].lap
	if laps_left<1 or clocks[i].lap<1 or pit_called[i] or pit_phase[i]>0 or tyre_metres[i]<track.length_m*0.5: return
	var car := cars[i]
	var worn := car.average_wear()
	var per_lap := worn/tyre_metres[i]*track.length_m
	var at_line := worn+per_lap*(clocks[i].lap*track.length_m+Track.LINE-car.s)/track.length_m
	var limit: float = PIT_PLAN_WEAR+PIT_MARGIN[i%PIT_MARGIN.size()]
	if at_line+per_lap*laps_left<=limit+0.10: return
	var soft_projection: float = per_lap/Tyres.WEAR[car.compound]*laps_left
	var replacement := Tyres.SOFT if soft_projection<=limit+0.05 else Tyres.HARD
	if at_line+per_lap<=limit:
		var stop := replacement==Tyres.SOFT
		if control.state==RaceControl.GREEN and Tyres.is_slick(car.compound) and tyre_suits(car.compound):
			if crowded_exit(i): return
			if not stop and soft_projection*Tyres.WEAR[replacement]<=limit:
				stop = can_undercut(i,replacement,soft_projection*Tyres.WEAR[replacement]/laps_left)
			if stop and rival_entering_traffic(i): return
		if not stop: return
	next_compound[i] = suited_tyre(replacement)
	pit_called[i] = true

func crowded_exit(i: int, ignore := -1) -> bool:
	var loss := radio.pit_loss(i)
	for j in range(cars.size()):
		if j==i or j==ignore or pit_phase[j]!=0 or not cars[j].visible or clocks[j].out_of_race(): continue
		var gap := radio.signed_gap(j,true,i)+loss
		if gap>=-0.5 and gap<2.0: return true
	return false

func rival_entering_traffic(i: int) -> bool:
	for j in range(cars.size()):
		if pit_phase[j]!=1 or clocks[j].out_of_race() or not cars[j].visible: continue
		var distance := wrapf(cars[j].s-cars[i].s,-track.length_m*0.5,track.length_m*0.5)
		if distance>0 and distance<300.0 and crowded_exit(j,i): return true
	return false

# Estimate whether one lap on fresh tyres can erase the gap before the rival stops.
func can_undercut(i: int, replacement: int, fresh_wear: float) -> bool:
	var fresh_grip := Tyres.road_grip(replacement,line_wetness)*(1.0-Car.wear_loss(fresh_wear*0.5))
	var lap := clocks[i].last_lap
	for j in range(cars.size()):
		if j==i or pit_phase[j]!=0 or not cars[j].visible or clocks[j].out_of_race(): continue
		var gap := radio.signed_gap(j,false,i)
		if gap<=0 or gap>2.0 or not Tyres.is_slick(cars[j].compound): continue
		var rival_grip := Tyres.road_grip(cars[j].compound,line_wetness)*(1.0-Car.wear_loss(cars[j].average_wear()))
		if lap<=0: lap = track.estimate_lap()
		if (fresh_grip-rival_grip)*lap*0.5>gap: return true
	return false

# A rival changes tyres when the road's water no longer suits them: slicks to intermediates
# as the rain soaks the line, intermediates to wets in standing water, and back as the line
# dries. Each car calls it a little earlier or later than the others. Not on the last lap.
func weather_call(i: int) -> void:
	if pit_called[i] or pit_phase[i]>0 or race_laps-clocks[i].lap<1: return
	var car := cars[i]
	var margin := TYRE_CALL_MARGIN+TYRE_CALL_SPREAD*float(i%4)/3.0
	var laps_left := race_laps-clocks[i].lap+1
	var slick := Tyres.SOFT if laps_left-1<=Tyres.estimated_laps(Tyres.SOFT) else Tyres.HARD
	var want := car.compound
	match car.compound:
		Tyres.INTER:
			if line_wetness>Tyres.WET_FROM+margin: want = Tyres.WET
			elif line_wetness<Tyres.INTER_FROM-margin: want = slick
		Tyres.WET:
			if line_wetness<Tyres.WET_FROM-margin: want = Tyres.suited(line_wetness,slick)
		_:
			if line_wetness>Tyres.INTER_FROM+margin: want = Tyres.suited(line_wetness)
	if want!=car.compound:
		next_compound[i] = want
		pit_called[i] = true

func is_ai(i: int) -> bool:
	return i>=0 and i<drivers.size() and drivers[i]==Driver.AI

func is_remote(i: int) -> bool:
	return i>=0 and i<drivers.size() and drivers[i]==Driver.REMOTE

# A player at another computer takes over a rival's car, from where it is now. The rival's plans
# are dropped: that player drives, stops and recovers the car at their own computer.
func hand_to_remote(i: int) -> void:
	# Car 0 is driven elsewhere only while watching.
	if not (is_ai(i) or (i==0 and watching() and drivers[0]==Driver.LOCAL)): return
	var car := cars[i]
	reset_rival_focus(i)
	end_mistake(i)
	pit_called[i] = false
	pit_retire[i] = 0
	pit_phase[i] = 0
	remote_pitting.erase(i)
	drivers[i] = Driver.REMOTE
	remotes[i] = RemoteDriver.new()
	remotes[i].push(car.snapshot(race_clock()))
	# It is moved by the states received for it, with no gravity of its own; a frozen car (one
	# taken off the track) can still be moved.
	car.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	car.gravity_scale = 0.0

# The rival AI takes the car back, say when its player leaves, and drives on from where the car
# was last drawn at the speed last received for it, easing back onto its own line.
func hand_to_ai(i: int) -> void:
	if not is_remote(i): return
	var car := cars[i]
	var newest: Dictionary = remotes[i].states[-1] if not remotes[i].is_empty() else {}
	drivers[i] = Driver.AI
	remote_pitting.erase(i)
	remotes[i] = null
	car.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	car.gravity_scale = 1.0
	if car.visible and (i>=clocks.size() or not clocks[i].out_of_race()):
		car.freeze = false
		if not newest.is_empty():
			car.linear_velocity = newest.velocity
			car.angular_velocity = newest.angular
		car.reset_physics_interpolation()
	passing[i] = -1
	defend_until[i] = 0.0
	rival_bias[i] = car.lane-line_for(i,car.s+clampf(5+car.speed*0.37,6,30))
	mistake_kind[i] = -1
	next_roll[i] = car.s+MISTAKE_SPACING
	if i<clocks.size(): clocks[i].stalled = 0

# A state received for a car driven at another computer, stamped with this session's clock.
func receive_remote(i: int, state: Dictionary) -> void:
	if is_remote(i): remotes[i].push(state)

# Remote pit reports are for radio only. Missing reports from older clients are unknown.
func rival_pit_state(i: int) -> Variant:
	if is_remote(i): return remote_pitting.get(i)
	return pit_phase[i]>0

# The host relays the pit state it has heard from remote cars with their other timing fields.
func timing(i: int) -> Dictionary:
	var clock := clocks[i]
	var report := {"fin":clock.finished_at,"pen":clock.penalty,"stops":clock.stops,"ret":clock.retired,"at":clock.retired_at,"laps":Array(clock.lap_times)}
	report.clean = clock.lap_clean.duplicate()
	var pitting: Variant = rival_pit_state(i)
	if pitting is bool: report.pitting = pitting
	return report

# The timing reported for a car driven at another computer replaces this computer's own; a
# retirement reported for it is handled as if the car had retired here.
func apply_timing(i: int, report: Dictionary) -> void:
	if not is_remote(i) or i>=clocks.size(): return
	var clock := clocks[i]
	var fin := float(report.get("fin",-1.0))
	var pen := float(report.get("pen",0.0))
	var laps: Variant = report.get("laps",[])
	if not is_finite(fin) or not is_finite(pen) or not laps is Array or laps.size()>race_laps+1: return
	var times := PackedFloat32Array()
	for value: Variant in laps:
		var t := float(value)
		if not is_finite(t) or t<0.0 or t>3600.0: return
		times.append(t)
	clock.finished_at = fin if fin>=0.0 else -1.0
	var previous_penalty := clock.penalty
	clock.penalty = clampf(pen,0.0,600.0)
	clock.stops = clampi(int(report.get("stops",0)),0,99)
	clock.lap_times = times
	var clean: Variant = report.get("clean",[])
	clock.lap_clean.resize(times.size())
	for k in range(times.size()):
		clock.lap_clean[k] = clean is Array and clean.size()==times.size() and clean[k] is bool and clean[k]
	var reason := str(report.get("ret",""))
	if reason!="" and RETIRE_REASONS.has(reason) and clock.retired.is_empty() and clock.finished_at<0:
		cars[i].retired = reason
		retire_car(i)
		var at := float(report.get("at",elapsed))
		if is_finite(at): clock.retired_at = minf(at,elapsed)
	var pitting: Variant = report.get("pitting")
	if not pitting is bool or clock.out_of_race():
		remote_pitting.erase(i)
	else:
		var entered: bool = pitting and not remote_pitting.get(i,false)
		remote_pitting[i] = pitting
		if entered and i>0 and has_player_radio(): radio.rival_pitting(i)
	if previous_penalty!=clock.penalty and has_player_radio(): radio.penalty_changed()

# A car taken off the track: hidden, still and out of everyone's way.
func withdraw_car(i: int) -> void:
	var car := cars[i]
	car.visible = false
	car.freeze = true
	car.collision_layer = 0
	car.collision_mask = 0
	car.stop_audio()

# The name a car shows in results and over the car; empty gives it back its driver's name.
func set_shown_name(i: int, value: String, said := "") -> void:
	if i<=0 or i>=cars.size(): return
	if value=="": shown_names.erase(i)
	else: shown_names[i] = value
	if value=="" or said=="": spoken_names.erase(i)
	else: spoken_names[i] = said
	name_tags[i-1].text = driver_name(i).to_upper()

# A race the host of the lobby this computer joined has started: their circuit, field, grid,
# weather and start, with this player's car as car 0 and every other car driven elsewhere.
func start_online_race(setup: Dictionary) -> void:
	online_setup = setup
	set_spectate(false)
	shown_names = setup.names.duplicate()
	spoken_names = setup.get("spoken",{}).duplicate()
	championship = false
	menu.championship = false
	if setup.circuit!=profile.circuit:
		profile.circuit = setup.circuit
		load_circuit()
		hud.set_course(track.centres,Profile.CIRCUITS[profile.circuit])
	session_air_offset = setup.air
	session_wind = setup.wind
	set_weather(setup.wet)
	refresh_night()
	configure_grid()
	grid_order = setup.grid_order.duplicate()
	start_session("race")
	if setup.get("watch",false) and is_finite(float(setup.clock)): join_clock(setup.clock)
	for i in range(1,cars.size()): name_tags[i-1].text = driver_name(i).to_upper()
	if watching():
		update_camera(1.0,true)
		refresh_hud()

# Back to this computer's own races: its field, options and names.
func leave_online_setup() -> void:
	if online_setup.is_empty(): return
	online_setup = {}
	shown_names.clear()
	spoken_names.clear()
	grid_order.clear()
	team_ids = []
	if not session_active: configure_grid()
	refresh_night()

# The online race this player was in has ended for them before the flag: to the lobby page.
func online_ended(note: String) -> void:
	open_home()
	menu.notice = note
	menu.show_page("online")

func follow_remote(i: int, dt := 1.0/60.0) -> void:
	var state := remotes[i].sample(remotes[i].drawn_time(race_clock(),REMOTE_DELAY,dt))
	if state.is_empty(): return
	if cars[i].freeze: cars[i].follow(state)
	else: cars[i].chase(state)

func lane_available(_car: Car, obstacle: Car, lane: float) -> bool:
	for other in ai_beside:
		if other!=obstacle and absf(other.lane-lane)<2.3: return false
	return true

func recover(i: int) -> void:
	# A school challenge ends when the car leaves the track, so it has no recovery.
	if countdown>0 or clocks[i].out_of_race() or mode=="school":
		return
	var car := cars[i]
	var timing := clocks[i]
	var base := minf(timing.last_legal,car.s)
	if mode!="sprint":
		base = minf(base,timing.next_station(Track.LINE,track.length_m)-1.0)
	# Rejoin behind earned progress, clear of both nearby cars and approaching traffic.
	for back in [3,12,24,40,55]:
		var station := base-float(back)
		for side in [-5.8,5.8]:
			var spot := track.road(station,side)
			var clear := true
			for other in cars:
				if other==car or not other.visible: continue
				var ahead := wrapf(station-other.s,-track.length_m/2,track.length_m/2)
				if spot.distance_to(other.position)<8 or (ahead>=0 and ahead<other.speed*1.1+6 and absf(other.lane-side)<3):
					clear = false
					break
			if not clear: continue
			var original_lane := car.home_lane
			pit_phase[i] = 0
			car.place(spot,track.direction(station),station,side,track.surface_up(station))
			car.home_lane = original_lane
			passing[i] = -1
			defend_until[i] = 0.0
			rival_bias[i] = 0.0
			reset_rival_focus(i)
			end_mistake(i)
			timing.last_legal = station
			timing.recoveries += 1
			timing.valid = false
			timing.off_time = 0
			timing.off_travel = 0.0
			timing.stalled = 0
			if i==0:
				camera_direction = track.direction(station)
				update_camera(1,true)
				notify_driver("Back on track · lap invalid" if mode=="trial" or mode=="qualify" else "Back on track")
			return
	if i==0: notify_driver("Traffic approaching · retry recovery")

func retired_cars() -> Array:
	var out := []
	for i in range(clocks.size()):
		if not clocks[i].retired.is_empty(): out.append(i)
	return out

# A car whose damage stopped it is out of the session. In a race or sprint it is classified
# behind the running cars; a player who retires in Time Trial, qualifying or the driving
# school ends that session.
func retire_car(i: int) -> void:
	var clock := clocks[i]
	clock.retired = cars[i].retired
	clock.retired_at = elapsed
	pit_called[i] = false
	mark_running_round()
	control.car_retired(i)
	var reason: String = RETIRE_REASONS[clock.retired]
	# Spectating, car 0 is one more rival.
	if i>0 or spectate:
		# The red flag this crash brought out is the news that matters.
		if control.state!=RaceControl.RED and (spectate or not clocks[0].out_of_race()): notify_driver("%s retired · %s" % [driver_name(i),reason])
		return
	stop_rumble()
	match mode:
		"school": end_school(false,"Retired    ·    "+reason)
		"qualify":
			notify_driver("Retired · "+reason)
			player_qualified()
		"trial":
			notify_driver("Retired · "+reason)
			finish_session()
		_:
			notify_driver("Retired · "+reason)
			message_until = elapsed+4.0

# A retired car coasts to the nearer edge of the road and brakes to a stop. One that retired in
# its box stays there.
func retired_input(i: int) -> Vector3:
	var car := cars[i]
	if pit_phase[i]==2: return Vector3(0,0,1)
	var lookahead := clampf(5+car.speed*0.37,6,30)
	var side := signf(car.lane if absf(car.lane)>0.5 else 1.0)
	var aim := track.road(car.s+lookahead,side*(track.edge_at(car.s+lookahead,side)+4.0))
	var local := car.to_local(aim)
	return Vector3(car.aim_turn(atan2(-local.x,local.z)),0.0,clampf(car.speed*0.05,0.25,0.7))

func add_penalty(i: int, reason: String) -> void:
	# A car driven at another computer is judged there, where its exact path is known.
	if is_remote(i): return
	clocks[i].penalty += PENALTY_SECONDS
	if has_player_radio(): radio.penalty_changed()
	if i==0: mark_running_round()
	if i==0: notify_driver("+%d s penalty · %s" % [roundi(PENALTY_SECONDS),reason])

# Decides who caused a touch between two racing cars: the car behind when it runs into the
# back of the one ahead, or the car that moved sideways into the other. Anything else is a
# racing incident. Each pair is judged at most once every 3 seconds.
func judge_contact(other: Node, car: Car) -> void:
	if mode!="race" or countdown>0 or not (other is Car): return
	var a := cars.find(car)
	var b := cars.find(other)
	if a<0 or b<0 or clocks[a].out_of_race() or clocks[b].out_of_race(): return
	var key := Vector2i(mini(a,b),maxi(a,b))
	if judged.has(key) and elapsed-float(judged[key])<3.0: return
	judged[key] = elapsed
	var gap := wrapf(cars[b].s-cars[a].s,-track.length_m/2,track.length_m/2)
	var rear := a if gap>0 else b
	var front := b if gap>0 else a
	var vel_a: Vector3 = cars[a].last_velocity if cars[a].has_last_velocity else cars[a].linear_velocity
	var vel_b: Vector3 = cars[b].last_velocity if cars[b].has_last_velocity else cars[b].linear_velocity
	var vel_rear: Vector3 = vel_a if rear==a else vel_b
	var vel_front: Vector3 = vel_b if rear==a else vel_a
	var closing := vel_rear.dot(track.direction(cars[rear].s))-vel_front.dot(track.direction(cars[front].s))
	if absf(cars[front].lane-cars[rear].lane)<1.3 and closing>2.5:
		add_penalty(rear,"hitting the car ahead")
		return
	var right := track.across(cars[a].s)
	var toward_b := vel_a.dot(right)*signf(cars[b].lane-cars[a].lane)
	var toward_a := vel_b.dot(right)*signf(cars[a].lane-cars[b].lane)
	if toward_b>1.5 and toward_b>toward_a+1.0: add_penalty(a,"moving into another car")
	elif toward_a>1.5 and toward_a>toward_b+1.0: add_penalty(b,"moving into another car")

# Starts the championship, or the next round of the one in progress.
func next_round() -> void:
	score_left_round()
	if profile.season_round==0: profile.reset_season()
	championship = true
	set_spectate(false)
	configure_grid()
	current_round = profile.season_round
	round_weather()
	select_circuit(profile.season_order[current_round-1],true)
	hud.set_course(track.centres,"%s   ·   Round %d of %d" % [Profile.CIRCUITS[profile.circuit],current_round,Profile.SEASON.size()])
	menu.championship = true
	start_session("qualify" if profile.options.qualifying else "race")

# A championship round keeps the weather first rolled for it, so leaving its qualifying and
# coming back cannot roll the rain again. A changed Weather option rolls anew.
func round_weather() -> void:
	var kept := profile.round_weather
	if kept.get("round",0)==current_round and kept.get("choice",-1)==int(profile.options.weather):
		session_air_offset = kept.air
		session_wind = Vector3(kept.wind_x,0.0,kept.wind_z)
		set_weather(kept.wet)
		return
	roll_weather()
	profile.round_weather = {"round":current_round,"choice":int(profile.options.weather),"wet":session_wet,"air":session_air_offset,"wind_x":session_wind.x,"wind_z":session_wind.z}

# Adds this round's points by finishing order, then moves the championship on. A retired
# player is placed last and scores nothing.
func award_points(retired := false, retirement := "retired") -> void:
	awarded = true
	menu.awaiting = ""
	var details := round_details()
	if not menu.driver_of_the_day.is_empty():
		details.driver_of_the_day_team = menu.driver_of_the_day.get("id",menu.driver_of_the_day.team)
	score_round(current_round,ordered_grid(),retired,retired_cars(),details,retirement)
	update_results()
	if menu.visible and menu.page=="results": menu.show_page("results")

# Adds one round's points by a finishing order, moves the championship on and saves it.
# Cars in out retired from the round and score nothing.
func score_round(round: int, finish_order: Array, retired: bool, out := [], details := {}, retirement := "interrupted") -> void:
	if round!=profile.season_round or round<1: return
	var ids := Teams.driver_ids(profile.season_teams)
	var previous_leader: int = ids[standings()[0]] if round>1 else -1
	var previous_points: int = profile.season_points[0]
	var left := profile.rounds_left()
	var titles_before := profile.titles_won(left)
	var order := finish_order.duplicate()
	if retired:
		order.erase(0)
		order.append(0)
	Profile.add_round_points(profile.season_points,profile.season_places,order,out+[0] if retired else out)
	profile.season_last_order = order.duplicate()
	# The round's top three by driver number, for the championship table; retired cars are left off.
	var podium_ids := []
	for i: int in order:
		if podium_ids.size()==3: break
		if (retired and i==0) or out.has(i): continue
		podium_ids.append(ids[i])
	if profile.championship_history.is_empty(): profile.championship_history.append([])
	var rounds: Array = profile.championship_history[-1]
	# Only the season's latest round keeps the standings, which are totals.
	if not rounds.is_empty():
		rounds[-1].erase("teams")
		rounds[-1].erase("drivers")
	rounds.append({
		"round":round, "circuit":profile.season_order[round-1], "team":profile.season_teams[0],
		"start":details.get("start",-1), "finish":0 if retired or out.has(0) else order.find(0)+1,
		"stops":details.get("stops",-1), "penalty":details.get("penalty",-1.0),
		"points":profile.season_points[0]-previous_points, "total":profile.season_points[0],
		"previous":previous_leader, "leader":ids[standings()[0]],
		"podium":podium_ids, "driver_of_the_day_team":details.get("driver_of_the_day_team",-1),
		"difficulty":details.get("player_result",{}).get("difficulty",-1)
	})
	menu.new_records = profile.commit_lap_records("race",details.get("best_laps",{}),Time.get_unix_time_from_system())
	# A title won at this round is noted on it once.
	var titles := profile.titles_won(left-1)
	for title: String in titles:
		if titles[title]>=0 and titles_before[title]<0: rounds[-1][title+"_title"] = titles[title]
	rounds[-1].drivers = profile.driver_standings()
	if profile.has_team_championship(): rounds[-1].teams = profile.team_standings()
	finalize_player_race(details.get("player_result",{}),order,retired or out.has(0),retirement)
	profile.running_details.clear()
	if round>=Profile.SEASON.size():
		var table := standings()
		profile.last_season = "Last championship    P%d · %d points" % [table.find(0)+1,profile.season_points[0]]
		# Next season the champions take the first pit box, and so on down the standings.
		profile.pit_order = profile.team_standings().map(func(row: Array) -> int: return int(row[0]))
		profile.season_round = 0
		# Drawn now, so the calendar and Round setup already show the next championship.
		profile.draw_season_order(profile.season_order[round-1])
	else:
		profile.season_round = round+1
	profile.running_round = 0
	profile.save_driver()

func round_details() -> Dictionary:
	var start := grid_order.find(0)+1 if grid_order.size()==cars.size() else cars.size()
	return {"start":start,"stops":clocks[0].stops,"penalty":clocks[0].penalty,"player_result":player_race_snapshot(),"best_laps":championship_laps()}

# Every driver's best clean dry and wet lap of this championship session, for the lap records.
# Only laps driven count, never a rival's estimated qualifying time.
func championship_laps() -> Dictionary:
	if not championship or watching() or online.in_race or online.shared_race(): return {}
	var laps := []
	for i in range(clocks.size()):
		var best := clocks[i].road_best
		if best[0]>0 or best[1]>0: laps.append([driver_ids[i],best[0],best[1]])
	return {"circuit":profile.circuit,"power_unit":"hybrid" if hybrid_cars else "standard",
		"difficulty":int(player_race_start.get("difficulty",profile.options.rival_skill)),
		"laps":race_laps if mode=="race" else 0,"player":driver_ids[0],"cars":laps}

func begin_player_race_record() -> void:
	player_race_start = {}
	if not session_active or mode!="race" or watching() or online.in_race or online.shared_race(): return
	clocks[0].capture_lap_details = true
	player_race_start = {
		"id":Crypto.new().generate_random_bytes(16).hex_encode(),
		"sequence":profile.issue_player_race_sequence(),
		"started_at":Time.get_unix_time_from_system(),
		"circuit":profile.circuit, "mode":"championship" if championship else "quick_race",
		"team":team_ids[0], "power_unit":"hybrid" if hybrid_cars else "standard",
		"difficulty":int(profile.options.rival_skill), "field_size":cars.size(),
		"scheduled_laps":race_laps, "weather":int(profile.options.weather), "wet_start":wet,
		"grid_position":cars.size()-grid_slot(0), "round":current_round if championship else null
	}

func player_race_snapshot() -> Dictionary:
	if player_race_start.is_empty() or watching() or online.in_race or online.shared_race(): return {}
	var clock := clocks[0]
	var record := player_race_start.duplicate()
	if menu.driver_of_the_day.get("driver",-1)==0: record.driver_of_the_day = true
	record.merge({
		"wet_end":wet, "completed_laps":clock.lap_times.size(),
		"raw_finish_seconds":clock.finished_at if clock.finished_at>=0 and not clock.projected else null,
		"penalty_seconds":clock.penalty, "pit_stops":clock.stops, "retirement":clock.retired,
		"lap_times":clock.lap_times.duplicate(), "lap_valid":clock.lap_clean.duplicate(),
		"lap_sectors":clock.lap_sectors.duplicate(true), "pit_laps":clock.pit_laps.duplicate(),
		"partial_sectors":clock.sectors.duplicate()
	})
	return record

func finalize_player_race(snapshot: Dictionary, order: Array, retired: bool, retirement: String) -> void:
	if snapshot.is_empty() or not order.has(0): return
	var record := snapshot.duplicate()
	record["timestamp"] = Time.get_unix_time_from_system()
	record["finish_position"] = null if retired else order.find(0)+1
	var retired_reason: Variant = snapshot.get("retirement","")
	if not retired_reason is String: return
	record["retirement"] = retired_reason
	if retired:
		record["raw_finish_seconds"] = null
		if record.retirement.is_empty(): record.retirement = retirement
	# The earliest structured Championship checkpoints predate the commit sequence.
	if not record.has("sequence"): record["sequence"] = profile.issue_player_race_sequence()
	profile.commit_player_race(record)

# Saves the running championship race with its order: at the start, on each of the player's
# laps and at the player's finish. A game killed or crashed during the round is then scored
# from that order on the next launch, so the round cannot be retried.
func mark_running_round() -> void:
	if not (championship and mode=="race" and session_active and not awarded and clocks.size()==cars.size()): return
	profile.running_round = current_round
	profile.running_order = ordered_grid()
	profile.running_details = round_details()
	profile.running_finished = clocks[0].finished_at>=0 and clocks[0].retired.is_empty()
	profile.running_out = retired_cars()
	if finished: profile.save_driver()
	else: profile.save_driver_async()

# Scores a championship race the game ended during without scoring it. A player who had not
# finished retires. Returns the main-menu notice, or "" when there was no such round.
func score_interrupted_round() -> String:
	var round := profile.running_round
	if round<=0 or round!=profile.season_round: return ""
	var retired := not profile.running_finished
	score_round(round,profile.running_order,retired,profile.running_out,profile.running_details)
	if retired: return "Retired from round %d · the game closed during the race" % round
	return "Round %d scored · the game closed before the results" % round

func standings() -> Array[int]:
	return profile.standings()

func _save_completed(_generation: int, _kind: String, ok: bool) -> void:
	if not ok and session_active:
		notify_driver("Save failed · progress is in memory · retry from the menu")

func notify_driver(value: String) -> void:
	# Watching, there is no driver to tell. Spectating here, the race's own news shows on the
	# banner: race control, the rain, retirements and the flag; there is no engineer to say it.
	if watching():
		if spectate and spectator_news(value): post_banner(value)
		return
	if has_player_radio() and not finished and not clocks[0].out_of_race():
		if value=="Pit entry":
			radio.queue_call("pit_entry",value,Radio.PRIORITY_LEGACY,7.0)
		elif value.begins_with("SAFETY CAR") or value.begins_with("VSC") or value.begins_with("VIRTUAL SAFETY CAR"):
			var deployed := value.begins_with("SAFETY CAR ·") or value.begins_with("VIRTUAL SAFETY CAR")
			radio.queue_call("race_control",value+(radio.caution_note() if deployed else ""),Radio.PRIORITY_LEGACY,16.0)
		elif value.begins_with("RED FLAG"):
			radio.queue_call("race_control",value,Radio.PRIORITY_RED_FLAG,15.0)
		elif value.begins_with("YELLOW FLAG"):
			# Worth hearing only before the hazard, so it goes ahead of other calls.
			radio.queue_call("race_control",value,Radio.PRIORITY_URGENT,4.0)
		elif value.begins_with("GREEN FLAG"):
			if radio.frequency()>0: radio.queue_call("race_control",value,Radio.PRIORITY_STRATEGY,12.0)
			else: radio.pending_calls.erase("race_control")
	post_banner(value)

func clear_banner() -> void:
	message = ""
	message_until = 0.0
	message_since = -INF
	banner_queue.clear()

# Shows a message on the banner now, or after those before it. The end of the driver's race shows
# at once, and before the start the banner has its own text, so nothing waits.
func post_banner(value: String) -> void:
	var rank := banner_rank(value)
	if rank==BannerRank.FINAL: banner_queue.clear()
	if rank==BannerRank.FINAL or countdown>0 or (banner_queue.is_empty() and not banner_held()):
		show_banner(value)
		return
	if value==message and message_until>elapsed:
		message_until = elapsed+BANNER_TIME
		return
	if banner_queue.has(value) or banner_on_card(value): return
	# Newer race control news replaces any still waiting.
	if is_flag_news(value): banner_queue = banner_queue.filter(func(waiting: String) -> bool: return not is_flag_news(waiting))
	var at := banner_queue.size()
	if rank==BannerRank.IMPORTANT:
		while at>0 and banner_rank(banner_queue[at-1])==BannerRank.MINOR: at -= 1
	banner_queue.insert(at,value)
	if banner_queue.size()<=BANNER_WAITING: return
	for k in range(banner_queue.size()):
		if banner_rank(banner_queue[k])==BannerRank.MINOR:
			banner_queue.remove_at(k)
			return
	banner_queue.remove_at(0)

func show_banner(value: String) -> void:
	message = value
	message_since = elapsed
	message_until = elapsed+BANNER_TIME

func update_banner() -> void:
	while not banner_queue.is_empty() and not banner_held():
		var next: String = banner_queue.pop_front()
		if not banner_on_card(next): show_banner(next)

# Whether the message on the banner still has to stay.
func banner_held() -> bool:
	if message_until<=elapsed or banner_on_card(message): return false
	return banner_rank(message)==BannerRank.FINAL or elapsed-message_since<BANNER_MIN

# Whether the flag card already shows this news for as long as it lasts. The green flag is on the
# card only while it is the current message, so it takes its turn.
func banner_on_card(value: String) -> bool:
	return not watching() and not value.begins_with("GREEN FLAG") and on_flag_card(value)

static func is_flag_news(value: String) -> bool:
	if value.begins_with("GREEN FLAG"): return true
	return FLAG_BANNER_PREFIXES.any(func(start: String) -> bool: return value.begins_with(start))

static func banner_rank(value: String) -> BannerRank:
	if value.begins_with("Chequered flag") or value.begins_with("Retired "): return BannerRank.FINAL
	if is_flag_news(value) or value.contains(" s penalty · ") or value.begins_with("Puncture"): return BannerRank.IMPORTANT
	return BannerRank.MINOR

# A message about the whole race, not one for the driver of car 0.
static func spectator_news(value: String) -> bool:
	var upper := value.to_upper()
	for start in ["RED FLAG","SAFETY CAR","VIRTUAL SAFETY CAR","VSC","GREEN FLAG","RAIN ","CHEQUERED FLAG"]:
		if upper.begins_with(start): return true
	return value.contains(" retired · ")

# Where the pit lane follows its own path, places a car in it along that path. Cars get onto the
# path at its ends; one pushed well clear of it is placed along the road again.
func follow_pit_route(i: int, previous: float) -> bool:
	var car := cars[i]
	var d := track.pit_progress(previous)
	for stretch in track.pit_route.stretches:
		if d<stretch.start-4.0 or d>stretch.end+4.0: continue
		if not car.on_pit_route and pit_phase[i]==0 and d>stretch.start+12.0 and d<stretch.end-12.0: break
		var at := Track.PitRoute.progress(stretch,car.position,d)
		if at<stretch.start or at>stretch.end:
			car.on_pit_route = false
			return false
		var pose := Track.PitRoute.pose(stretch,at)
		var off := absf((car.position-pose.origin).dot(pose.basis.x))
		if off>(9.0 if car.on_pit_route else (5.0 if pit_phase[i]!=0 else 3.5)): break
		car.on_pit_route = true
		car.s = previous+at-d
		return true
	if car.on_pit_route:
		car.on_pit_route = false
		car.s = track.nearest_station(car.position,previous)
	return false

func project_grid() -> bool:
	var count := cars.size()
	if count==0 or count>Traffic.CAPACITY or not cars[0].native_wheels or not online_setup.is_empty(): return false
	if not _has_native_project: return false
	if track.plan_coordinates.size()<4 or track.plan_coordinates.size()!=2*track.centres.size(): return false
	if _projection.is_empty(): _projection.resize(GridProjection.SIZE)
	_projection[GridProjection.COUNT] = count
	_projection[GridProjection.LENGTH] = track.plan_coordinates.size()
	_projection[GridProjection.STEP] = Track.STEP
	for j in range(count):
		var point := cars[j].position
		_projection[GridProjection.X+j] = point.x
		_projection[GridProjection.Z+j] = point.z
		_projection[GridProjection.PREVIOUS+j] = cars[j].s
	if _has_project_slot:
		_grid_slot[0] = _projection
		_projection = PackedFloat64Array()
		ClassDB.class_call_static(&"FormulaWheels",&"project_slot",_grid_slot,track.plan_coordinates)
		_projection = _grid_slot[0]
		_grid_slot[0] = null
	else:
		_projection = ClassDB.class_call_static(&"FormulaWheels",&"project_grid",_projection,track.plan_coordinates)
	return true

func compute_track_frames(projected: bool) -> bool:
	if not _track_frames_ready or not projected or track._lut_n<=0: return false
	var count := cars.size()
	if count==0 or count>Traffic.CAPACITY or not online_setup.is_empty(): return false
	if _frames_buf.is_empty(): _frames_buf.resize(TrackFrame.SIZE)
	_frames_buf[TrackFrame.COUNT] = count
	for j in range(count):
		var car := cars[j]
		var point := car.position
		_frames_buf[TrackFrame.X+j] = point.x
		_frames_buf[TrackFrame.Y+j] = point.y
		_frames_buf[TrackFrame.Z+j] = point.z
		_frames_buf[TrackFrame.S+j] = _projection[GridProjection.RESULT+j] if (not car.on_pit_route and car.s==_projection[GridProjection.PREVIOUS+j] and point.x==_projection[GridProjection.X+j] and point.z==_projection[GridProjection.Z+j]) else car.s
		_frames_buf[TrackFrame.SPEED+j] = car.speed
		_frames_buf[TrackFrame.PREVIEW+j] = _driver_previews[driver_ids[j]] if (is_ai(j) and not _driver_previews.is_empty()) else (0.12+(0.5-traits_for(j).x)*0.09)
	_grid_slot[0] = _frames_buf
	_frames_buf = PackedFloat64Array()
	ClassDB.class_call_static(&"FormulaWheels",&"frames_slot",_grid_slot)
	_frames_buf = _grid_slot[0]
	_grid_slot[0] = null
	return true

func update_progress(i: int,dt: float, projected := false, framed := false) -> void:
	var car := cars[i]
	var clock := clocks[i]
	# The player's own car: car 0, unless they are watching a race driven elsewhere or the AI
	# drives it while spectating.
	var remote := is_remote(i)
	var ai := is_ai(i)
	var own := i==0 and not remote and not spectate
	var previous := car.s
	var point := car.position
	if track.pit_route!=null and follow_pit_route(i,previous): pass
	# Rejoining from a pit route can change the reference station. A recovery
	# during another driver's update can also invalidate the original position.
	elif projected and car.s==_projection[GridProjection.PREVIOUS+i] and point.x==_projection[GridProjection.X+i] and point.z==_projection[GridProjection.Z+i]:
		car.s = _projection[GridProjection.RESULT+i]
	else: car.s = track.progress(point,car.s)
	var use_frame := framed and not car.on_pit_route and car.s==_frames_buf[TrackFrame.S+i]
	var centre: Vector3
	var right: Vector3
	var distance_sq := 0.0
	var lut_t := 0.0
	var step_i := 0
	if use_frame:
		centre = Vector3(_frames_buf[TrackFrame.CX+i],_frames_buf[TrackFrame.CY+i],_frames_buf[TrackFrame.CZ+i])
		right = Vector3(_frames_buf[TrackFrame.RX+i],0.0,_frames_buf[TrackFrame.RZ+i])
		car.lane = _frames_buf[TrackFrame.LANE+i]
		distance_sq = _frames_buf[TrackFrame.DIST_SQ+i]
		lut_t = _frames_buf[TrackFrame.LUT_T+i]
		step_i = int(_frames_buf[TrackFrame.STEP_I+i])
	else:
		var road_frame := track.pit_frame(car.s) if car.on_pit_route else track.driving_frame(car.s)
		centre = road_frame.origin
		right = road_frame.basis.x
		car.lane = (point-centre).dot(right)
		distance_sq = Vector2(point.x-centre.x,point.z-centre.z).length_squared()
	car.paved_pit_side = track.pit_width(track.pit_progress(car.s)) if car.on_pit_route else track.paved_pit_side(car.s)
	car.pit_side = track.pit_side
	car.road_right = right
	car.road_half_width = track.half_width
	if track._lut_n>0:
		if not use_frame:
			var s_mod := fposmod(car.s,track.length_m)
			lut_t = s_mod*track._lut_inv_step
			step_i = floori(lut_t)%track._lut_n
		car.curb_beside = (track._lut_curb_left[step_i]!=0 or track._lut_curb_right[step_i]!=0) if car.lane==0.0 else ((track._lut_curb_left[step_i]!=0) if car.lane<0.0 else (track._lut_curb_right[step_i]!=0))
		car.runoff_side = track.runoff_sides[step_i%track.runoff_sides.size()] if not track.runoff_sides.is_empty() else 0.0
		car.runoff_paved = track._lut_runoff_paved[step_i]!=0
		car.aero_zone = car.active_aero and (not track.aero_zones.is_empty() and track.aero_zones[step_i%track.aero_zones.size()]==1) and straight_mode_allowed(i)
		if car.power_unit and not formation: update_hybrid(i,previous)
		car.wetness = wetness
		car.line_wetness = line_wetness
		if use_frame:
			car.line_lane = _frames_buf[TrackFrame.LINE_LANE+i]
		else:
			var ln := track.line.size()
			var li := step_i%ln
			car.line_lane = lerpf(track.line[li],track.line[(li+1)%ln],lut_t-floorf(lut_t))
	else:
		car.curb_beside = track.curb_at(car.s,car.lane)
		car.runoff_side = track.runoff_at(car.s)
		car.runoff_paved = track.runoff_paved_at(car.s)
		car.aero_zone = car.active_aero and track.aero_zone_at(car.s) and straight_mode_allowed(i)
		if car.power_unit and not formation: update_hybrid(i,previous)
		car.wetness = wetness
		car.line_wetness = line_wetness
		car.line_lane = track.line_at(car.s)
	car.road_c = track.air_temp_c+ROAD_SUN*(1.0-wetness)*(0.0 if night else 1.0)
	if not car.retired.is_empty() and clock.retired.is_empty() and clock.finished_at<0 and countdown<=0:
		retire_car(i)
	if clock.out_of_race() or countdown>0:
		return
	# Inside the narrowest road edge a car is legal regardless of the kerb.
	# Use the same planar metric as the exact test, including on banked roads.
	var edges := track.profile_edges
	var inner := minf(edges.inner_clearance,edges.narrow_clearance) if edges!=null else track.half_width
	var outside := false
	if not is_finite(inner) or distance_sq>=inner*inner:
		var legal_edge := track.edge_at(car.s,car.lane)+track.kerb_width(car.s,car.lane)
		outside = distance_sq>(legal_edge+0.01)*(legal_edge+0.01)
	# From the velocity, which a car driven on another computer takes from the network too.
	clock.top_speed = maxf(clock.top_speed,car.linear_velocity.dot(car.global_transform.basis.z))
	if mode=="race":
		tyre_metres[i] += car.speed*dt
		if car.s>=fault_at[i] and pit_phase[i]==0 and not remote: break_down(i)
		# A rival with a broken front wing or a flat tyre stops at the end of the lap, unless
		# it is the last lap.
		if ai and car.needs_repair() and not pit_called[i] and pit_phase[i]==0 and race_laps-clock.lap>=1:
			pit_called[i] = true
		if ai:
			weather_call(i)
			var decision := Track.LINE+track.pit_from+PIT_ENTRY_TRIGGER-120.0+clock.lap*track.length_m
			if previous<decision and car.s>=decision:
				heat_call(i)
				plan_stop(i)
		# A player at another computer makes their own stops there.
		if not remote: update_pit(i,dt)
		# A car making its stop is in the pit lane, not off the track.
		if pit_phase[i]>0: outside = false
		if own and has_player_radio(): radio.observe(outside)
	record_passes(i,previous,dt)
	if mode=="school":
		school_progress(previous,outside,dt)
		return
	# In a race, each time off the track is a strike; the third and every later one costs time.
	if mode=="race" and outside and not clock.was_outside:
		clock.strikes += 1
		if clock.strikes>=STRIKES_BEFORE_PENALTY: add_penalty(i,"track limits")
		elif own: notify_driver("Track limits · strike %d of %d" % [clock.strikes,STRIKES_BEFORE_PENALTY])
	clock.was_outside = outside
	if outside:
		clock.off_time += dt
		clock.off_travel += car.linear_velocity.length()*dt
		if clock.valid and (mode=="trial" or mode=="qualify") and i==0:
			notify_driver("Track limits · lap invalid")
		clock.valid = false
	# Off the road a car may run across the run-off into the tyre walls. It is put back when it is
	# beyond the walls or below the ground. A rival is also put back when it has moved further
	# along the lap than it has driven, which only a shortcut does, or once it is off the road and
	# has stopped after 2 seconds, or has been off for 8. The player is not put back for a
	# shortcut or for time off the road: they drive back or press Return to track.
	# A car stopped in a gravel trap in a race is stuck there and retires.
	var in_gravel := 0
	for w in range(4):
		if car.wheel_grounded[w] and car.wheel_surface[w]==Car.GRAVEL and (car.boundaries==null or car.deep_gravel[w]): in_gravel += 1
	var stuck := (mode=="race" or mode=="sprint") and in_gravel>=2 and not remote
	if stuck and car.linear_velocity.length_squared()<1.0:
		clock.beached += dt
		if clock.beached>BEACHED_AFTER: car.retire("beached")
	else: clock.beached = 0.0
	var stopped := clock.off_time>2.0 and car.linear_velocity.length_squared()<4.0 and not stuck
	var beyond := false
	if outside:
		var recovery_limit := maxf(Track.BARRIER,track.wall_at(car.s,car.lane))+5.0
		beyond = distance_sq>recovery_limit*recovery_limit
	var shortcut := not own and clock.off_time>0 and car.s-clock.last_legal>clock.off_travel+9.0
	var fallen := pit_phase[i]==0 and (outside or car.position.y<centre.y-0.5) and car.position.y<track.verge_floor(car.s,car.lane).y-1.0
	var overdue := not own and (stopped or clock.off_time>8.0)
	# A car driven at another computer is put back there, not here.
	if (outside and (overdue or beyond)) or shortcut or fallen:
		if not is_remote(i): recover(i)
		return
	if outside:
		if is_ai(i): clock.stalled += dt
		# The player's car counts the timing gates it passes off the road, so it is not put back
		# when it rejoins; the lap is already invalid.
		if not own: return
	else:
		# A rival's gate missed in the runoff must be crossed on the circuit.
		var gate := clock.next_station(Track.LINE,track.length_m)
		if mode!="sprint" and car.s>gate+1.0 and previous>=gate:
			if not is_remote(i): recover(i)
			return
		clock.off_time = 0
		clock.off_travel = 0.0
		clock.last_legal = car.s
	if mode=="sprint":
		if previous<track.sprint_finish and car.s>=track.sprint_finish:
			clock.finished_at = elapsed-dt+dt*(track.sprint_finish-previous)/(car.s-previous)
		return
	var gate_before := clock.next_gate
	var new_lap := clock.advance(previous,car.s,Track.LINE,track.length_m,elapsed,dt)
	if own and mode=="race" and not new_lap and gate_before!=clock.next_gate and clock.sector_done>=0:
		if has_player_radio(): radio.sector_crossed(clock.sector_done)
		if championship: mark_running_round()
	if new_lap:
		# Wet is where the racing line calls for rain tyres.
		clock.note_road(line_wetness>=Tyres.INTER_FROM)
		# The hybrid's lap counters (its harvest allowance) start again at the line.
		if car.power_unit:
			# A qualifying or Time Trial lap starts with a full store, as after a real charging lap,
			# so every lap there runs the Qualifying plan and compares with the others.
			if mode in ["qualify","trial"]: car.power_unit.stored = Car.PowerUnit.STORE_WINDOW
			car.power_unit.new_lap()
		if own and has_player_radio(): radio.lap_crossed()
		if is_ai(i):
			lap_pace[i] = pace_variation(i,pace_rng)
		# The computer driving a car decides when it finishes; this one hears it (apply_timing()).
		if mode=="race" and clock.lap>race_laps and not is_remote(i):
			clock.finished_at = clock.lap_start
		if mode=="race": roll_fault(i)
		if mode=="race" and own: mark_running_round()
		if mode=="qualify" and i==0 and clock.lap>1:
			if clock.last_was_valid:
				player_qualified()
				return
			notify_driver("Lap invalid · keep going for another flying lap")
		if mode=="qualify" and i>0 and clock.lap>1 and (clock.last_was_valid or clock.lap>QUALIFYING_ATTEMPTS+1):
			rival_qualified(i)
			return
		if mode=="trial" and clock.lap>1:
			if clock.last_was_valid and wet:
				notify_driver("Wet lap   %s · personal bests are set in the dry" % Profile.clock_time(clock.last_lap))
			elif clock.last_was_valid:
				var label := "Lap   "+Profile.clock_time(clock.last_lap)
				if profile.best<=0 or clock.last_lap<profile.best:
					profile.best = clock.last_lap
					profile.best_traces[profile.record_key(profile.circuit)] = lap_trace.duplicate()
					var with_data := Telemetry.valid(telemetry.lap,track.length_m)
					profile.save_personal_best_async(telemetry.lap if with_data else {})
					label = "Personal best   "+Profile.clock_time(profile.best)
				notify_driver(label)
			else: notify_driver("New timed lap")
	# Sector splits on the banner while timing laps; the lap message covers the third.
	if i==0 and (mode=="trial" or mode=="qualify") and clock.sector_done>=0 and clock.sector_done<2:
		var split := "S%d   %.3f" % [clock.sector_done+1,clock.sectors[clock.sector_done]]
		if not is_nan(clock.sector_delta): split += "   %s%.3f" % ["+" if clock.sector_delta>=0 else "-",absf(clock.sector_delta)]
		notify_driver(split)
	if i==0 and (mode=="trial" or mode=="qualify"): record_lap(previous,dt)
	if own and mode=="race" and not finished: watch_race_lap()
	if i==0: update_ghost()
	if is_ai(i) and pit_phase[i]==0:
		var fwd := track.direction(car.s) if car.on_pit_route else Vector3(right.z,0.0,-right.x)
		var reversed := car.global_transform.basis.z.dot(fwd) < -0.35
		if car.speed<1 or reversed: clock.stalled += dt
		else: clock.stalled = 0
		if clock.stalled>4.0: recover(i)

func ordered_grid() -> Array[int]:
	var count := 1 if mode=="trial" or mode=="qualify" or mode=="school" else cars.size()
	if count==0: return []
	if count==1: return [0]
	if online.role==Online.Role.OFF and online_setup.is_empty(): return _ordered_local_grid(count)
	return _sort_grid(count)

func _sort_grid(count: int) -> Array[int]:
	var order: Array[int] = []
	order.assign(range(count))
	order.sort_custom(func(a: int,b: int) -> bool:
		var ta := clocks[a].finished_at
		var tb := clocks[b].finished_at
		if ta>=0 and tb>=0:
			ta += clocks[a].penalty
			tb += clocks[b].penalty
			return ta<tb if ta!=tb else a<b
		if ta>=0 or tb>=0: return ta>=0
		# Cars still running are ahead of retired ones; both by distance covered.
		var ra := not clocks[a].retired.is_empty()
		var rb := not clocks[b].retired.is_empty()
		if ra!=rb: return rb
		var da := clocks[a].classified_distance(cars[a].s,Track.LINE,track.length_m)
		var db := clocks[b].classified_distance(cars[b].s,Track.LINE,track.length_m)
		if mode=="sprint":
			da = cars[a].s
			db = cars[b].s
		return da>db if da!=db else a<b
	)
	return order

func _ordered_local_grid(count: int) -> Array[int]:
	if _local_order.size()!=count:
		_local_order.assign(range(count))
		_classification_group.resize(count)
		_classification_value.resize(count)
	var sprint := mode=="sprint"
	for i in range(count):
		var clock := clocks[i]
		var value: float
		if clock.finished_at>=0.0:
			_classification_group[i] = 0
			value = clock.finished_at+clock.penalty
		else:
			_classification_group[i] = 1 if clock.retired.is_empty() else 2
			value = -cars[i].s if sprint else -clock.classified_distance(cars[i].s,Track.LINE,track.length_m)
		if is_nan(value): return _sort_grid(count)
		_classification_value[i] = value
	# Adjacent comparisons suffice since car number breaks ties. Read live values above so
	# progress and penalties changed since the last query also take effect within this tick.
	for i in range(1,count):
		if _classified_before(_local_order[i],_local_order[i-1]):
			_local_order.sort_custom(_classified_before)
			break
	# Callers may keep the results for a checkpoint or change the order locally.
	return _local_order.duplicate()

func _classified_before(a: int,b: int) -> bool:
	var ga := _classification_group[a]
	var gb := _classification_group[b]
	if ga!=gb: return ga<gb
	var va := _classification_value[a]
	var vb := _classification_value[b]
	return va<vb if va!=vb else a<b

var _spectator_order: Array[int] = []
var _player_hud_order: Array[int] = []

const MAX_RIVAL_AUDIO := 6
const RIVAL_AUDIO_DIST_SQ := 65.0*65.0
var _audio_allowed := PackedByteArray()
var _audio_best_idx := PackedInt32Array()
var _audio_best_d2 := PackedFloat32Array()
var _view_distances := PackedFloat32Array()

func _select_audio_cars(cam_pos: Vector3) -> void:
	var count := cars.size()
	if _audio_allowed.size()!=count:
		_audio_allowed.resize(count)
		_view_distances.resize(count)
	if _audio_best_idx.is_empty():
		_audio_best_idx.resize(MAX_RIVAL_AUDIO)
		_audio_best_d2.resize(MAX_RIVAL_AUDIO)
	_audio_allowed.fill(0)
	var picked := 0
	for i in range(count):
		var car := cars[i]
		if not car.visible: continue
		var d2 := car.global_position.distance_squared_to(cam_pos)
		_view_distances[i] = d2
		if car.player_audio:
			_audio_allowed[i] = 1
			continue
		if d2>=RIVAL_AUDIO_DIST_SQ: continue
		if picked<MAX_RIVAL_AUDIO or d2<_audio_best_d2[MAX_RIVAL_AUDIO-1]:
			var pos := picked if picked<MAX_RIVAL_AUDIO else MAX_RIVAL_AUDIO-1
			while pos>0 and d2<_audio_best_d2[pos-1]:
				_audio_best_d2[pos] = _audio_best_d2[pos-1]
				_audio_best_idx[pos] = _audio_best_idx[pos-1]
				pos -= 1
			_audio_best_d2[pos] = d2
			_audio_best_idx[pos] = i
			if picked<MAX_RIVAL_AUDIO: picked += 1
	for k in range(picked):
		_audio_allowed[_audio_best_idx[k]] = 1

func _prepare_rays(dt: float) -> bool:
	var count := cars.size()
	if not _ground_ready or not native_ground or count==0 or count>Traffic.CAPACITY or not online_setup.is_empty(): return false
	if _wheel_rays.is_empty():
		_wheel_rays.resize(WheelRays.SIZE)
		_wheel_rays[WheelRays.DROP_LEN] = Car.SPRING_LENGTH+Car.WHEEL_RADIUS
		_wheel_rays[WheelRays.RADIUS] = Car.WHEEL_RADIUS
		_wheel_rays[WheelRays.REST] = Car.SPRING_LENGTH
		_wheel_rays[WheelRays.FRONT] = Car.FRONT_SPRING
		_wheel_rays[WheelRays.REAR] = Car.REAR_SPRING
		_wheel_rays[WheelRays.COMPRESSION] = Car.BUMP_DAMPING
		_wheel_rays[WheelRays.REBOUND] = Car.REBOUND_DAMPING
		_wheel_rays[WheelRays.STOP_LENGTH] = Car.BUMP_STOP_LENGTH
		_wheel_rays[WheelRays.STOP_RATE] = Car.BUMP_STOP_RATE
		_wheel_rays[WheelRays.FRONT_ROLL] = Car.FRONT_ANTI_ROLL
		_wheel_rays[WheelRays.REAR_ROLL] = Car.REAR_ANTI_ROLL
		for w in range(4):
			var m: Vector3 = Car.MOUNTS[w]
			_wheel_rays[WheelRays.MOUNTS+w*3] = m.x
			_wheel_rays[WheelRays.MOUNTS+w*3+1] = m.y
			_wheel_rays[WheelRays.MOUNTS+w*3+2] = m.z
	_wheel_rays[WheelRays.COUNT] = count
	_wheel_rays[WheelRays.DT] = dt
	return true

func _pack_rays(j: int, car: Car, pose: Transform3D, dt: float) -> void:
	if not car.visible or is_remote(j):
		_wheel_rays[WheelRays.ACTIVE+j] = 0.0
		return
	_wheel_rays[WheelRays.ACTIVE+j] = 1.0
	var p := j*3
	_wheel_rays[WheelRays.POS+p] = pose.origin.x
	_wheel_rays[WheelRays.POS+p+1] = pose.origin.y
	_wheel_rays[WheelRays.POS+p+2] = pose.origin.z
	_wheel_rays[WheelRays.BASIS_X+p] = pose.basis.x.x
	_wheel_rays[WheelRays.BASIS_X+p+1] = pose.basis.x.y
	_wheel_rays[WheelRays.BASIS_X+p+2] = pose.basis.x.z
	_wheel_rays[WheelRays.BASIS_Y+p] = pose.basis.y.x
	_wheel_rays[WheelRays.BASIS_Y+p+1] = pose.basis.y.y
	_wheel_rays[WheelRays.BASIS_Y+p+2] = pose.basis.y.z
	_wheel_rays[WheelRays.BASIS_Z+p] = pose.basis.z.x
	_wheel_rays[WheelRays.BASIS_Z+p+1] = pose.basis.z.y
	_wheel_rays[WheelRays.BASIS_Z+p+2] = pose.basis.z.z
	_wheel_rays[WheelRays.BUMP_IN+j] = maxf(0.0,car.bump-dt*9.0)
	var wi := j*4
	for w in range(4):
		_wheel_rays[WheelRays.PREVIOUS+wi+w] = car.spring[w]

func _cast_rays() -> void:
	if _has_grid_slot:
		_grid_slot[0] = _wheel_rays
		_wheel_rays = PackedFloat64Array()
		ClassDB.class_call_static(&"FormulaWheels",&"rays_slot",_grid_slot)
		_wheel_rays = _grid_slot[0]
		_grid_slot[0] = null
	else:
		_wheel_rays = ClassDB.class_call_static(&"FormulaWheels",&"raycast_grid",_wheel_rays)

func _physics_process(dt: float) -> void:
	if not _spectator_order.is_empty(): _spectator_order.clear()
	if not _player_hud_order.is_empty(): _player_hud_order.clear()
	if not session_active: return
	var counting := countdown>0
	# The grid shot and the lights wait for the shader warm-up; an online race keeps its shared clock.
	if counting and warmup.busy and not online.shared_race():
		pass
	elif grid_intro>0 and countdown==countdown_total:
		grid_intro = maxf(grid_intro-dt,0.0)
	else:
		grid_intro = 0.0
		countdown = maxf(0,countdown-dt)
	if formation:
		countdown = countdown_total
		if grid_intro<=0 and not warmup.busy: drive_formation(dt)
		return
	if counting and countdown<=0: lights_out()
	if countdown<=0: elapsed += dt
	update_banner()
	var projected := project_grid()
	var framed := compute_track_frames(projected)
	_last_framed = framed
	for i in range(cars.size()):
		if cars[i].visible: update_progress(i,dt,projected,framed)
	if countdown<=0:
		control.update(dt)
		update_weather(dt)
		if surface_map!=null:
			var wind := Evolution.wind_at(track.wind,elapsed)
			for car in cars:
				car.wind = wind*track.acoustics.exposure_at(car.s) if track.acoustics!=null else wind
		if mode=="qualify" and not qualifying_final: run_qualifying(dt)
	if countdown<=0: replay.record(cars,dt)
	# Traffic and ground contact consume the same pre-drive pose. Populate
	# both snapshots in one pass, before any driver can move a car.
	var precast := dt>0.0 and _prepare_rays(dt)
	update_air(dt if precast else 0.0)
	# A remote car may move during this loop. Offline, transforms stay
	# fixed until the solver runs after all drivers have applied forces.
	var use_snapshot := online_setup.is_empty()
	var arrivals := false
	var is_headless := _is_headless
	var nose_view := int(profile.options.camera)!=DrivingView.Mount.CHASE
	var cam_pos := camera.global_position
	var watch_vel := cars[watch_car].linear_velocity if not cars.is_empty() else Vector3.ZERO
	if not is_headless: _select_audio_cars(cam_pos)
	if precast: _cast_rays()
	var now_ms := Time.get_ticks_msec()
	for i in range(cars.size()):
		var car := cars[i]
		if not car.visible: continue
		# Only a steering calculation made for this command can be reused.
		car.aim_ready = false
		var command := Vector3(0,0,0.09 if i==0 and finished and finish_reveal>=0 else 1.0)
		if not clocks[i].retired.is_empty():
			command = retired_input(i)
			# A retired rival pulls off and stops; marshals take it away in time. The player's own
			# car stays where it stopped, unless it closes the pits to the others.
			if (i!=0 or spectate or control.pit_wrecks.has(0)) and car.visible and elapsed>control.cleared_at(i):
				pit_phase[i] = 0
				car.visible = false
				car.freeze = true
				car.collision_layer = 0
				car.collision_mask = 0
				car.stop_audio()
		elif countdown<=0 and clocks[i].finished_at<0 and not is_remote(i):
			if pit_phase[i]>0:
				command = pit_input(i)
				watch_pit_car(i,command,dt)
			else: command = driver(dt) if i==0 and not spectate else rival_input(car,i,dt,use_snapshot)
			if i==0 and not manual_start and not spectate and reaction<0 and not throttle_at_out and command.y>0.5 and since_start()<3.0:
				reaction = since_start()
				notify_driver("Reaction   %.2f s" % reaction)
		if i==0 and manual_start and not finished:
			command = launch_input(command,driver(dt) if countdown>0 else command,dt)
		if i==0 and cooling_lap: command = return_input(dt)
		var retired_here := not clocks[i].retired.is_empty() and (mode=="race" or mode=="sprint")
		if (clocks[i].finished_at>=0 or retired_here) and not results.has(i): arrivals = true
		if clocks[i].finished_at>=0:
			# Cars clear the finish without becoming stationary obstacles.
			car.collision_layer = 0
			car.collision_mask = 1
			if (i!=0 or spectate) and elapsed-clocks[i].finished_at>1.5:
				car.visible = false
				car.freeze = true
				car.stop_audio()
		var remote := is_remote(i)
		if car.visible and remote: follow_remote(i,dt)
		var view_distance := _view_distances[i] if (not is_headless and i<_view_distances.size()) else car.global_position.distance_squared_to(cam_pos)
		if car.visible and not remote:
			car.drive(command.x,command.y,command.z,dt,true,view_distance,_wheel_rays if precast else _empty_f64,i)
			# Later drivers see the speed that drive() just measured. Never
			# replace it with the previous tick's value or predict it in parallel.
			if _scan_ready: _traffic[Traffic.SPEED+i] = car.speed
			if mode=="race" and countdown<=0 and not clocks[i].out_of_race() and not online.shared_race():
				car.stress_brakes(dt)
				if i==0 and has_player_radio(): radio.mechanical_warning(car)
		if i==0 and not finished and not clocks[0].out_of_race() and has_player_radio():
			radio.tick(dt,command.z if countdown<=0 else 0.0)
		effects.update_car(car,cam_pos,remote,view_distance,now_ms)
		if car.visible and not is_headless:
			car.update_audio(car.curb_beside,dt,nose_view,cam_pos,watch_vel,view_distance,_audio_allowed[i]!=0)
	if countdown<=0 and surface_map!=null: update_surface(dt)
	events.service(self,dt,float(profile.options.effects))
	update_crowd(dt)
	track.set_pit_exit_open(not session_active or countdown<=0)
	var finish_s := track.sprint_finish if mode=="sprint" else Track.LINE
	# The flag waves for the player's last lap; spectating, for the leader's.
	var flag_car := 0
	if spectate and mode=="race" and not finished:
		_spectator_order = ordered_grid()
		flag_car = _spectator_order[0]
	if (mode=="race" and clocks[flag_car].lap>=race_laps or mode=="sprint") and (finished or fposmod(finish_s-cars[flag_car].s,track.length_m)<160):
		events.flag.visible = true
		events.flag.position = track.road(finish_s,-track.edge_at(finish_s,-1)-2.4)
		events.flag.rotation.y = atan2(-track.direction(finish_s).x,-track.direction(finish_s).z)+0.4*sin(elapsed*6.0)
	flat_phase = fmod(flat_phase+TAU*dt*cars[watch_car].flat_hz,TAU)
	update_rumble()
	update_wind(dt)
	if not start_reported and elapsed>=6.0 and not finished:
		start_reported = true
		var gained := start_place-(ordered_grid().find(0)+1)
		if gained>0: notify_driver("Start   +%d %s" % [gained,"place" if gained==1 else "places"])
		elif gained<0: notify_driver("Start   %d %s" % [gained,"place" if gained==-1 else "places"])
		else: notify_driver("Start   position held")
	if arrivals:
		var order := ordered_grid()
		for i in order:
			if clocks[i].finished_at>=0 or not clocks[i].retired.is_empty(): results[i] = order.find(i)+1
		# A car still racing can beat a finisher whose adjusted time is in the future.
		if spectate and mode=="race" and clocks[order[0]].total_time()<=elapsed:
			announce_winner(order[0])
	if spectate and mode=="race" and not finished and spectate_settled():
		# Spectating, the race ends when every car is classified, or SPECTATE_WAIT seconds after
		# the first finish. Include projected times before announcing a close result.
		var final_order := project_finishes()
		announce_winner(final_order[0])
		finished = true
		replay.hold(4.0)
		finish_session(false)
		finish_reveal = elapsed+2.8
		menu.hide()
		hud.show()
		message_until = maxf(message_until,finish_reveal)
	elif not finished and results.has(0) and not watching():
		finished = true		# The replay keeps the run to the line and a few seconds past it.
		replay.hold(4.0)
		frozen_result = results[0]
		finish_session(mode not in ["race","sprint"])
		if has_player_radio(): radio.race_finished(frozen_result)
		if mode in ["race","sprint"]:
			finish_reveal = elapsed+2.8
			menu.hide()
			hud.show()
			var gap := "Leader"
			var leader := ordered_grid()[0]
			if not clocks[0].retired.is_empty(): gap = ""
			elif leader!=0: gap = "+%.3f s" % maxf(0.0,clocks[0].total_time()-clocks[leader].total_time())
			elif cars.size()>1:
				var runner := ordered_grid()[1]
				if clocks[runner].finished_at>=0:
					gap = "%.3f s ahead" % (clocks[runner].total_time()-clocks[0].total_time())
				else:
					for row in gap_rows(ordered_grid()):
						if row[1]>=0: gap = "%s  %.1f S" % [row[0],row[2]]
			if championship and results.size()<cars.size(): gap += "   Provisional"
			if clocks[0].retired.is_empty(): notify_driver("Chequered flag   P%d   %s" % [frozen_result,gap])
			else: notify_driver("Retired   ·   %s" % RETIRE_REASONS[clocks[0].retired])
			message_until = finish_reveal
			if mode=="race" and profile.options.cooldown_lap and clocks[0].retired.is_empty() and not online.shared_race() and online_setup.is_empty():
				cooling_lap = true
				return_entry = cars[0].s-track.pit_progress(cars[0].s)
				if pit_phase[0]!=1: return_entry += track.length_m
				cars[0].burn_per_metre = 0.0
				finish_reveal = INF
			stop_cheer()
			for voice in crowd_voices:
				if finish_crowd==null or voice.position.distance_to(cars[0].position)<finish_crowd.position.distance_to(cars[0].position): finish_crowd = voice
			if finish_crowd!=null: finish_crowd.volume_db += 6.0
	elif finish_reveal>=0:
		if cooling_lap and arrivals: update_results()
		if elapsed<finish_reveal:
			# Prepare hidden nodes over the camera hold, before the podium animation.
			var ceremony := podium_on and not online.shared_race()
			if not ceremony or not podium.prepare_step(classification_settled(),podium_entries):
				menu.prepare_classification(cars.size())
		else:
			reset_trackside()
			hud.hide()
			# Keep provisional standings for unfinished races. When the podium
			# can take over directly, only show the final table after it ends.
			if podium_on and not replay.playing and not online.shared_race() and classification_settled():
				settle_results(true)
			else:
				menu.show_page("results")
	elif finished and menu.page in ["results","end_shared_race_confirm","restart_confirm","leave_confirm"] and mode!="school":
		classification_clock += dt
		if arrivals or classification_clock>=0.5:
			classification_clock = 0
			update_results()
		# Online, a player still driving is waited for: their car is not left standing.
		# Spectating, the results show once the race is settled (spectate_settled()).
		if classification_settled() and not replay.playing: settle_results(false)

func classification_settled() -> bool:
	return spectate or results.size()==cars.size() or (elapsed-clocks[0].left_at()>60 and not online.shared_race())

func settle_results(direct: bool) -> void:
	# The result is recorded now, so there is nothing left to confirm.
	if not direct and mode=="race" and menu.page in ["restart_confirm","leave_confirm"]:
		menu_confirmation.clear()
		menu.close_page()
	if mode=="race" and not online.shared_race():
		finalize_driver_of_the_day(ordered_grid() if spectate else project_finishes())
	update_results()
	if mode=="race" and not spectate:
		profile.last_race = "Last race · %d %s    %s" % [race_laps,"lap" if race_laps==1 else "laps",menu.summary]
		if not championship:
			finalize_player_race(player_race_snapshot(),ordered_grid(),not clocks[0].retired.is_empty(),"retired")
		profile.save_driver()
	if championship and mode=="race" and not awarded: award_points(not clocks[0].retired.is_empty())
	if not player_race_start.is_empty() and profile.last_player_race.get("id")==player_race_start.id:
		menu.final_player_result = profile.last_player_race
	get_tree().paused = true
	if not start_podium():
		freeze_world()
		if direct: menu.show_page("results")
		elif menu.page=="results":
			if not menu.final_player_result.is_empty(): menu.show_page("results")
			elif online.is_host(): menu.refresh()

func announce_winner(i: int) -> void:
	if winner_told or clocks[i].finished_at<0: return
	winner_told = true
	notify_driver("Chequered flag   ·   %s wins" % driver_name(i))

# Spectating: every car is classified, or the first finish was SPECTATE_WAIT seconds ago.
func spectate_settled() -> bool:
	if results.size()==cars.size(): return true
	var winner := -1.0
	for clock in clocks:
		if clock.finished_at>=0 and (winner<0 or clock.finished_at<winner): winner = clock.finished_at
	return winner>=0 and elapsed-winner>SPECTATE_WAIT

# The results are made final with cars still running: each is given the finish its pace so
# far would bring, the distance it has left to the flag at its average lap, so the whole
# field is classified over the full race distance and scores by that order.
func project_finishes() -> Array[int]:
	var flag_station := Track.LINE+race_laps*track.length_m
	# A car yet to complete a lap runs at the field's mean lap: its average since the
	# standing start would make it far too slow.
	var field_lap := 0.0
	var timed := 0
	for i in range(cars.size()):
		var mean := mean_lap(i)
		if mean>0:
			field_lap += mean
			timed += 1
	if timed>0: field_lap /= timed
	for i in range(cars.size()):
		var clock := clocks[i]
		if clock.out_of_race(): continue
		var lap := mean_lap(i)
		if lap<=0: lap = field_lap if field_lap>0 else lap_since_start(i)
		if lap<=0: continue
		clock.finished_at = elapsed+maxf(0.0,flag_station-cars[i].s)/track.length_m*lap
		clock.projected = true
	var order := ordered_grid()
	for place in range(order.size()):
		if clocks[order[place]].out_of_race(): results[order[place]] = place+1
	return order

func finalize_driver_of_the_day(order: Array[int]) -> void:
	if driver_of_the_day_finalized or race_grid_positions.is_empty() or online.role!=Online.Role.OFF or not online_setup.is_empty(): return
	driver_of_the_day_finalized = true
	var i := DriverOfTheDay.select(order,race_grid_positions,clocks)
	if i<0: return
	var start := race_grid_positions[i]
	var finish := order.find(i)+1
	var clock := clocks[i]
	menu.driver_of_the_day = {
		"driver":i, "id":driver_ids[i], "team":team_ids[i], "name":driver_name(i), "start":start, "finish":finish, "gained":start-finish,
		"best_lap":clock.session_best, "stops":clock.stops, "penalty":clock.penalty
	}
	if not spectate: radio.announce_driver_of_the_day(i)

# A car's mean lap: its completed laps, leaving out any a red flag cut short and the first,
# from the standing start, once there are others. 0 before its first lap.
func mean_lap(i: int) -> float:
	var times := clocks[i].lap_times
	if times.is_empty(): return 0.0
	var cut := clocks[i].cut_laps
	var sum := 0.0
	var count := 0
	for k in range(1,times.size()):
		if cut.has(k): continue
		sum += times[k]
		count += 1
	if count>0: return sum/count
	return 0.0 if cut.has(0) else times[0]

# A car's lap at its average since the start; 0 when it has driven too little to tell.
func lap_since_start(i: int) -> float:
	var driven: float = cars[i].s-restart_stations.get(i,start_station(i))
	if driven<track.length_m*0.1 or since_start()<=0: return 0.0
	return since_start()*track.length_m/driven

# Slipstream and dirty air: each car takes the strongest effect of any racing car ahead of it
# and in line with it, measured from car centre to car centre along its own heading.
func batch_traffic(count: int, ray_dt := 0.0) -> void:
	if _traffic.is_empty():
		_traffic.resize(Traffic.SIZE)
		_traffic[Traffic.RANGE_M] = Car.TOW_RANGE
		_traffic[Traffic.NEAR_M] = Car.AIR_NEAR
		_traffic[Traffic.EDGE] = Car.AIR_EDGE
		_traffic[Traffic.WIDTH] = Car.AIR_WIDTH
		_traffic[Traffic.DRAG] = Car.TOW_DRAG
		_traffic[Traffic.DOWN] = Car.WAKE_DOWNFORCE
		_traffic[Traffic.WAKE_RANGE] = Car.WAKE_RANGE
		_traffic[Traffic.YIELD_ANGLE] = YIELD_TURNING
		_traffic[Traffic.YIELD_MARGIN] = YIELD_MARGIN
		_traffic[Traffic.YIELD_SPEED] = YIELD_SPEED
		_traffic[Traffic.BODY_LENGTH] = Car.BODY_SIZE.z
	_scan_ready = native_scan and _has_native_scan and clocks.size()==count
	_traffic[Traffic.COUNT] = count
	_traffic[Traffic.LAP] = track.length_m
	_traffic_line_t.resize(count)
	for j in range(count):
		var car := cars[j]
		var pose := car.global_transform
		if ray_dt>0.0: _pack_rays(j,car,pose,ray_dt)
		var velocity := car.linear_velocity
		var p := j*3
		_traffic_line_t[j] = fposmod(car.s,track.length_m)/Track.STEP
		if _scan_ready:
			_traffic[Traffic.FLAGS+j] = float((1 if car.visible else 0) | (2 if pit_phase[j]==0 else 0) | (4 if not clocks[j].out_of_race() else 0))
			_traffic[Traffic.LINE_T+j] = _traffic_line_t[j]
			_traffic[Traffic.LANE+j] = car.lane
			_traffic[Traffic.DRIFT+j] = velocity.dot(car.road_right)*0.4
		_traffic[Traffic.STATION+j] = car.s
		_traffic[Traffic.SPEED+j] = car.speed if car.visible else 0.0
		_traffic[Traffic.ACTIVE+j] = float(car.visible and car.collision_layer!=0)
		_traffic[Traffic.POS+p] = pose.origin.x
		_traffic[Traffic.POS+p+1] = pose.origin.y
		_traffic[Traffic.POS+p+2] = pose.origin.z
		_traffic[Traffic.FRONT+p] = pose.basis.z.x
		_traffic[Traffic.FRONT+p+1] = pose.basis.z.y
		_traffic[Traffic.FRONT+p+2] = pose.basis.z.z
		_traffic[Traffic.LEFT+p] = pose.basis.x.x
		_traffic[Traffic.LEFT+p+1] = pose.basis.x.y
		_traffic[Traffic.LEFT+p+2] = pose.basis.x.z
		_traffic[Traffic.VELOCITY+p] = velocity.x
		_traffic[Traffic.VELOCITY+p+1] = velocity.y
		_traffic[Traffic.VELOCITY+p+2] = velocity.z
	if _has_grid_slot:
		_grid_slot[0] = _traffic
		_traffic = PackedFloat64Array()
		ClassDB.class_call_static(&"FormulaWheels",&"traffic_slot",_grid_slot)
		_traffic = _grid_slot[0]
		_grid_slot[0] = null
	else:
		_traffic = ClassDB.class_call_static(&"FormulaWheels",&"traffic",_traffic)
	for j in range(count):
		cars[j].tow = _traffic[Traffic.TOW+j]
		cars[j].wake = _traffic[Traffic.WAKE+j]

func update_air(ray_dt := 0.0) -> void:
	# Each car's position is read once here rather than once for every pair of cars.
	var count := cars.size()
	_batched_traffic = count>0 and count<=Traffic.CAPACITY and online_setup.is_empty() and countdown<=0 and cars[0].native_wheels and _has_native_traffic
	if _batched_traffic:
		batch_traffic(count,ray_dt)
		return
	_scan_ready = false
	_wake_stations.resize(count)
	_wake_forward.resize(count)
	_wake_left.resize(count)
	_wake_velocity.resize(count)
	_traffic_stations.resize(count)
	var share := online_setup.is_empty() and countdown<=0
	if share:
		_traffic_gaps.resize(count*count)
		_traffic_line_t.resize(count)
	for j in range(count):
		var pose := cars[j].global_transform
		if ray_dt>0.0: _pack_rays(j,cars[j],pose,ray_dt)
		_wake_positions[j] = pose.origin
		_wake_forward[j] = pose.basis.z
		_wake_left[j] = pose.basis.x
		_wake_velocity[j] = cars[j].linear_velocity
		_traffic_stations[j] = cars[j].s
		if share: _traffic_line_t[j] = fposmod(_traffic_stations[j],track.length_m)/Track.STEP
		_wake_stations[j] = _traffic_stations[j]
		cars[j].tow = 0.0
		cars[j].wake = 0.0
	var half_lap := track.length_m*0.5
	# Each pair is measured once: the gap from the second car to the first is the same, negated.
	for i in range(count):
		var station := _traffic_stations[i]
		var row := i*count
		for j in range(i+1,count):
			# Share the lap wrap. AI uses full precision, wake uses rounded endpoints.
			var gap := _traffic_stations[j]-station
			if gap< -half_lap or gap>=half_lap: gap = wrapf(gap,-half_lap,half_lap)
			if share:
				_traffic_gaps[row+j] = gap
				_traffic_gaps[j*count+i] = -gap
			if absf(gap)>Car.TOW_RANGE+6.0: continue
			if gap>=-1.0: take_air(i,j,half_lap)
			if gap<=1.0: take_air(j,i,half_lap)

# The slipstream and dirty air car i takes from car j, when j is ahead of it and in line with it.
func take_air(i: int, j: int, half_lap: float) -> void:
	var car := cars[i]
	if not car.visible or car.speed<10.0: return
	var wake_gap := wrapf(_wake_stations[j]-_wake_stations[i],-half_lap,half_lap)
	if wake_gap<=0.0 or wake_gap>Car.TOW_RANGE+5.0: return
	var other := cars[j]
	if not other.visible or other.collision_layer==0: return
	var rel := _wake_positions[j]-_wake_positions[i]
	var ahead := rel.dot(_wake_forward[i])
	if ahead<=0.0 or ahead>=Car.TOW_RANGE: return
	var side := absf(rel.dot(_wake_left[i]))
	if side>=Car.AIR_EDGE: return
	var flow := smoothstep(0.0,10.0,_wake_velocity[j].dot(_wake_forward[i]))
	if flow==0.0: return
	var shares := Car.air_shares(ahead,side)*flow
	car.tow = maxf(car.tow,shares.x)
	car.wake = maxf(car.wake,shares.y)

func finish_session(show_results := true) -> void:
	radio.dismiss()
	finished = true
	stop_rumble()
	flush_race_log()
	save_frame_stats()
	mark_running_round()
	menu.graph = {}
	if mode=="trial":
		menu.summary = "%d completed laps" % maxi(0,clocks[0].lap-1)
		if not clocks[0].retired.is_empty(): menu.summary = "Retired · %s    ·    %s" % [RETIRE_REASONS[clocks[0].retired],menu.summary]
		menu.report = trial_debrief()
		menu.graph = telemetry_graph()
		get_tree().paused = true
		freeze_world()
	elif spectate:
		# A watched race is no one's result here: the Quick Race's last race stays the player's.
		update_results()
	else:
		menu.summary = "P%d of %d    ·    %s" % [frozen_result,cars.size(),Profile.clock_time(clocks[0].total_time())]
		if not clocks[0].retired.is_empty(): menu.summary = "Retired    ·    %s" % RETIRE_REASONS[clocks[0].retired]
		# Only settle_results may persist a position after penalties and late arrivals.
		update_results()
	# Races keep the camera on the finish before revealing the report.
	# Build the page once when it becomes visible.
	if show_results:
		hud.visible = false
		menu.show_page("results")

# The Time Trial graph: car data along the session's best lap, the personal-best lap the
# session began with, and the speed the player's plan reaches, each sampled every
# Telemetry.BIN metres from the line; and delta, the session best's time minus the personal
# best's at every TRACE_BIN metres (positive where it is behind). Empty when no clean lap
# was completed; delta is empty without a personal best to compare.
func telemetry_graph() -> Dictionary:
	if not Telemetry.valid(telemetry.best,track.length_m): return {}
	var reached := guide.reached
	var planned := PackedFloat32Array()
	if reached.size()>0:
		for k in range(Telemetry.samples(telemetry.best)):
			planned.append(track.sample(reached,Track.LINE+k*Telemetry.BIN))
	var gaps := PackedFloat32Array()
	var marks := floori(track.length_m/TRACE_BIN)-2
	if trial_reference.size()>=marks and session_trace.size()>=marks:
		for k in range(mini(trial_reference.size(),session_trace.size())):
			gaps.append(session_trace[k]-trial_reference[k])
	return {"length":track.length_m,"best":telemetry.best,"reference":telemetry_reference,"planned":planned,"delta":gaps,"delta_bin":TRACE_BIN}

# Seconds to three decimals with a sign, for differences.
static func signed(seconds: float) -> String:
	return "%s%.3f" % ["+" if seconds>=0 else "-",absf(seconds)]

# Sector times of a lap trace: use the same split locations as the live clock.
func trace_sectors(trace: PackedFloat32Array, lap_time: float) -> PackedFloat32Array:
	var first := time_at(trace,track.length_m*track.sector_splits.x,TRACE_BIN)
	var second := time_at(trace,track.length_m*track.sector_splits.y,TRACE_BIN)
	if is_nan(first) or is_nan(second): return PackedFloat32Array()
	return PackedFloat32Array([first,second-first,lap_time-second])

# The Time Trial result: best and ideal laps, sector times against the personal best the
# session began with, and the 200 m stretches where the most time was gained and lost.
func trial_debrief() -> String:
	var clock := clocks[0]
	var rows := PackedStringArray()
	rows.append("Session best    "+Profile.clock_time(clock.session_best))
	rows.append("Personal best    "+Profile.clock_time(profile.best))
	if clock.top_speed>0: rows.append("Top speed    %s km/h" % kmh(clock.top_speed))
	if clock.session_best<=0: return "\n".join(rows)
	rows.append("Average speed on your best lap    %s km/h" % kmh(track.length_m/clock.session_best,1))
	var ideal := clock.ideal_lap()
	if ideal>0 and ideal<clock.session_best-0.0005: rows.append("Ideal lap from your best sectors    "+Profile.clock_time(ideal))
	var reference := trace_sectors(trial_reference,trial_reference_best) if trial_reference.size()>0 else PackedFloat32Array()
	rows.append("")
	rows.append("Sector\tBest lap\tBest sector"+("\tTo personal best" if reference.size()==3 else ""))
	for k in range(3):
		var row := "S%d\t%.3f\t%.3f" % [k+1,clock.best_lap_sectors[k],clock.best_sectors[k]]
		if reference.size()==3: row += "\t"+signed(clock.best_lap_sectors[k]-reference[k])
		rows.append(row)
	rows.append("")
	if reference.size()<3 or session_trace.size()<30:
		rows.append("Set a dry personal best, then drive again to see where you gain and lose time." if reference.size()<3 else "")
		return "\n".join(rows).strip_edges()
	# Change of the gap to the personal best over each 200 m stretch of the session's best lap.
	var span := 20
	var count := mini(session_trace.size(),trial_reference.size())
	var gain := INF
	var gain_at := 0
	var loss := -INF
	var loss_at := 0
	for k in range(0,count-span):
		var change := (session_trace[k+span]-trial_reference[k+span])-(session_trace[k]-trial_reference[k])
		if change<gain:
			gain = change
			gain_at = k
		if change>loss:
			loss = change
			loss_at = k
	if gain<-0.02: rows.append("Most time gained    "+stretch(gain_at,span)+"    "+signed(gain))
	if loss>0.02: rows.append("Most time lost    "+stretch(loss_at,span)+"    "+signed(loss))
	if gain>=-0.02 and loss<=0.02: rows.append("Your best lap matched your personal best all the way round.")
	return "\n".join(rows)

# A stretch of the lap by its corner, when one is named there, and its distance from the line.
func stretch(first_bin: int, bins: int) -> String:
	var from_d := first_bin*TRACE_BIN
	var to_d := (first_bin+bins)*TRACE_BIN
	var corner := track.corner_between(Track.LINE+from_d,Track.LINE+to_d).capitalize()
	var where := "%.1f to %.1f km" % [from_d/1000.0,to_d/1000.0]
	return corner+"  ·  "+where if corner!="" else where

# The headings of the top and average speed columns, the unit on a second line to keep them narrow.
func speed_headings() -> String:
	return "\tTop"+menu.CELL_BREAK+"km/h\tAvg"+menu.CELL_BREAK+"km/h"

# A speed in metres a second as km/h, to the given decimals; blank when there is none.
func kmh(metres_a_second: float, decimals := 0) -> String:
	if metres_a_second<=0: return ""
	return ("%."+str(decimals)+"f") % (metres_a_second*3.6)

func update_results() -> void:
	var rows := PackedStringArray()
	var order := ordered_grid()
	var racing := mode=="race"
	var winner := clocks[order[0]].total_time() if not order.is_empty() else -1.0
	var fastest := 0.0
	var fastest_driver := -1
	for i in order:
		var lap := clocks[i].fastest_lap()
		if lap>0 and (fastest<=0 or lap<fastest):
			fastest = lap
			fastest_driver = i
	rows.append("Pos\tDriver\tTime"+("\tBest lap" if racing else "")+speed_headings()+"\t")
	for place in range(order.size()):
		var i := order[place]
		var t := clocks[i].total_time()
		var status := "On course"
		if t>=0: status = Profile.clock_time(t) if place==0 else "+"+("%.3f" % (t-winner))
		elif not clocks[i].retired.is_empty(): status = "DNF"
		elif racing and clocks[0].out_of_race() and elapsed-clocks[0].left_at()>=60 and not online.shared_race():
			# The results are final with this car still running: it did not retire, so it is
			# classified where it ran, laps down on a finished winner, else by the lap it was on.
			if winner>=0:
				var down := maxi(1,clocks[order[0]].lap_times.size()-clocks[i].lap_times.size())
				status = "+%d %s" % [down,"lap" if down==1 else "laps"]
			else: status = "Lap %d of %d" % [clampi(clocks[i].lap,1,race_laps),race_laps]
		# Notes stack in the last column, one to a line, so the table stays narrow.
		var notes := PackedStringArray()
		if i==menu.driver_of_the_day.get("driver",-1): notes.append(menu.DOTD_BADGE)
		if t<0 and not clocks[i].retired.is_empty():
			# The reason's last word on a line of its own.
			var reason: String = RETIRE_REASONS[clocks[i].retired]
			var cut := reason.rfind(" ")
			notes.append(reason.substr(0,cut)+menu.CELL_BREAK+reason.substr(cut+1) if cut>0 else reason)
		if t>=0 and clocks[i].projected: notes.append("projected")
		if clocks[i].penalty>0: notes.append("incl. +%d s" % roundi(clocks[i].penalty))
		if clocks[i].stops>0: notes.append("%d %s" % [clocks[i].stops,"stop" if clocks[i].stops==1 else "stops"])
		if racing and i==fastest_driver: notes.append("fastest lap")
		var row := "%d\t%s\t%s" % [place+1,driver_name(i),status]
		if racing: row += "\t"+(Profile.clock_time(clocks[i].fastest_lap()) if clocks[i].fastest_lap()>0 else "")
		row += "\t"+kmh(clocks[i].top_speed)+"\t"+kmh(clocks[i].average_speed(track.length_m),1)
		rows.append(row+"\t"+menu.CELL_BREAK.join(notes))
	if racing and not spectate and clocks[0].lap_times.size()>1:
		var laps := PackedStringArray()
		for k in range(clocks[0].lap_times.size()): laps.append("%d  %s" % [k+1,Profile.clock_time(clocks[0].lap_times[k])])
		rows.append("")
		rows.append("Your laps    "+"     ".join(laps))
	if spectate and not order.is_empty():
		# Watched: the winner and their time, or who led if no one has finished.
		var first := order[0]
		menu.summary = "Winner    %s    ·    %s" % [driver_name(first),Profile.clock_time(clocks[first].total_time())] if clocks[first].total_time()>=0 else "Leader    %s" % driver_name(first)
	elif mode=="race" and clocks[0].finished_at>=0:
		menu.summary = "P%d of %d    ·    %s" % [order.find(0)+1,cars.size(),Profile.clock_time(clocks[0].total_time())]
	elif mode=="race" and not clocks[0].retired.is_empty():
		menu.summary = "Retired    ·    %s" % RETIRE_REASONS[clocks[0].retired]
	if menu.page=="results" and is_instance_valid(menu.summary_row): menu.summary_row.text = menu.summary
	if championship and mode=="race":
		menu.season_next = ""
		if awarded:
			menu.finale_ready = season_complete()
			rows.append("")
			rows.append("Championship after round %d of %d" % [current_round,Profile.SEASON.size()])
			rows.append_array(menu.title_lines())
			var table := standings()
			for place in range(table.size()):
				var points: int = profile.season_points[table[place]]
				rows.append("%d\t%s\t%d %s" % [place+1,driver_name(table[place]),points,"point" if points==1 else "points"])
			if profile.season_round==0:
				rows.append("")
				rows.append("Champion    "+driver_name(table[0]))
				if profile.has_team_championship(): rows.append("Constructors' champion    "+Teams.NAMES[profile.team_standings()[0][0]])
			else:
				menu.season_next = Profile.CIRCUITS[profile.season_order[profile.season_round-1]]
		else:
			# The round is scored once every car is classified, whichever way the player
			# leaves, so the results stay open until then.
			rows.append("")
			rows.append("Points are added when every car is classified.")
			var running := cars.size()-results.size()
			menu.awaiting = "Waiting for %d %s to finish · provisional classification" % [running,"car" if running==1 else "cars"] if clocks[0].out_of_race() else ""
			if current_round<Profile.SEASON.size(): menu.season_next = Profile.CIRCUITS[profile.season_order[current_round]]
	menu.report = "\n".join(rows)
	if menu.visible and menu.page=="results": menu.refresh_report()
	if menu.page=="results" and is_instance_valid(menu.awaiting_row):
		menu.awaiting_row.text = menu.awaiting

func show_cursor() -> void:
	mouse_idle = 0.0
	if cursor_hidden:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		cursor_hidden = false

func update_cursor(dt: float) -> void:
	if not session_active or finished or menu.visible or get_tree().paused:
		show_cursor()
	elif not cursor_hidden:
		mouse_idle += dt
		if mouse_idle>=CURSOR_IDLE_SECONDS:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			cursor_hidden = true

func _process(dt: float) -> void:
	record_frame()
	update_cursor(dt)
	pedals.watch(dt,session_active and countdown<=0 and not cars.is_empty() and cars[0].speed>15.0)
	if session_active:
		update_hold(dt)
		if finished and radio.visible: radio.dismiss()
		# The shader warm-up moves the camera round the lap behind the loading screen.
		if not warmup.busy:
			update_camera(dt,false)
			if not replay.playing and not _is_headless:
				effects.update_contacts(cars,camera.global_position,remotes,camera.global_basis.z)
		update_tags()
		hud_text_wait -= dt
		refresh_hud(true)
		if surface_map!=null: surface_map.flush_textures()
	if is_instance_valid(track):
		track.update_lights(camera.global_position)
		update_ultra_night_lights()
		if track.has_method("update_flag_panels"):
			var flag_mode := 0
			if control.state==RaceControl.RED: flag_mode = 4
			elif control.state==RaceControl.SAFETY_CAR: flag_mode = 2
			elif control.state==RaceControl.VSC: flag_mode = 3
			elif not control.hazards.is_empty(): flag_mode = 1
			if flag_mode==1: track.update_flag_panels(flag_mode,elapsed,control.panel_zones())
			else: track.update_flag_panels(flag_mode,elapsed)
		if track.garages!=null and session_active and not warmup.busy:
			update_pit_crew(dt)
	if wet and session_active: rain.global_position = camera.global_position+camera_direction*10.0+Vector3.UP*16.0

func update_pit_crew(dt: float) -> void:
	if _bay_states.size()!=11: _bay_states.resize(11)
	_bay_states.fill(0)
	if not pit_called.has(true) and pit_phase.count(0)==pit_phase.size():
		# Crews still need to finish walking back into the garages.
		track.garages.update_crew(_bay_states,dt,elapsed)
		return
	for i in range(mini(cars.size(),pit_slot.size())):
		var slot := pit_slot[i]
		if slot<0 or slot>=11: continue
		var ph := pit_phase[i]
		var st := 0
		if ph==2: st = 2
		elif ph==1: st = 1
		elif ph==3: st = 3
		elif pit_called[i]:
			var approach := track.pit_approach(cars[i].s)
			if approach>-260.0 and approach<track.pit_length(): st = 1
		if st==0: continue
		var cur := _bay_states[slot]
		if st==2 or (st==1 and cur!=2) or (st==3 and cur==0):
			_bay_states[slot] = st
	track.garages.update_crew(_bay_states,dt,elapsed)

func update_ultra_night_lights() -> void:
	var active := night and int(profile.options.detail)>=ULTRA and session_active and not warmup.busy
	if not active or not is_instance_valid(track):
		for pool in night_pools: pool.visible = false
		if tail_glow!=null: tail_glow.visible = false
		return
	var lamp_col: Color = track.illumination.tint if track.illumination!=null else day_mood().lamp
	var heads := track.nearest_heads(camera.global_position)
	for k in range(night_pools.size()):
		var pool := night_pools[k]
		var active_pool := k<heads.size()
		if pool.visible!=active_pool: pool.visible = active_pool
		if active_pool:
			if pool.light_color!=lamp_col: pool.light_color = lamp_col
			var location := heads[k]+Vector3.DOWN*3.0
			if pool.global_position!=location: pool.global_position = location
	if tail_glow!=null and not cars.is_empty() and watch_car<cars.size():
		var car: Car = cars[watch_car]
		var lit: bool = wet or car.brake_pedal>0.15
		tail_glow.visible = lit
		if lit:
			tail_glow.global_position = car.global_position-car.global_basis.z*3.0+Vector3.UP*0.55
			tail_glow.light_energy = 2.1 if car.brake_pedal>0.15 else 1.1

func new_tag(car: Car) -> Label3D:
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.font_size = 44
	tag.pixel_size = 0.011
	tag.outline_size = 10
	tag.modulate = Color("#fff2d2")
	tag.outline_modulate = Color("#10151c")
	tag.position = Vector3(0,1.75,0)
	tag.visible = false
	car.add_child(tag)
	return tag

# Compare angular footprints in camera space. A nearer car and its tag
# reserve their column so distant names cannot stack on its rear wing.
var _tag_boxes: Array[Rect2] = []
var _tag_depths := PackedFloat32Array()
var _tag_limits := Vector2.ZERO

func _project_tags() -> void:
	if _tag_boxes.size()!=cars.size():
		_tag_boxes.resize(cars.size())
		_tag_depths.resize(cars.size())
	var view := camera.global_transform.affine_inverse()
	var projection := camera.get_camera_projection()
	_tag_limits = Vector2(0.98/projection.x.x,0.98/projection.y.y)
	var ref_pos := cars[watch_car].global_position
	for i in cars.size():
		_tag_depths[i] = INF
		if i==watch_car or not cars[i].visible or clocks[i].out_of_race(): continue
		if cars[i].global_position.distance_squared_to(ref_pos)>=2025.0: continue
		var tag := own_tag if i==0 else name_tags[i-1]
		var p := view*tag.global_position
		var depth := -p.z
		if depth<0.5 or depth>55.0: continue
		_tag_depths[i] = depth
		var half_width := maxf(1.1,0.17*tag.text.length()+0.12)
		_tag_boxes[i] = Rect2((p.x-half_width)/depth,(p.y-1.8)/depth,2.0*half_width/depth,2.2/depth)

func _tag_unobstructed(i: int) -> bool:
	var depth := _tag_depths[i]
	if depth==INF: return false
	var label := _tag_boxes[i]
	label.position.y += 1.4/depth
	label.size.y = 0.8/depth
	# Do not draw a fragment of a name as a rival passes the edge.
	if absf(label.get_center().x)+label.size.x*0.5>_tag_limits.x: return false
	if absf(label.get_center().y)+label.size.y*0.5>_tag_limits.y: return false
	for j in _tag_depths.size():
		if _tag_depths[j]>depth or (_tag_depths[j]==depth and j>=i): continue
		if label.intersects(_tag_boxes[j]): return false
	return true

# Rival names float over the cars near the player in a race; spectating, car 0's too.
func update_tags() -> void:
	var shown := grid_intro<=0 and bool(profile.options.name_tags) and (mode=="race" or mode=="sprint") and clocks.size()==cars.size()
	if not shown:
		if own_tag!=null and own_tag.visible: own_tag.visible = false
		for tag in name_tags:
			if tag!=null and tag.visible: tag.visible = false
		return
	var ref_pos := cars[watch_car].global_position
	if not _is_headless: _project_tags()
	for k in range(-1,cars.size()-1):
		var car := cars[k+1]
		var tag := own_tag if k<0 else name_tags[k]
		if tag==null: continue
		var dist_sq := car.global_position.distance_squared_to(ref_pos)
		var vis := (k>=0 or spectate) and car.visible and not clocks[k+1].out_of_race() and dist_sq>9.0 and dist_sq<2025.0
		if vis and not _is_headless: vis = _tag_unobstructed(k+1)
		if tag.visible!=vis: tag.visible = vis
		# A changed colour rebuilds the tag's text mesh: fade only a tag that is shown, and only
		# when its fade changes (it holds at 1 within 33 m).
		if not vis: continue
		# Quantize fade steps so moving cars between 33 m and 45 m do not rebuild text meshes every frame.
		var fade := snappedf(clampf((45.0-sqrt(dist_sq))/12.0,0.0,1.0),0.125)
		if tag.modulate.a!=fade: tag.modulate.a = fade
		if tag.outline_modulate.a!=fade: tag.outline_modulate.a = fade

func camera_shake(dt: float) -> Vector3:
	if not profile.options.camera_shake or countdown>0: return Vector3.ZERO
	var car := cars[watch_car]
	var rough := 0.0
	for i in range(4):
		if not car.wheel_grounded[i]: continue
		if car.wheel_surface[i]==Car.CURB: rough += 0.010*car.kerb_roughness[i]
		elif car.wheel_surface[i]==Car.GRASS: rough += 0.018
		elif car.wheel_surface[i]==Car.GRAVEL: rough += 0.030
	var amount := rough*clampf(car.speed/25.0,0.0,1.0)+car.impact*0.14
	var vibration := Vector3.ZERO
	vibration.y = 0.024*car.bump+0.009*car.flat_strength*sin(flat_phase)
	if int(profile.options.camera)!=DrivingView.Mount.CHASE:
		# Keep the visible vibration below the display refresh rate.
		engine_phase = fmod(engine_phase+TAU*dt*(9.0+car.rpm*0.0008),TAU)
		vibration.y += 0.0014*sin(engine_phase)+0.002*sin(shake_time*83.0)*clampf(car.speed/70.0,0.0,1.0)
		vibration.z += 0.012*car.shift_timer/Car.SHIFT_TIME
		amount *= 0.34
	shake_time += dt
	return vibration+Vector3(sin(shake_time*37.0)+0.6*sin(shake_time*23.0+0.7),sin(shake_time*43.0+1.3)+0.5*sin(shake_time*29.0),0.0)*amount

func update_camera(dt: float, snap: bool) -> void:
	if watching() and not cars[watch_car].visible: watch_next(1)
	var car := cars[watch_car]
	var pose := car.global_transform if snap else car.get_global_transform_interpolated()
	if grid_intro>0:
		var first := cars[0].s
		for entrant in cars: first = maxf(first,entrant.s)
		var t := 1.0-grid_intro/GRID_SHOT
		DrivingView.hide_mirrors(camera)
		camera.near = 0.08
		camera.fov = 58
		camera.position = track.road(first+8.0-t*2.0,-5.6)+Vector3.UP*0.85
		camera.look_at(track.road(first-13.0)+Vector3.UP*0.75)
		return
	if spectate and control.safety_car_out() and control.collected_at>=0 and elapsed-control.collected_at<4.0:
		DrivingView.hide_mirrors(camera)
		camera.near = 0.1
		camera.fov = 58.0
		camera.global_position = track.road(control.sc_s+13.0,4.0)+Vector3.UP*4.0
		camera.look_at(track.road(control.sc_s-8.0)+Vector3.UP)
		return
	var mount := int(profile.options.camera)
	camera.fov = float(profile.options.field_of_view)
	shake_offset = Vector3.ZERO if snap else camera_shake(dt)
	if mount==DrivingView.Mount.COCKPIT and not snap and profile.options.camera_shake and countdown<=0:
		var lean := Vector3(-car.lateral_accel*0.0007,0,-car.long_accel*0.0008).limit_length(0.018)
		head_offset = head_offset.lerp(lean,1.0-exp(-9.0*dt))
	else:
		head_offset = Vector3.ZERO
	if mount!=DrivingView.Mount.CHASE:
		camera_direction = pose.basis.z
		if mount==DrivingView.Mount.COCKPIT:
			Car.Steering.readout(car.steering,car.gear,car.speed,car.rpm)
		DrivingView.onboard(camera,pose,mount,head_offset+Vector3.UP*car.service_lift,shake_offset)
		return
	# Follow the grade and a fraction of the banking without rolling with every wheel strike.
	var heading := pose.basis.z
	heading.y = clampf(heading.y,-0.28,0.28)
	var blend := 1.0 if snap else 1.0-exp(-10.0*dt)
	camera_direction = camera_direction.lerp(heading.normalized(),blend).normalized()
	chase_up = chase_up.lerp(Vector3.UP.lerp(pose.basis.y,0.35),blend).normalized()
	DrivingView.chase(camera,pose.origin,camera_direction,chase_up)
	camera.global_position += camera.global_basis*shake_offset*0.65

# The car the camera moves to from the one watched, step places on in the running order,
# skipping cars off the track.
func watch_next(step: int) -> void:
	var order := watched_order()
	var at := maxi(0,order.find(watch_car))
	for k in range(1,order.size()+1):
		var i: int = order[posmod(at+k*step,order.size())]
		if cars[i].visible:
			if i!=watch_car:
				watch_car = i
				hear_from(i)
				update_camera(1.0,true)
			return

func hear_from(i: int) -> void:
	for k in range(cars.size()): cars[k].set_player_audio(k==i)

# The running order as the host last sent it, or as this computer has it until then.
func watched_order() -> Array[int]:
	var order: Array[int] = []
	for entry: Array in watch_order: order.append(int(entry[0]))
	if order.size()!=cars.size():
		if not finished and _spectator_order.size()==cars.size() and online_setup.is_empty():
			return _spectator_order
		order = ordered_grid()
	return order

func watched_lap(i: int) -> int:
	for entry: Array in watch_order:
		if int(entry[0])==i: return int(entry[1])
	return clocks[i].lap

func _watch_status(i: int) -> String:
	var clock := clocks[i]
	return "   OUT" if not clock.retired.is_empty() else "   FLAG" if clock.finished_at>=0 else ""

func _format_watch_row(place: int, marked: bool, name_text: String, status: String) -> String:
	return "%s%2d   %s%s" % ["›  " if marked else "    ",place,name_text.to_upper(),status]

func _watch_standings(order: Array[int]) -> String:
	if not spectate or online.role!=Online.Role.OFF or not online_setup.is_empty():
		var rows := PackedStringArray()
		for k in range(order.size()):
			var i := order[k]
			rows.append(_format_watch_row(k+1,i==watch_car,driver_name(i),_watch_status(i)))
		return "\n".join(rows)
	var count := order.size()
	var resized := _watch_rows.size()!=count
	if resized:
		_watch_row_cars.resize(count)
		_watch_row_drivers.resize(count)
		_watch_row_aliases.resize(count)
		_watch_row_status.resize(count)
		_watch_rows.resize(count)
	var changed := resized
	for k in range(count):
		var i := order[k]
		var driver_id: int = driver_ids[i]
		var alias: String = shown_names.get(i,"")
		var status := _watch_status(i)
		var marked := i==watch_car
		if (not resized and i==_watch_row_cars[k] and driver_id==_watch_row_drivers[k]
				and alias==_watch_row_aliases[k] and status==_watch_row_status[k]
				and marked==(i==_watch_rows_focus)):
			continue
		_watch_row_cars[k] = i
		_watch_row_drivers[k] = driver_id
		_watch_row_aliases[k] = alias
		_watch_row_status[k] = status
		_watch_rows[k] = _format_watch_row(k+1,marked,driver_name(i),status)
		changed = true
	_watch_rows_focus = watch_car
	if changed: _watch_rows_text = "\n".join(_watch_rows)
	return _watch_rows_text

# Seconds since the lights last went out.
func since_start() -> float:
	return elapsed-control.started_at

func start_banner() -> String:
	if restart_stations.is_empty(): return air_report
	var left := race_laps-control.restart_lap
	return "RED FLAG · standing restart · %d %s to go" % [left,"lap" if left==1 else "laps"]

func refresh_start_lights() -> void:
	var count := 0 if formation else lit_lamps()
	hud.show_start_lights(count,not formation and grid_intro<=0 and (countdown>0 or since_start()<1.0))
	track.set_start_lights(count)

# Watching, the HUD shows the car followed and the running order, the followed car marked.
func refresh_watch_hud() -> void:
	var car := cars[watch_car]
	var order := watched_order()
	var banner := ""
	if countdown>0: banner = start_banner()
	elif since_start()<0.8: banner = "GO"
	elif message_until>elapsed: banner = message
	refresh_start_lights()
	hud.show_gaps(_watch_standings(order))
	hud.update_map(cars,elapsed,watch_car)
	hud.show_side(false,false)
	hud.show_flag("")
	hud.show_penalty(0)
	hud.show_circuit = before_start()
	hud.show_hints("")
	var keys := "pads" if hud.using_pad else "keys"
	var condition := "WATCHING   %s / %s  CHANGE CAR     %s" % [profile.binding_name(keys,"left"),profile.binding_name(keys,"right"),Tyres.SHORT_NAMES[car.compound]]
	if clocks[watch_car].penalty>0: condition += "     PENALTY +%d S" % roundi(clocks[watch_car].penalty)
	var lap := clampi(watched_lap(watch_car),1,race_laps)
	hud.show_energy(car)
	update_lens(car)
	hud.show_race("P%d / %d" % [order.find(watch_car)+1,cars.size()],"LAP %d / %d" % [lap,race_laps],Profile.clock_time(hud_time()),
		driver_name(watch_car).to_upper(),banner,car.speed,car.gear,car.rpm,condition)

# Where the championship would stand if the race ended at the current gaps: the player's place,
# points and lead over the nearest rival (negative when behind), and the same for their team while
# there is a constructors' championship. Empty outside a championship round.
func projected_championship(order: Array[int]) -> Dictionary:
	if not championship or awarded or order.size()!=profile.season_points.size() or order.size()<2: return {}
	var finish := order.duplicate()
	var out := retired_cars()
	if clocks.any(func(c: Timing) -> bool: return c.penalty>0):
		var times := PackedFloat64Array()
		times.resize(order.size())
		var leader := order[0]
		for i in order:
			if out.has(i): times[i] = INF
			elif clocks[i].finished_at>=0: times[i] = clocks[i].total_time()
			else: times[i] = elapsed+clocks[i].penalty+(0.0 if i==leader else absf(radio.signed_gap(i,false,leader)))
		finish.sort_custom(func(a: int,b: int) -> bool: return times[a]<times[b] if times[a]!=times[b] else a<b)
	var points := profile.season_points.duplicate()
	var places := profile.season_places.duplicate(true)
	Profile.add_round_points(points,places,finish,out)
	var table := Profile.rank_drivers(points,places,finish)
	var rank := table.find(0)
	var rival := table[rank-1 if rank>0 else 1]
	var projection := {"place":rank+1,"points":points[0],"lead":points[0]-points[rival],"rival":driver_name(rival)}
	if not profile.has_team_championship(): return projection
	var teams := Profile.rank_teams(profile.season_teams,points,places,finish)
	var team_rank := 0
	while teams[team_rank][0]!=profile.season_teams[0]: team_rank += 1
	var rival_team: Array = teams[team_rank-1 if team_rank>0 else 1]
	projection.team_place = team_rank+1
	projection.team_points = teams[team_rank][1]
	projection.team_lead = teams[team_rank][1]-rival_team[1]
	projection.team_rival = Teams.NAMES[rival_team[0]]
	return projection

# Until just after the start, when the display names the circuit and the driving controls.
func before_start() -> bool:
	return grid_intro>0 or countdown>0 or since_start()<2.0

# Seconds between text refreshes on the HUD while driving, the time left to the next one, and what
# the last one showed. The clock, speed, gear, shift lights and the cars alongside follow every frame.
const HUD_TEXT_TIME := 1.0/15.0
var hud_text_wait := 0.0
var hud_news := 0

var _hud_mode := ""
var _hud_watch := -1
var _hud_flags := 0
var _hud_message := ""
var _hud_control := -1
var _hud_lap := -1
var _hud_penalty := -1.0
var _hud_finished_at := -1.0
var _hud_retired := ""
var _hud_pit_phase := -1

# Whether the HUD text is to be written again this frame: on its interval, throughout the start,
# and at once when something the driver has to act on changes.
func hud_text_due() -> bool:
	var clock := clocks[0]
	var flags := int(finished) | (int(formation)<<1) | (int(cooling_lap)<<2) | (int(manual_start)<<3) \
		| (int(launch_armed)<<4) | (int(message_until>elapsed)<<5) | (int(pit_called[0])<<6) \
		| (int(override_offer>=0.0)<<7) | (int(hud.using_pad)<<8)
	var unchanged: bool = flags==_hud_flags and mode==_hud_mode and watch_car==_hud_watch \
		and message==_hud_message and control.state==_hud_control and clock.lap==_hud_lap \
		and clock.penalty==_hud_penalty and clock.finished_at==_hud_finished_at \
		and clock.retired==_hud_retired and pit_phase[0]==_hud_pit_phase
	if hud_text_wait>0.0 and unchanged and not before_start() and not formation and not manual_start: return false
	_hud_flags = flags
	_hud_mode = mode
	_hud_watch = watch_car
	_hud_message = message
	_hud_control = control.state
	_hud_lap = clock.lap
	_hud_penalty = clock.penalty
	_hud_finished_at = clock.finished_at
	_hud_retired = clock.retired
	_hud_pit_phase = pit_phase[0]
	hud_text_wait = HUD_TEXT_TIME
	return true

# The time on the HUD clock: the lap under way; after the flag the race time, and in a sprint, a
# challenge or while watching the time so far.
func hud_time() -> float:
	if watching(): return maxf(elapsed,0.0)
	var clock := clocks[0]
	if cooling_lap or clock.finished_at>=0: return clock.total_time()
	return elapsed-clock.lap_start if mode in ["race","trial","qualify"] else elapsed

func refresh_hud(render_frame := false) -> void:
	if clocks.is_empty() or not hud.visible: return
	if render_frame and not hud_text_due():
		var shown := cars[watch_car] if watching() else cars[0]
		if not watching():
			var near := side_traffic()
			hud.show_side(near.x==1,near.y==1)
		update_lens(shown)
		hud.show_instruments(Profile.clock_time(hud_time()),shown.speed,shown.gear,shown.rpm)
		return
	if watching():
		refresh_watch_hud()
		return
	var player := cars[0]
	var clock := clocks[0]
	var lap_label := "LAP %d / %d" % [clampi(clock.lap,1,race_laps),race_laps]
	# Frames between physics ticks share the offline order. Explicit refreshes read live changes.
	var cache := render_frame and online_setup.is_empty() and mode=="race"
	if not cache or _player_hud_order.is_empty(): _player_hud_order = ordered_grid()
	var order := _player_hud_order
	var pos_label := "P%d / %d" % [order.find(0)+1,cars.size()]
	if mode=="trial":
		pos_label = "TIME TRIAL"
		lap_label = "OUT LAP" if clock.lap==0 else "LAP %d" % clock.lap
	if mode=="qualify":
		pos_label = "QUALIFYING"
		lap_label = "OUT LAP" if clock.lap==0 else "FLYING LAP"
	if mode=="sprint": lap_label = "SPRINT"
	if mode=="school":
		pos_label = "SCHOOL"
		lap_label = "CHALLENGE %d" % (school_index+1)
	var banner := ""
	if countdown>0: banner = str(challenges[school_index].cue) if mode=="school" else start_banner()
	elif since_start()<0.8: banner = "GO"
	elif message_until>elapsed and not on_flag_card(message): banner = message
	elif mode=="race" and player.burn_per_metre>0.0 and player.fuel<=0.0 and clock.finished_at<0 and clock.retired.is_empty(): banner = "Out of fuel"
	elif player.speed>2 and player.global_transform.basis.z.dot(track.direction(player.s))< -0.5: banner = "Wrong way"
	refresh_start_lights()
	if mode=="race" and elapsed>4.0 and clock.finished_at<0:
		show_live_gaps(order)
	elif (mode=="trial" or mode=="qualify") and not is_nan(delta):
		hud.show_gaps("DELTA    %s%.2f S\nTO BEST LAP" % ["+" if delta>=0 else "-",absf(delta)],hud.BEHIND_RED if delta>0.005 else hud.AHEAD_GREEN)
	else: hud.show_gaps("")
	hud.update_map(cars,elapsed)
	var beside := side_traffic()
	hud.show_side(beside.x==1,beside.y==1)
	var record := ""
	if mode=="trial":
		record = "INVALID LAP" if not clock.valid else "BEST  "+Profile.clock_time(profile.best)
	elif mode=="qualify":
		record = "INVALID LAP" if not clock.valid else ""
	elif mode=="school":
		record = "TARGET  "+Profile.clock_time(challenges[school_index].target)
	elif clock.last_lap>0:
		record = "LAST LAP  "+Profile.clock_time(clock.last_lap)
	hud.show_circuit = before_start()
	# The hints are for the start, and for a car that is stopped or off the track.
	hud.show_hints(control_hints(),before_start() or player.speed<3.0 or clock.off_time>0.5)
	# The weather, then the tyres: front and rear temperatures, marked when outside the window.
	var condition := "RAIN" if wet else ("DRYING" if wetness>0.05 else "")
	var heat := player.axle_temperatures()
	var window: Vector2 = Tyres.WINDOW[player.compound]
	var temperatures := "%d/%d °C" % [roundi(heat.x),roundi(heat.y)]
	var warnings := {}
	if minf(heat.x,heat.y)<window.x-3.0:
		temperatures += " COLD"
		warnings[temperatures] = hud.COLD_BLUE
	elif maxf(heat.x,heat.y)>window.y+3.0:
		temperatures += " HOT"
		warnings[temperatures] = hud.BEHIND_RED
	if mode!="race": condition += ("     " if not condition.is_empty() else "")+"TYRES "+temperatures
	if mode=="race":
		# Tyre life left, as the average of the four tyres.
		var tread := 1.0-(player.wear[0]+player.wear[1]+player.wear[2]+player.wear[3])*0.25
		condition += ("     " if not condition.is_empty() else "")+"%s %d%% %s" % [Tyres.SHORT_NAMES[player.compound],roundi(tread*100.0),temperatures]
		var fuel_left := fuel_warning(player,clock)
		var fuel := "FUEL %.1f KG%s" % [player.fuel,fuel_left]
		if not fuel_left.is_empty(): warnings[fuel] = hud.BEHIND_RED
		condition += "     "+fuel
		if pit_phase[0]==2 and pit_timer[0]<=0.0: condition += "     HOLD · CAR IN PIT LANE"
		elif pit_phase[0]==2: condition += "     FIT %s%s %.1f S" % [Tyres.SHORT_NAMES[next_compound[0]]," + WING" if pit_wing[0] else "",pit_timer[0]]
		elif pit_phase[0]>0: condition += "     PIT LANE 80 KM/H" if track.pit_approach(player.s)>=track.pit_limit_start() else "     PIT ASSIST"
		elif pit_called[0]:
			condition += "     BOX "+Tyres.SHORT_NAMES[next_compound[0]]
			var approach := track.pit_approach(player.s)
			if approach>=-400.0 and approach<=track.pit_taper:
				condition += "    PIT "+("RIGHT" if track.pit_side>0 else "LEFT")
				if approach<0.0: condition += " %d m" % ceili(-approach)
		elif (tread<0.45 or player.needs_repair() or (control.state!=RaceControl.GREEN and tread<0.70) or not tyre_suits(player.compound)) and clock.lap<race_laps: condition += "     %s  PIT" % profile.binding_name("pads" if hud.using_pad else "keys","pit")
	var flag := control.flag_text(player) if mode=="race" or mode=="sprint" else ""
	if clock.out_of_race(): flag = ""
	elif flag.is_empty() and message_until>elapsed and message.begins_with("GREEN FLAG"): flag = message
	if formation or manual_start: flag = ""
	hud.show_flag(flag)
	hud.show_penalty(roundi(clock.penalty) if mode=="race" else 0)
	var damage := player.damage_text()
	if not clock.retired.is_empty(): damage = "RETIRED · "+str(RETIRE_REASONS[clock.retired]).to_upper()
	if not damage.is_empty(): condition += ("     " if not condition.is_empty() else "")+damage
	var offer := override_offer>=0.0
	hud.show_energy(player,offer,profile.binding_name("pads" if hud.using_pad else "keys","override") if offer else "")
	update_lens(player)
	if formation or cooling_lap or manual_start:
		var bindings := "pads" if hud.using_pad else "keys"
		if formation:
			lap_label = "FORMATION"
			banner = "Follow the field   ·   %s  Skip" % profile.binding_name(bindings,"recover")
			condition = "Tyres  %s     Brakes  %d%%" % [temperatures,roundi(player.brake_heat*100)]
		elif cooling_lap:
			lap_label = "COOLDOWN"
			pos_label = "P%d" % frozen_result
			banner = ("Pit assist" if pit_phase[0]==1 else "Pit entry in %d m" % maxi(0,roundi(return_entry-player.s)))+"   ·   %s  Results" % profile.binding_name(bindings,"recover")
		elif manual_start:
			banner = "Hold %s as clutch and rev" % profile.binding_name(bindings,"brake") if not launch_armed else ("Release clutch" if countdown<=0 else "Hold clutch until lights out")
			condition = "Clutch engaged %d%%     %d RPM" % [roundi(player.clutch*100),roundi(player.rpm)]
	hud.show_race(pos_label,lap_label,Profile.clock_time(hud_time()),record,banner,player.speed,player.gear,player.rpm,condition,warnings)

const FLAG_BANNER_PREFIXES: Array[String] = ["RED FLAG","SAFETY CAR","VIRTUAL SAFETY CAR","VSC","YELLOW FLAG"]
# Whether the flag card shows this news from race control, so the banner need not. A driver out of
# the race has no flag card; without a radio the banner gives the reason for a caution.
func on_flag_card(value: String) -> bool:
	if clocks[0].out_of_race(): return false
	if value.begins_with("GREEN FLAG"): return true
	if not has_player_radio() or control.flag_text(cars[0]).is_empty(): return false
	for start in FLAG_BANNER_PREFIXES:
		if value.begins_with(start): return true
	return false

# After the fuel figure on the HUD: " · OUT" once the tank is dry, " · LOW" while the burn so far
# would empty it before the flag, and nothing otherwise or once the car has finished.
func fuel_warning(car: Car, clock) -> String:
	if car.burn_per_metre<=0.0 or clock.finished_at>=0 or not clock.retired.is_empty(): return ""
	if car.fuel<=0.0: return " · OUT"
	var driven: float = car.s-Track.LINE
	if driven<FUEL_WARN_AFTER: return ""
	var left: float = Track.LINE+race_laps*track.length_m-car.s
	return " · LOW" if car.fuel_used/driven*left>car.fuel else ""

# A hit on the player's car at least this hard, in metres a second, is kept to watch again.
const HEAVY_HIT := 12.0
# Back to the page a replay was watched from once it ends. The replay leaves the game paused or
# running as it was, so after the finish the rivals race on to the line while it plays.
var replay_page := "pause"
var replay_focus := ""
var replay_scroll := 0
var replay_hud := true
func replay_finished() -> void:
	hud.visible = replay_hud
	if get_tree().paused:
		if replay_page=="results" and results_backdrop!=null:
			freeze_world(false)
			pause_shot.texture = results_backdrop
			pause_layer.visible = true
			menu.backdrop.color = PODIUM_TINT
		else:
			freeze_world()
	menu.focus_key = replay_focus
	menu.show_page(replay_page,replay_scroll)

# Screen edges: a light vignette that closes in above about 150 km/h, mist at the edges while it
# rains, and drops on the lens in the nose view. The middle of the view stays clear.
func update_lens(car: Car) -> void:
	var rush := smoothstep(42.0,86.0,car.speed)
	var rain_amount := smoothstep(0.0,1.0,sky_wetness)
	var nose := int(profile.options.camera)!=DrivingView.Mount.CHASE
	var spray := 0.0
	if wetness>0.04:
		var from_world := car.global_transform.affine_inverse()
		for i in range(cars.size()):
			var other := cars[i]
			if other==car or not other.visible or other.speed<10: continue
			var offset := from_world*other.global_position
			if offset.z<=0 or offset.z>45 or absf(offset.y)>4: continue
			var water := other.wetness if is_remote(i) else (other.wheel_water[2]+other.wheel_water[3])*0.5
			var drift := other.wind.dot(car.global_basis.x)*offset.z/maxf(15,other.speed)
			var wake := water*smoothstep(10,42,other.speed)*(1.0-smoothstep(3.0,45.0,offset.z))
			spray = maxf(spray,wake*(1.0-smoothstep(1.0,3.0+0.06*offset.z,absf(offset.x+drift))))
	var airflow := smoothstep(0.0,78.0,car.speed-car.wind.dot(car.global_basis.z)) if nose else -1.0
	hud.show_lens(rush,spray if nose else maxf(0.78*spray,rain_amount*smoothstep(8.0,30.0,car.speed)),minf(1.0,0.68*rain_amount+spray) if nose else 0.0,spray,airflow)
