extends RigidBody3D

# A raycast car: each wheel has its own spring and damper, and a tyre whose grip
# rises to a peak and then falls gently as it slides. Braking or accelerating while
# cornering shares one grip limit. Car space: +Z is forward, +X is the car's left.
const Evolution := preload("res://src/tracks/track_evolution.gd")
const Tyres := preload("res://src/car/tyres.gd")
const Body := preload("res://src/car/car_body.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
const PowerUnit := preload("res://src/car/power_unit.gd")
const MASS_KG := 675.0
const WHEEL_RADIUS := 0.353
# Width of the front and rear tyres in metres.
const TYRE_WIDTH := [0.28,0.375]
const WHEELBASE := 3.40
const GRAVITY := 9.81
# Suspension mounts: front left, front right, rear left, rear right.
const MOUNTS: Array[Vector3] = [Vector3(0.81,0.503,1.68),Vector3(-0.81,0.503,1.68),Vector3(0.7625,0.503,-1.72),Vector3(-0.7625,0.503,-1.72)]
# Suspension in metres, newtons per metre and newton-seconds per metre.
const SPRING_LENGTH := 0.18
const FRONT_SPRING := 58000.0
const REAR_SPRING := 64000.0
const BUMP_DAMPING := 3200.0
const REBOUND_DAMPING := 4200.0
# Anti-roll bars resist a left-right travel difference, in newtons per metre.
const FRONT_ANTI_ROLL := 22000.0
const REAR_ANTI_ROLL := 12000.0
const BUMP_STOP_LENGTH := 0.04
const BUMP_STOP_RATE := 250000.0
# Tyres. Peak grip is GRIP Ãƒâ€” load; it falls slightly as load rises.
const GRIP := 1.95
const REAR_GRIP_BIAS := 1.12
const LOAD_SENSITIVITY := 0.10
const NOMINAL_LOAD := 1700.0
const PEAK_SLIP_RATIO := 0.10
const PEAK_SLIP_ANGLE := 0.12
const INV_TAN_PEAK_SLIP_ANGLE := 1.0/tan(PEAK_SLIP_ANGLE)
const SLIDING_GRIP := 0.80
const ROLLING_RESISTANCE := 0.015
const SLIP_REFERENCE_SPEED := 3.0
const WHEEL_INERTIA := 1.2
const SUBSTEPS := 4
# Engine and gearbox. Ratios are engine turns per wheel turn.
const GEAR_RATIOS: Array[float] = [14.016,11.317,9.084,7.309,5.887,4.745]
const ENGINE_INERTIA := 0.08
const IDLE_RPM := 3000.0
const UPSHIFT_RPM := 9300.0
const DOWNSHIFT_RPM := 5800.0
const LIMITER_RPM := 9800.0
# Engine speed in rpm against torque in newton-metres at full throttle.
const TORQUE_CURVE: Array[Vector2] = [Vector2(3000,270),Vector2(5000,350),Vector2(7000,390),Vector2(8500,385),Vector2(9500,340),Vector2(9800,0)]
const DRIVELINE_EFFICIENCY := 0.92
# The rear differential locks far harder at low speed (in full up to 4 m/s, back to normal by 9):
# a twisted, steep hairpin can lift one rear wheel, and the loaded one must still pull the car away.
const DIFF_LOCKING := 45.0
const DIFF_LOCKING_SLOW := 600.0
const SHIFT_TIME := 0.06
# The upshift's torque cut lets the rear wheels lose their slip and slow down, which looks like the
# car slowing. The hybrid's flat-out downshift waits this long after an upshift, so it does not
# change straight back down.
const KICKDOWN_WAIT := 0.4
# Hybrid power unit (power_unit.gd), while it is being built: off by default, so the race, the
# rivals and their speed plans still use the engine-only car. With it on, TORQUE_CURVE is scaled
# down to the hybrid's engine power and the MGU-K adds its torque at the crankshaft. Until the
# deployment maps exist, the MGU-K deploys whenever the throttle is above DEPLOY_THROTTLE, and
# during a gear change it fills SHIFT_FILL of the torque gap the shift leaves.
const DEPLOY_THROTTLE := 0.9
const SHIFT_FILL := 0.6
# Harvest, until the deployment maps exist. From REGEN_PEDAL of brake pedal the MGU-K takes the
# rear axle's share of the braking and the friction brakes make up the rest, following the regen
# BRAKE_BY_WIRE_LAG seconds late. Between OVERLOAD_THROTTLE and DEPLOY_THROTTLE the engine runs
# at full load and the MGU-K stores the surplus. Flat out, the circuit's deployment map (track.gd
# build_ers_maps, passed in by the race as map_value, map_price and map_target) says whether the
# MGU-K deploys or harvests clip_power() watts (super-clipping); with no map it always deploys.
const REGEN_PEDAL := 0.05
const BRAKE_BY_WIRE_LAG := 0.03
const OVERLOAD_THROTTLE := 0.05
const CLIP_POWER := 130000.0
const CLIP_FAST_SECONDS := 4.0
const CLIP_MIN_SPEED := 100.0/3.6
var boost_power := INF
# How hard the car follows its mode's planned store along the lap: each tenth of the window
# below the plan raises the price by a factor of e^(ERS_FOLLOW/10), so it deploys less and clips
# more until it is back on plan, and the other way round above it.
const ERS_FOLLOW := 8.0
# A store that stays off the plan (the car slower or faster than planned, on worn tyres say) also
# moves the price by ERS_SETTLE a second per window's worth of error, up to e^ERS_SETTLE_MOST either
# way, until it is back on plan, so no error is left over from lap to lap.
const ERS_SETTLE := 0.5
const ERS_SETTLE_MOST := 3.0
# Energy stored, by where it came from, as harvested reports it.
enum { HARVEST_BRAKING, HARVEST_OVERRUN, HARVEST_PART, HARVEST_CLIP }
# Active aerodynamics (2026), while it is being built: off by default. In Straight Mode the front
# and rear wing flaps open for STRAIGHT_DRAG of the air drag and STRAIGHT_DOWNFORCE of the
# downforce of Corner Mode, the car's usual aero for its setup. The flaps take FLAP_TIME seconds
# to move. They open only in an active aero zone (track.gd), and close at once on the brake
# pedal, steering past FLAP_CLOSE_STEER radians, a lift below FLAP_CLOSE_THROTTLE, or a wing
# damaged to FLAP_WING_DAMAGE or more. Straight Mode has 55% less drag than today's car, the real
# 2026 figure against 2025.
const STRAIGHT_DRAG := 0.45
const STRAIGHT_DOWNFORCE := 0.55
const FLAP_TIME := 0.3
# The 2026 chassis, fitted with the hybrid. The engine-only car is a scaled-down car (347 kW,
# about 248 km/h); the hybrid runs at real 2026 speed:
# - the real minimum mass, HYBRID_MASS_KG with the driver (CHASSIS_MASS of this car's);
# - CHASSIS_DOWNFORCE times this car's downforce in Corner Mode, set so its laps match the real
#   2026 average lap speeds (Monza 253.6 km/h to Monaco 163.0 km/h at pole);
# - gears HYBRID_GEARING as long, so sixth reaches 355 km/h at the limiter, where the MGU-K's
#   deployment ends;
# - HYBRID_BRAKE times the brake torque, so the brakes can use the grip the downforce gives;
# - super-clipping at up to the circuit's map_clip (350 kW, the real limit) for the first
#   map_clip_seconds a lap (CLIP_FAST_SECONDS unless the circuit sets its own), then at
#   CLIP_POWER wherever the maps say.
# The narrower 2026 tyres keep today's grip, as Pirelli designed them to lose very little.
const HYBRID_MASS_KG := 768.0
const CHASSIS_MASS := HYBRID_MASS_KG/MASS_KG
const CHASSIS_DOWNFORCE := 2.3
const HYBRID_GEARING := 74.0/(355.0/3.6)
const HYBRID_BRAKE := 2.2
# The planning car's grip from the hybrid's downforce, as a share of what the downforce per unit
# of weight would give: the tyres return less grip for the extra load (.tools/hybrid_limits.gd
# measures it against the car).
const PLAN_AERO_GRIP := 0.81
# Traction control lets the rear wheels slip to TRACTION_SLIP of the tyres' peak slip ratio. The
# 2026 hybrid's 750 kW also slides the rears past their grip on the throttle mid-corner with little
# wheel spin, so its traction control trims torque too once their combined slide passes
# HYBRID_TRACTION_SLIDE of the peak, by TRACTION_SLIDE_GAIN per unit beyond it.
const TRACTION_SLIP := 1.1
const HYBRID_TRACTION_SLIDE := 0.9
const TRACTION_SLIDE_GAIN := 4.0
# The 2026 tyres are built for the 2026 car's loads: they heat by the load over this many times
# the nominal load, which gives the hybrid the engine-only car's wear and temperatures at Monza
# (.tools/drive_probe.gd).
const HYBRID_TYRE_LOAD := 2.2
var dry_mass := MASS_KG
var chassis_downforce := 1.0
var gearing_scale := 1.0
var brake_torque := BRAKE_TORQUE
var tyre_load := NOMINAL_LOAD
var traction_slide := INF
const FLAP_CLOSE_STEER := 0.04
const FLAP_CLOSE_THROTTLE := 0.5
const FLAP_WING_DAMAGE := 0.35
# Stability aid: brake torque in newton-metres per rad/s of excess yaw rate, and its cap.
const STABILITY_GAIN := 2500.0
const STABILITY_BRAKE := 1600.0
# Steering aid: full lock asks the front tyres for this share of their peak slip angle.
const STEER_PEAK := 1.0
# Computer drivers turn the wheels by the aim point's bearing over this many radians, as a
# share of their aim lock (aim_turn).
const AIM_BEARING := 0.38
# Brakes: total torque in newton-metres at full pedal.
const BRAKE_TORQUE := 5400.0
const BRAKE_FRONT_SHARE := 0.60
# Air: drag force = velocity Ãƒâ€” (DRAG_LINEAR + DRAG_SQUARE Ãƒâ€” speed); downforce = DOWNFORCE Ãƒâ€” speedÃ‚Â².
const DRAG_LINEAR := 3.5
const DRAG_SQUARE := 0.835
const DOWNFORCE := 1.5
const DOWNFORCE_FRONT_SHARE := 0.40
# Ride height: the aero is set up for the ride heights the car settles at on a straight at
# each speed. Riding lower makes more downforce and higher less, RIDE_GAIN per metre of the
# average difference; the nose dropping below the tail moves the balance forward,
# PITCH_SHIFT of the total per metre. Both are capped.
const RIDE_GAIN := 3.0
const RIDE_LIMIT := 0.10
const PITCH_SHIFT := 2.0
const PITCH_LIMIT := 0.06
# Share of the car's weight on the front axle, from the centre of mass between the axles.
const FRONT_WEIGHT := 1.18/2.58
# Height of the centre of mass above the road in metres: the car's origin sits about at road
# level at rest. Distance between the left and right tyre contacts in metres, front and rear.
const COM_HEIGHT := 0.20
const TRACK_WIDTH := [1.62,1.525]
# Share of the sideways load transfer each axle carries (front, rear): its springs' and anti-roll
# bar's resistance to a left-right travel difference, over both axles'.
const ROLL_SHARE := [(FRONT_SPRING*0.5+FRONT_ANTI_ROLL)/(FRONT_SPRING*0.5+FRONT_ANTI_ROLL+REAR_SPRING*0.5+REAR_ANTI_ROLL),(REAR_SPRING*0.5+REAR_ANTI_ROLL)/(FRONT_SPRING*0.5+FRONT_ANTI_ROLL+REAR_SPRING*0.5+REAR_ANTI_ROLL)]
# Slipstream and dirty air behind another car: up to TOW_DRAG less air drag, fading to none
# TOW_RANGE metres behind, and up to WAKE_DOWNFORCE less downforce, fading by WAKE_RANGE.
# Both are full up to AIR_NEAR metres behind and within AIR_WIDTH metres to the side, and
# gone beyond AIR_EDGE to the side.
const TOW_DRAG := 0.30
const TOW_RANGE := 150.0
const WAKE_DOWNFORCE := 0.25
const WAKE_RANGE := 25.0
const AIR_NEAR := 5.0
const AIR_WIDTH := 1.2
const AIR_EDGE := 2.6
# The front wing sits lowest in the wake, so it loses more than the floor: the front share of
# the downforce moves rearward by WAKE_BALANCE times the wake. At full wake the front loses
# about 44% and the rear about 12%, and the car understeers.
const WAKE_BALANCE := 0.4
# Surfaces by distance from the centreline in metres.
const DEFAULT_HALF_WIDTH := 8.5
const CURB_WIDTH := 1.05
var road_half_width := DEFAULT_HALF_WIDTH
const RoadProfile := preload("res://src/tracks/road_profile.gd")
var road_profile: RoadProfile
const Boundary := preload("res://src/tracks/track_boundaries.gd")
var boundaries: Boundary
var kerb_kind := PackedByteArray([0,0,0,0])
var on_paint := PackedByteArray([0,0,0,0])
var kerb_roughness := PackedFloat32Array([0,0,0,0])
var deep_gravel := [false,false,false,false]
var riding_ridge := [false,false,false,false]
const CURB_GRIP := 0.95
const GRASS_GRIP := 0.62
const GRASS_DRAG := 0.18
# A gravel trap: loose stones give little grip and drag hard at the wheels, so a car slows
# quickly in it and, once nearly stopped, has too little grip to drive out.
const GRAVEL_GRIP := 0.50
const GRAVEL_DRAG := 0.60
const SURFACE_GRIP: Array[float] = [1.0,CURB_GRIP,GRASS_GRIP,GRAVEL_GRIP]
# Wheel surfaces, as wheel_surface reports them.
enum { ROAD, CURB, GRASS, GRAVEL }
# A fully worn tyre has this much less grip than a new one, before the cliff.
const WEAR_GRIP_LOSS := 0.14
# Past this much wear the tyre falls off a cliff: up to CLIFF_GRIP_LOSS more grip is lost by
# the time it is fully worn.
const CLIFF_WEAR := Tyres.CLIFF
const CLIFF_GRIP_LOSS := 0.14
# Share of dry grip on a soaked road, on full wet tyres: the grip the rain speed plans assume.
const WET_GRIP := 0.72
# Tyre temperature in Ã‚Â°C: heat from the tyre flexing at speed and from sliding under load,
# lost toward the road's temperature faster at speed and much faster on a wet road. Tuned from
# the rivals' measured tyre work so a soft tyre on a normal lap settles around 85 to 105 Ã‚Â°C,
# the rears a little hotter than the fronts.
const TYRE_ROLL_HEAT := 0.036
const TYRE_SLIDE_HEAT := 0.062
const TYRE_COOLING := 0.012
const TYRE_COOLING_SPEED := 30.0
const WATER_COOLING := 2.5
# A wheel this far or more from the rubbered line sees the road's full water; on the line the
# drying line's water.
const LINE_DRY_NEAR := 1.5
const LINE_DRY_FAR := 4.0
# Damage. A hit is measured as the car's sideways and lengthways velocity change from a contact
# with another car or a barrier, after the car's own tyre, spring and air forces are taken out,
# summed over HIT_TICKS physics ticks so a hit the solver spreads over two ticks counts once.
# Each part runs from 0 (intact) to 1 (destroyed): a part takes (change - start) / span of
# the change above its start, in m/s. The values are game tuning loosely based on real
# open-wheel cars.
const BARRIER_GROUP := &"barrier"
const HIT_TICKS := 3
const FRONT_WING_HIT := Vector2(1.5,6.0)
const REAR_WING_HIT := Vector2(3.0,8.0)
const NOSE_SUSPENSION_HIT := Vector2(7.0,9.0)
const TAIL_SUSPENSION_HIT := Vector2(8.0,9.0)
const WHEEL_HIT := Vector2(2.5,7.0)
const ENDPLATE_HIT := Vector2(2.0,14.0)
const FLOOR_HIT := Vector2(2.5,10.0)
const COOLING_HIT := Vector2(3.0,8.0)
# A velocity change of this many m/s (about 80 km/h) breaks the car.
const ACCIDENT_HIT := 22.0
# Wheel-to-wheel contact can cut a tyre: the chance per hit grows by 1 for every
# PUNCTURE_SPAN m/s above the start; barriers need a harder hit.
const PUNCTURE_CAR_START := 2.5
const PUNCTURE_BARRIER_START := 4.0
const PUNCTURE_SPAN := 10.0
# What a destroyed part costs: shares of the front and rear downforce, of all the downforce
# (floor), of air drag, of a wheel's grip (suspension) and of engine torque (cooling).
const FRONT_WING_DOWNFORCE := 0.55
const REAR_WING_DOWNFORCE := 0.45
const FLOOR_DOWNFORCE := 0.15
const FRONT_WING_DRAG := 0.03
const REAR_WING_DRAG := 0.12
const SUSPENSION_GRIP := 0.30
const COOLING_TORQUE := 0.10
# A bent suspension arm turns its wheel outward by up to TOE radians, so the car pulls.
const TOE := 0.04
# A flat tyre keeps PUNCTURE_GRIP of its grip, drags PUNCTURE_DRAG Ãƒâ€” its load, and above
# PUNCTURE_FLOOR_SPEED m/s its flailing rubber breaks the floor at PUNCTURE_FLOOR per metre.
const PUNCTURE_GRIP := 0.30
const PUNCTURE_DRAG := 0.06
const PUNCTURE_FLOOR_SPEED := 25.0
const PUNCTURE_FLOOR := 0.00015
# Cooling damage above COOLING_SAFE overheats the engine: at full throttle heat rises by the
# excess per ENGINE_LIFE_M metres, and the engine fails at 1. The hot air behind another car
# counts as WAKE_HEAT times the wake of extra damage, at most 0.15, so an intact car never
# overheats in traffic. Off the throttle the air through the radiators takes ENGINE_COOLS.x of
# heat out over the same distance, less ENGINE_COOLS.y times the damage: lifting can bring an
# engine with moderate damage to the finish and only delays the failure of one whose cooling is
# destroyed.
const COOLING_SAFE := 0.35
const ENGINE_LIFE_M := 4000.0
const WAKE_HEAT := 0.6
const ENGINE_COOLS := Vector2(0.5,0.4)
# The hybrid's energy store and MGU-K sit in the floor beside the driver: side hits damage them
# (ERS_HIT), and an engine past ERS_HEAT overheats them too. At ERS_LIMP the system shuts down
# and the car runs on its engine alone; at 1, rarely reached short of a hit that breaks the car,
# it is destroyed and the car retires.
const ERS_HIT := Vector2(6.0,12.0)
const ERS_HEAT := 0.6
const ERS_LIMP := 0.5
# A wing at or past this damage has broken off.
const WING_LOST := 0.8

var s := 0.0
var lane := 0.0
var home_lane := 0.0
var pace := 1.0
var speed := 0.0
var gear := 1
var rpm := IDLE_RPM
var wheel_angle := 0.0
var gas := 0.0
var front_scrub := 0.0
var slipped := 0.0
# The slide of the wheels on tarmac or a kerb, which is all that can squeal.
var squeal := 0.0
var body_slip := 0.0
var aids := {"steering":true,"traction":true,"abs":true,"stability":true}
var spin := PackedFloat32Array([0,0,0,0])
var spring := PackedFloat32Array([SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH])
var slip_ratios := PackedFloat32Array([0,0,0,0])
var loads := PackedFloat32Array([0,0,0,0])
var turned := PackedFloat32Array([0,0,0,0])
# Scratch values used by drive(). Each tick resets or writes all four wheels.
const WheelLayout := preload("res://native/wheel_layout.gd")
const S := WheelLayout.Suspension
const T := WheelLayout.Tyre
const WR := WheelLayout.WheelRays
const Corner := WheelLayout.Corner
var _corner := PackedFloat64Array()
var _corner_slot := [null]
var _has_corner_slot := false
var _has_aim_corner_slot := false
var _aim_error := 0.0
var _paired_limits := false
var native_wheels := WheelLayout.available()
var _suspension := PackedFloat64Array()
var _tyres := PackedFloat64Array()
var _drive_slot := [null]
var _has_drive_slot := native_wheels and ClassDB.class_has_method(&"FormulaWheels",&"drive_slot")
var _has_force_slot := native_wheels and ClassDB.class_has_method(&"FormulaWheels",&"force_slot")
var _has_contact_slot := _has_force_slot and ClassDB.class_has_method(&"FormulaWheels",&"contact_slot")
var _has_dry_slot := _has_contact_slot and ClassDB.class_has_method(&"FormulaWheels",&"dry_contact_slot")
var _has_aero_slot := _has_dry_slot and ClassDB.class_has_method(&"FormulaWheels",&"dry_aero_slot")
var _cached_tyre_compound := -1
var _cached_wear_rate := -1.0
var _cached_tyre_load := -1.0
var _cached_ice_scale := -1.0
var _cached_slide_limit := -1.0
var _cached_mass := -1.0
var _cached_df_scale := -1.0
var _cached_density := -1.0
var _cached_drag_scale := -1.0
var _cached_corner_mass := -1.0
var _cached_dry_rows := -1
var _cached_dry_width := -1
var _cached_dry_rpm := -1.0
var _cached_dt := -1.0
var _cached_road_c := NAN
var _cached_abs_factor := -1.0
var _cached_cooling_keep := -1.0
var _cached_heat_keep := -1.0
var _cached_clutch := -1.0
var _cached_traction := -1
var _cached_brake_eff := -1.0
var _cached_use_ers := -1
var _cached_ratio := -1.0
var _cached_rear_inertia := -1.0
var _was_fast_dry := false
var _parts_batched := false
var _corrective_brakes := PackedFloat32Array([0,0,0,0])
var _spring_lengths := PackedFloat32Array([SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH,SPRING_LENGTH])
var _long_speed := PackedFloat32Array([0,0,0,0])
var _side_speed := PackedFloat32Array([0,0,0,0])
var _axis_forward := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var _axis_left := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
# Keep the substep inputs at the precision of the original scalar calculations.
var _reference_speed := PackedFloat64Array([0,0,0,0])
var _tread_water := PackedFloat64Array([0,0,0,0])
var _tread_factor := PackedFloat64Array([0,0,0,0])
var _lateral_slip := PackedFloat64Array([0,0,0,0])
var _effective_inertia := PackedFloat64Array([0,0,0,0])
var _peak_grip := PackedFloat32Array([0,0,0,0])
var _rolling_torque := PackedFloat64Array([0,0,0,0])
var _rolling_resistance := PackedFloat32Array([0,0,0,0])
var aim_ready := false
var _aim_grip := Vector2.ZERO
var _aim_down := Vector2.ZERO
var _aim_lean := 0.0
var _aim_drag := 0.0
var wishbones: Array[MeshInstance3D] = []
var _wishbone_height := PackedFloat32Array([NAN,NAN])
var wheel_nodes: Array[Node3D] = []
var spin_nodes: Array[Node3D] = []
var shift_timer := 0.0
# Seconds since the last upshift.
var since_upshift := KICKDOWN_WAIT
var traction_cut := 1.0
# The hybrid power unit, or null for the engine-only car; the engine's share of its own torque
# curve; and this tick's average engine and MGU-K power at the crankshaft in watts (MGU-K
# positive deploying, negative harvesting).
var power_unit: PowerUnit = null
var ice_scale := 1.0
var ice_power := 0.0
var ers_power := 0.0
static var peak_engine_power := 0.0
# Harvest bookkeeping: joules stored from each source (HARVEST_BRAKING and so on) and joules
# deployed at the crankshaft since the hybrid was fitted; the rear braking torque the friction
# brakes are leaving to the MGU-K; and this tick's share of the pedal's braking the MGU-K did.
var harvested := PackedFloat64Array([0,0,0,0])
var deployed_total := 0.0
var regen_brake := 0.0
var regen_share := 0.0
# The deployment map where the car is: the value of a joule here (below zero: no map), the
# mode's price here, the energy the store should hold here, and whether this is a Qualifying
# lap's run to the line (spend everything, harvest nothing at part throttle). Set by the race.
var map_value := -1.0
var map_price := 0.0
var map_target := 0.0
# The circuit's hard super-clipping power in watts (energy_plan.gd).
var map_clip := CLIP_POWER
var map_clip_seconds := CLIP_FAST_SECONDS
# Whether the car is on the circuit's main straight, where it follows the map without correcting
# for the store, so the energy planned for the top speed there is spent.
var map_main := false
# The store in joules the car keeps here for the main straight (track.gd ers_reserve).
var map_reserve := 0.0
var ers_dump := false
# The settled part of the price correction (see ERS_SETTLE), as a power of e.
var ers_settle := 0.0
# Active aero: whether the car has it, whether it is in a zone (the race sets this each tick),
# whether the assist opens the flaps by itself in a zone or waits for the driver's request, and
# the flap position from 0 (Corner Mode) to 1 (Straight Mode).
var active_aero := false
var aero_zone := false
var aero_assist := true
var aero_request := false
var flap := 0.0
# Engine loops share firing pitch and follow the power delivered to the wheels.
var engine_low_voice := AudioStreamPlayer3D.new()
var engine_voice := AudioStreamPlayer3D.new()
var engine_off_voice := AudioStreamPlayer3D.new()
var shift_voice := AudioStreamPlayer3D.new()
var pop_voice := AudioStreamPlayer3D.new()
var tire_voice := AudioStreamPlayer3D.new()
var impact_voice := AudioStreamPlayer3D.new()
var exhaust_voice := AudioStreamPlayer3D.new()
var curb_voice := AudioStreamPlayer3D.new()
var turbo_voice := AudioStreamPlayer3D.new()
var spool := 0.0
# The hybrid's MGU-K whine, which follows the motor's power, and how much of this tick the car
# super-clipped (the engine note drops while it does). ers_source is the MGU-K's harvest source
# at the last substep (HARVEST_BRAKING and so on), -1 when it deployed or did nothing.
var mgu_voice := AudioStreamPlayer3D.new()
var mgu_mix := 0.0
var clip_mix := 0.0
var ers_source := -1
var load_mix := 0.0
var settled_throttle := 0.0
var heard_shifts := 0
var held_gas := 0.0
var shift_sounds := 0
var pop_sounds := 0
var engine_gain := 0.8
var effects_gain := 0.8
var delivered_load := 0.0
var player_audio := false
const TUNNEL_BUS := &"TunnelEngine"
var tunnel_active := false
var audio_culled := false
var wheel_ray := PhysicsRayQueryParameters3D.new()
var car_contacts := 0
const DAMAGE_CORNERS: Array[String] = ["FL","FR","RL","RR"]
var _aim_standing_water := false
var _last_steer_visual := NAN
var _last_wheel_angle := NAN
var has_last_velocity := false
# The chassis collision box in metres: width, height, length. The nose reaches further from the
# car's origin than the tail, so the box is centred BODY_AHEAD metres in front of it.
const BODY_SIZE := Vector3(1.90,0.42,5.2)
const BODY_AHEAD := 0.205
signal touched(other: Node)
# Any contact, with the closing speed in m/s; the race throws sparks from the harder ones.
signal struck(other: Node, closing: float)
# A wing broke off at this point; the race throws its pieces.
signal part_lost(at: Vector3)
const Steering := preload("res://src/car/steering.gd")
var steering := Steering.build()
var shell := MeshInstance3D.new()
var paint_material := StandardMaterial3D.new()
# Read by the effects: each wheel's ground contact, combined slip (1 is peak grip) and
# surface (0 road, 1 curb, 2 grass), the latest impact strength from 0 to 1, and gear shifts.
var wheel_grounded := [false,false,false,false]
var contact_station := PackedFloat64Array([0,0,0,0])
var wheel_contact := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var wheel_normal := PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP,Vector3.UP])
var wheel_slide := PackedFloat32Array([0,0,0,0])
var wheel_surface := PackedInt32Array([0,0,0,0])
var impact := 0.0
# Race condition: fuel in kilograms adds to the mass; tyre wear runs from 0 (new) to 1.
var fuel := 0.0
var burn_per_metre := 0.0
# Fuel burnt since the car was last prepared, in kilograms.
var fuel_used := 0.0
var wear := PackedFloat32Array([0,0,0,0])
var compound := Tyres.SOFT
# All four wheels share one finish. Replay cars keep their own heat and compound.
class WheelFinish extends ShaderMaterial:
	var stripe: Color:
		set(value):
			if stripe==value: return
			stripe = value
			set_shader_parameter("stripe",value)
	var glow := 0.0:
		set(value):
			if glow==value: return
			glow = value
			set_shader_parameter("glow",value)

	func _init() -> void:
		shader = preload("res://src/car/wheel_finish.gdshader")

var wheel_finish := WheelFinish.new()
var wear_per_metre := 0.0
# Paved width from the centreline out on the pit lane's side beside this car, in metres: the pit
# lane and its approaches drive like road. 0 where there is only the road.
var paved_pit_side := 0.0
# Whether the car is where the pit lane follows its own path, away from the road's side; its lane
# and station are then measured along that path.
var on_pit_route := false
# The track's pit lane side: 1 on the right, -1 on the left.
var pit_side := 1.0
# Grip share this car's tyres have on the road's water at its racing line, before temperature
# and wear: 1 for softs on a dry road, WET_GRIP for full wets in standing water.
var weather_grip := 1.0
# The grip the speed plans were made for: 1, or WET_GRIP when the session started in rain.
var plan_grip := 1.0
# The race sets these each tick: water on the road (0 dry to 1 standing water) away from the
# rubbered line and on it, where the line lies (lane, metres), and the road temperature.
var wetness := 0.0
var line_wetness := 0.0
var line_lane := 0.0
var road_c := 30.0
# Each tyre's temperature in Ã‚Â°C, and the water each wheel ran in on the last tick.
var tyre_temp := PackedFloat32Array([70,70,70,70])
var surface_map: Evolution
var surface_grip := PackedFloat32Array([1,1,1,1])
var last_surface_s := PackedFloat64Array([INF,INF,INF,INF])
var wheel_water := PackedFloat32Array([0,0,0,0])
# Share of sea-level air density at the circuit; downforce and air drag scale with it.
var air_density := 1.0
# Wind in m/s, pointing the way the air moves. Drag and downforce follow the car's speed
# through the air.
var wind := Vector3.ZERO
# The race sets these each tick: the road's level direction to the driver's right (zero off a
# circuit, where the car's own right is used), whether a curb lines the road beside the car,
# and the share of drag (tow) and downforce (wake) lost to a car ahead.
var road_right := Vector3.ZERO
var curb_beside := true
var curb_at_contact := Callable()
# The side (-1 left, 1 right, 0 none) where run-off lies beside the car, and whether that
# run-off is paved; unpaved run-off is a gravel trap. The race sets them each tick.
var runoff_side := 0.0
var runoff_paved := false
var tow := 0.0
var wake := 0.0
# For telemetry: the brake pedal, the acceleration along and across the car in m/sÃ‚Â², and the
# aero's current front share and total relative to the design ride height.
var brake_pedal := 0.0
var long_accel := 0.0
var lateral_accel := 0.0
var last_velocity := Vector3.ZERO
var aero_front := DOWNFORCE_FRONT_SHARE
var aero_scale := 1.0
# The setup (car_setup.gd) and what it scales: downforce and air drag as shares of the base
# car's, every gear ratio, and the front share of the brake torque.
var car_setup := CarSetup.base()
var downforce_scale := 1.0
var drag_scale := 1.0
var gear_scale := 1.0
var brake_front := BRAKE_FRONT_SHARE
var shifts := 0
var last_shift_up := true
var rain_flash := 0.0
# Brake heat from 0 (cold) to 1: it builds with braking power and cools over a few seconds, and
# above GLOW_HEAT the discs glow orange.
# Zero transmits no torque. The driver can hold intermediate engagement on a pedal.
var clutch := 1.0
var launch_rpm := 0.0
var brake_wear := 0.0
var brake_warning := 0
var brake_heat := 0.0
# Per-tyre severity from 0 to 1. Only loose debris rolls off on asphalt.
var flat_spot := PackedFloat32Array([0,0,0,0])
var debris := PackedFloat32Array([0,0,0,0])
# The part of the debris that is gravel, which rattles; grass and mud do not.
var stones := PackedFloat32Array([0,0,0,0])
# Peak suspension compression speed mapped to a short pulse for camera and controller.
var bump := 0.0
# How fast the bodywork is dragging along a barrier or another car, 0 to 1.
var rub := 0.0
# When the floor last struck the road, in Time.get_ticks_msec(); the race's effects set it.
var floor_struck_ms := -10000
# The kerb sound's level and pitch, kept for the replay.
var kerb_level := 0.0
var kerb_pitch := 1.0
# Falls to 0 as a failed engine runs down.
var engine_life := 1.0
var flat_strength := 0.0
var flat_hz := 0.0
var grit := 0.0
const HEAT_RATE := 0.012
const COOLING := 0.7
const GLOW_HEAT := 0.35
var rear_lamp: MeshInstance3D
# A short blue and orange flame at the tailpipe when the exhaust pops on a sharp lift. One
# mesh and material serve every car; the flash is hidden between pops.
static var flash_mesh: QuadMesh
var exhaust_flash := MeshInstance3D.new()
var flash_left := -1.0
const FLASH_TIME := 0.11
const FLASH_AT := Vector3(0,0.60,-2.42)
static var _shared_lamp_on: StandardMaterial3D
static var _shared_lamp_off: StandardMaterial3D
static var _shared_wishbone_carbon: StandardMaterial3D
static var _shared_wishbone_mesh: BoxMesh
var lamp_on: StandardMaterial3D
var lamp_off: StandardMaterial3D
var _was_near_wheels := true
# Damage: each part from 0 (intact) to 1 (destroyed), wheels in MOUNTS order. toe holds each
# wheel's outward turn in radians. engine_heat runs to 1, when the engine fails. retired names
# what stopped the car ("accident", "suspension" or "engine"); it is empty while it runs.
var front_wing := 0.0
var rear_wing := 0.0
var floor_damage := 0.0
var cooling := 0.0
var ers_fault := 0.0
var engine_heat := 0.0
var suspension := PackedFloat32Array([0,0,0,0])
var toe := PackedFloat32Array([0,0,0,0])
var punctured := [false,false,false,false]
var retired := ""
var damage_rng := RandomNumberGenerator.new()
# The team whose colours the car wears, and the wheel meshes, which Ultra graphics makes rounder.
var team := 0
# Geometry is immutable per graphics level. Heat and compound stay on each car.
static var wheel_sets := {}
var tyre_mesh: CylinderMesh
var rear_tyre_mesh: CylinderMesh
var hub_mesh: ArrayMesh
var opposite_hub_mesh: ArrayMesh
var front_wing_part := MeshInstance3D.new()
var rear_wing_part := MeshInstance3D.new()
# Beyond FAR_BODY metres the body, wings and tyres are drawn as one mesh. The parts stay for
# FAR_OVERLAP metres more, as each is measured from its own middle, so nothing is missing between.
# Keep moving tyres through the rim and suspension fade (95 m plus 10 m).
const FAR_BODY := 110.0
const FAR_OVERLAP := 4.0
var far_body := MeshInstance3D.new()
var intact_body := MeshInstance3D.new()
var body_shadow := MeshInstance3D.new()
# Hit sensing: the last HIT_TICKS contact velocity changes in m/s, the largest sum already
# turned into damage in this contact, the ticks since the last contact, the velocity change
# this car's own forces cause in one tick, and the latest hit's size and contact point.
var hit_ring := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var hit_slot := 0
var hit_peak := 0.0
var quiet_ticks := 0
var own_change := Vector3.ZERO
var last_hit := 0.0
var last_hit_at := Vector3.ZERO
var hardest_hit := 0.0

func setup(paint: Color, sounds: Dictionary) -> void:
	if native_wheels:
		if ClassDB.class_has_method(&"FormulaWheels",&"corner_pair"):
			_corner = PackedFloat64Array([FRONT_WEIGHT,WHEELBASE,COM_HEIGHT,GRAVITY,DRAG_LINEAR,
				GRIP,REAR_GRIP_BIAS,LOAD_SENSITIVITY,NOMINAL_LOAD,PEAK_SLIP_ANGLE,STEER_PEAK,
				TRACK_WIDTH[0],TRACK_WIDTH[1],ROLL_SHARE[0],ROLL_SHARE[1]])
			assert(_corner.size()==Corner.MASS)
			_has_corner_slot = ClassDB.class_has_method(&"FormulaWheels",&"corner_slot")
			_has_aim_corner_slot = ClassDB.class_has_method(&"FormulaWheels",&"aim_corner_slot")
			_corner.resize(Corner.SIZE if _has_aim_corner_slot else Corner.LEGACY_SIZE)
		_suspension.resize(S.SIZE)
		_suspension[S.RADIUS] = WHEEL_RADIUS
		_suspension[S.REST] = SPRING_LENGTH
		_suspension[S.FRONT] = FRONT_SPRING
		_suspension[S.REAR] = REAR_SPRING
		_suspension[S.COMPRESSION] = BUMP_DAMPING
		_suspension[S.REBOUND] = REBOUND_DAMPING
		_suspension[S.STOP_LENGTH] = BUMP_STOP_LENGTH
		_suspension[S.STOP_RATE] = BUMP_STOP_RATE
		_suspension[S.FRONT_ROLL] = FRONT_ANTI_ROLL
		_suspension[S.REAR_ROLL] = REAR_ANTI_ROLL
		_tyres.resize(T.SIZE)
		_tyres[T.REST_HEIGHT] = SPRING_LENGTH
		_tyres[T.GRAVITY] = GRAVITY
		_tyres[T.WEIGHT_FRONT] = FRONT_WEIGHT
		_tyres[T.SPRING_FRONT] = FRONT_SPRING
		_tyres[T.SPRING_REAR] = REAR_SPRING
		_tyres[T.DF_FRONT] = DOWNFORCE_FRONT_SHARE
		_tyres[T.RIDE_GAIN] = RIDE_GAIN
		_tyres[T.RIDE_LIMIT] = RIDE_LIMIT
		_tyres[T.PITCH_SHIFT] = PITCH_SHIFT
		_tyres[T.PITCH_LIMIT] = PITCH_LIMIT
		_tyres[T.WAKE_BALANCE] = WAKE_BALANCE
		_tyres[T.LINEAR_DRAG] = DRAG_LINEAR
		_tyres[T.SQUARE_DRAG] = DRAG_SQUARE
		_tyres[T.STRAIGHT_DRAG] = STRAIGHT_DRAG
		_tyres[T.STRAIGHT_DOWN] = STRAIGHT_DOWNFORCE
		_tyres[T.FLOOR_LOSS] = FLOOR_DOWNFORCE
		_tyres[T.WING_F] = FRONT_WING_DOWNFORCE
		_tyres[T.WING_R] = REAR_WING_DOWNFORCE
		_tyres[T.DRAG_F] = FRONT_WING_DRAG
		_tyres[T.DRAG_R] = REAR_WING_DRAG
		_tyres[T.DOWNFORCE] = DOWNFORCE
		_tyres[T.RADIUS] = WHEEL_RADIUS
		_tyres[T.WHEEL_INERTIA] = WHEEL_INERTIA
		_tyres[T.PEAK_RATIO] = PEAK_SLIP_RATIO
		_tyres[T.SLIDING] = SLIDING_GRIP
		_tyres[T.GRASS] = GRASS
		_tyres[T.STEPS] = SUBSTEPS
		_tyres[T.TAU_VALUE] = TAU
		_tyres[T.IDLE] = IDLE_RPM
		_tyres[T.EFFICIENCY] = DRIVELINE_EFFICIENCY
		_tyres[T.SLIP_LIMIT] = PEAK_SLIP_RATIO*TRACTION_SLIP
		_tyres[T.SLIDE_GAIN] = TRACTION_SLIDE_GAIN
		_tyres[T.FILL] = SHIFT_FILL
		_tyres[T.K_TORQUE] = PowerUnit.K_TORQUE
		_tyres[T.K_POWER] = PowerUnit.K_POWER
		_tyres[T.ICE_LIMIT] = PowerUnit.ICE_POWER
		_tyres[T.K_EFF] = PowerUnit.K_EFFICIENCY
		_tyres[T.STORE_EFF] = PowerUnit.STORE_EFFICIENCY
		_tyres[T.WINDOW] = PowerUnit.STORE_WINDOW
		_tyres[T.MIN_OMEGA] = PowerUnit.HARVEST_MIN_OMEGA
		_tyres[T.ROLL_HEAT] = TYRE_ROLL_HEAT
		_tyres[T.SLIDE_HEAT] = TYRE_SLIDE_HEAT
		_tyres[T.TYRE_COOLING] = TYRE_COOLING
		_tyres[T.WATER_COOLING] = WATER_COOLING
		_tyres[T.HOT_WEAR_SPAN] = Tyres.HOT_WEAR_SPAN
		_tyres[T.WATER_WEAR] = Tyres.WATER_WEAR
		_tyres[T.GRIP_CONST] = GRIP
		_tyres[T.REAR_BIAS] = REAR_GRIP_BIAS
		_tyres[T.LOAD_SENS] = LOAD_SENSITIVITY
		_tyres[T.NOM_LOAD] = NOMINAL_LOAD
		_tyres[T.SLIP_REF] = SLIP_REFERENCE_SPEED
		_tyres[T.INV_TAN_PEAK] = INV_TAN_PEAK_SLIP_ANGLE
		_tyres[T.PREP_MODE] = 1.0
		_tyres[T.ROLL_CONST] = ROLLING_RESISTANCE
		assert(TORQUE_CURVE.size()*2==T.CURVE_END-T.CURVE)
		for i in range(TORQUE_CURVE.size()):
			_tyres[T.CURVE+i*2] = TORQUE_CURVE[i].x
			_tyres[T.CURVE+i*2+1] = TORQUE_CURVE[i].y
	mass = dry_mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	# FRONT_WEIGHT of the weight on the front axle.
	center_of_mass = Vector3(0,COM_HEIGHT,MOUNTS[2].z+WHEELBASE*FRONT_WEIGHT)
	continuous_cd = true
	can_sleep = false
	# Tyres and air provide all resistance; Godot's default damping would add hidden drag.
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.0
	var chassis := CollisionShape3D.new()
	var collider := BoxShape3D.new()
	collider.size = BODY_SIZE
	chassis.shape = collider
	chassis.position = Vector3(0,0.47,BODY_AHEAD)
	add_child(chassis)
	var body := paint_material
	body.albedo_color = paint
	body.vertex_color_use_as_albedo = true
	body.vertex_color_is_srgb = true
	body.metallic = 0.19
	body.roughness = 0.25
	body.clearcoat_enabled = true
	body.clearcoat = 0.85
	body.clearcoat_roughness = 0.21
	if _shared_wishbone_carbon==null:
		_shared_wishbone_carbon = StandardMaterial3D.new()
		_shared_wishbone_carbon.albedo_color = Color("#1c2228")
		_shared_wishbone_mesh = BoxMesh.new()
		_shared_wishbone_mesh.size = Vector3(0.035,0.045,1.0)
		_shared_wishbone_mesh.material = _shared_wishbone_carbon
	if _shared_lamp_on==null:
		_shared_lamp_on = StandardMaterial3D.new()
		_shared_lamp_on.albedo_color = Color("#ff472f")
		_shared_lamp_on.emission_enabled = true
		_shared_lamp_on.emission = Color("#fa3928")
		_shared_lamp_on.emission_energy_multiplier = 2.4
		_shared_lamp_off = StandardMaterial3D.new()
		_shared_lamp_off.albedo_color = Color("#66302a")
	lamp_on = _shared_lamp_on
	lamp_off = _shared_lamp_off
	shell.mesh = Body.get_mesh()
	shell.set_surface_override_material(Body.PAINT_SURFACE,body)
	add_child(shell)
	shell.add_child(steering)
	# The wings are separate parts so damage can bend them and a broken one can fall off.
	front_wing_part.mesh = Body.get_front_wing()
	front_wing_part.position = Body.FRONT_WING_AT
	front_wing_part.set_surface_override_material(Body.PAINT_SURFACE,body)
	add_child(front_wing_part)
	rear_wing_part.mesh = Body.get_rear_wing()
	rear_wing_part.position = Body.REAR_WING_AT
	rear_wing_part.set_surface_override_material(Body.PAINT_SURFACE,body)
	add_child(rear_wing_part)
	far_body.visibility_range_begin = FAR_BODY
	far_body.visible = false
	add_child(far_body)
	intact_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	intact_body.visibility_range_end = FAR_BODY+FAR_OVERLAP
	add_child(intact_body)
	body_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	body_shadow.visibility_range_end = FAR_BODY+FAR_OVERLAP
	body_shadow.visible = false
	add_child(body_shadow)
	rear_lamp = part(Vector3(0.28,0.19,0.08),Vector3(0,0.50,-2.30),lamp_off)
	rear_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rear_lamp.visibility_range_end = 160.0
	exhaust_flash.mesh = exhaust_flash_mesh()
	exhaust_flash.position = FLASH_AT
	exhaust_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	exhaust_flash.visibility_range_end = 90.0
	exhaust_flash.visible = false
	add_child(exhaust_flash)
	wheel_finish.stripe = Tyres.COLOURS[compound]
	shape_wheels()
	for mount in MOUNTS:
		var tyre_side: float = signf(mount.x)*TYRE_WIDTH[0 if mount.z>0 else 1]*0.5
		var holder := Node3D.new()
		holder.position = mount-Vector3(0,SPRING_LENGTH,0)
		add_child(holder)
		var spinner := Node3D.new()
		holder.add_child(spinner)
		var visible_tire := MeshInstance3D.new()
		visible_tire.mesh = tyre_mesh if mount.z>0 else rear_tyre_mesh
		visible_tire.rotation.z = PI/2.0
		spinner.add_child(visible_tire)
		var rim := MeshInstance3D.new()
		rim.mesh = hub_mesh if mount.x>0 else opposite_hub_mesh
		rim.material_override = wheel_finish
		rim.position.x = tyre_side+signf(mount.x)*0.003
		rim.rotation.z = PI/2.0
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.visibility_range_end = 95.0
		rim.visibility_range_end_margin = 10.0
		spinner.add_child(rim)
		if mount.z>0:
			for arm in range(2):
				var link := MeshInstance3D.new()
				link.mesh = _shared_wishbone_mesh
				link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				link.visibility_range_end = 95.0
				link.visibility_range_end_margin = 10.0
				add_child(link)
				wishbones.append(link)
		wheel_nodes.append(holder)
		spin_nodes.append(spinner)
	for i in range(2): update_wishbones(i)
	dress_shadow_and_far_meshes()
	show_far_body()
	for voice in [engine_voice,engine_low_voice,engine_off_voice,shift_voice,pop_voice,tire_voice,impact_voice,exhaust_voice,curb_voice,turbo_voice,mgu_voice]:
		add_child(voice)
		voice.max_distance = 65
		voice.unit_size = 6
	tire_voice.max_db = -16
	curb_voice.max_db = -14
	set_voices_heard()
	turbo_voice.stream = sounds.get("turbo")
	turbo_voice.volume_db = -80
	mgu_voice.stream = sounds.get("mgu")
	mgu_voice.volume_db = -80
	exhaust_voice.stream = sounds.exhaust
	exhaust_voice.volume_db = -80
	curb_voice.stream = sounds.curb
	curb_voice.volume_db = -80
	engine_low_voice.stream = sounds.get("engine_low")
	engine_low_voice.volume_db = -80
	engine_voice.stream = sounds.engine
	engine_voice.volume_db = -15
	engine_off_voice.stream = sounds.engine_off
	engine_off_voice.volume_db = -80
	shift_voice.stream = sounds.shift
	pop_voice.stream = sounds.pop
	tire_voice.stream = sounds.tires
	tire_voice.volume_db = -70
	impact_voice.stream = sounds.impact
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(on_contact)
	wheel_ray.collision_mask = 1
	wheel_ray.exclude = [get_rid()]

# The signal arrives after the physics step has resolved the contact, so the car's speed is
# already the speed after it. The hit is the velocity change over that step that the car's
# own forces did not cause.
func on_contact(body: Node) -> void:
	if body is RigidBody3D:
		car_contacts += 1
		touched.emit(body)
	var change := contact_change()
	struck.emit(body,change.length())
	impact = maxf(impact,clampf((change.length()-2.0)/25.0,0.15,1.0))
	# As loud as the hit is hard, whatever the car's speed: a brush at 300 km/h is a tap. A harder
	# hit cuts in on a softer one still sounding.
	var loudness := linear_to_db(maxf(0.00001,effects_gain*lerpf(0.07,0.75,smoothstep(0.5,18.0,change.length()))))
	if speed>3.5 and effects_gain>0 and (not impact_voice.playing or loudness>impact_voice.volume_db+3.0):
		impact_voice.volume_db = loudness
		impact_voice.pitch_scale = 0.95
		impact_voice.play()

# The velocity change over the last physics step that this car's own forces and gravity did
# not cause, across the car's floor only, so a landing or a curb does not count.
func contact_change() -> Vector3:
	var change := linear_velocity-last_velocity-own_change
	var up := global_transform.basis.y
	return change-up*change.dot(up)

# Where this car touches a body, averaged over the contact points; the car's centre when the
# physics step reported none.
func contact_point(body: Object) -> Vector3:
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	var total := Vector3.ZERO
	var count := 0
	if state!=null:
		for k in range(state.get_contact_count()):
			if state.get_contact_collider_object(k)==body:
				total += state.get_contact_local_position(k)
				count += 1
	return total/count if count>0 else global_position

static func is_barrier(body: Object) -> bool:
	return body is Node and (body as Node).is_in_group(BARRIER_GROUP)

func set_team(id: int) -> void:
	team = id
	steering.material_override.set_shader_parameter("trim",Color(Body.Teams.BASE[team]))
	shell.mesh = Body.get_mesh(team)
	front_wing_part.mesh = Body.get_front_wing(team)
	rear_wing_part.mesh = Body.get_rear_wing(team)
	paint_material.albedo_color = Color(Body.Teams.BASE[team])
	dress_shadow_and_far_meshes()

# Redraws the car after the graphics level changes between the plain and the detailed model.
func refresh_model() -> void:
	shape_wheels()
	set_team(team)

func dress_shadow_and_far_meshes() -> void:
	# The far mesh includes tyres at their normal ride height.
	var tyres: Array[Transform3D] = []
	var meshes: Array[Mesh] = []
	for mount in MOUNTS:
		tyres.append(Transform3D(Basis(Vector3.BACK,PI/2.0),mount-Vector3(0,SPRING_LENGTH,0)))
		meshes.append(tyre_mesh if mount.z>0 else rear_tyre_mesh)
	far_body.mesh = Body.get_far_mesh(team,meshes,tyres)
	far_body.set_surface_override_material(Body.PAINT_SURFACE,paint_material)
	body_shadow.mesh = Body.body_shadow(team)
	intact_body.mesh = Body.intact_mesh(team)
	intact_body.set_surface_override_material(Body.PAINT_SURFACE,paint_material)

# The far mesh has both wings, so a car that has lost one is drawn in parts at any distance.
func show_far_body() -> void:
	var whole := front_wing_part.visible and rear_wing_part.visible
	# As soon as either wing bends, let the individual parts cast their
	# own shadows again, even if the distant model is still intact.
	var intact := whole and front_wing==0.0 and rear_wing==0.0
	if body_shadow.visible!=intact:
		body_shadow.visible = intact
		intact_body.visible = intact
		sync_body_layers()
		for part in [shell,front_wing_part,rear_wing_part]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if intact else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if far_body.visible==whole: return
	far_body.visible = whole
	for piece in far_pieces(): piece.visibility_range_end = FAR_BODY+FAR_OVERLAP if whole else 0.0

func sync_body_layers() -> void:
	# Layer zero suppresses only the mesh. Steering still follows
	# the shell and the wing nodes retain their damage state.
	var layer := 0 if intact_body.visible else intact_body.layers
	shell.layers = layer
	front_wing_part.layers = layer
	rear_wing_part.layers = layer

func far_pieces() -> Array[GeometryInstance3D]:
	var pieces: Array[GeometryInstance3D] = [shell,front_wing_part,rear_wing_part]
	for spinner in spin_nodes: pieces.append(spinner.get_child(0))
	return pieces

func shape_wheels() -> void:
	if not wheel_sets.has(Body.detailed):
		var rubber := ShaderMaterial.new()
		rubber.shader = preload("res://src/car/tyre_surface.gdshader")
		var tire := CylinderMesh.new()
		tire.top_radius = WHEEL_RADIUS
		tire.bottom_radius = WHEEL_RADIUS
		tire.height = TYRE_WIDTH[0]
		tire.radial_segments = 32 if Body.detailed else 20
		tire.rings = 0
		tire.material = rubber
		var rear_tire: CylinderMesh = tire.duplicate()
		rear_tire.height = TYRE_WIDTH[1]
		var stripe := TorusMesh.new()
		stripe.inner_radius = WHEEL_RADIUS*0.805
		stripe.outer_radius = WHEEL_RADIUS*0.847
		stripe.rings = tire.radial_segments
		stripe.ring_segments = 4
		var hub := build_rim_mesh(null,null,Body.detailed)
		wheel_sets[Body.detailed] = [tire,wheel_face(hub,stripe,1.0),wheel_face(hub,stripe,-1.0),rear_tire]
	var pieces: Array = wheel_sets[Body.detailed]
	if tyre_mesh==pieces[0]: return
	tyre_mesh = pieces[0]
	hub_mesh = pieces[1]
	opposite_hub_mesh = pieces[2]
	rear_tyre_mesh = pieces[3]
	for i in spin_nodes.size():
		var spinner := spin_nodes[i]
		spinner.get_child(0).mesh = tyre_mesh if i<2 else rear_tyre_mesh
		spinner.get_child(1).mesh = hub_mesh if MOUNTS[i].x>0 else opposite_hub_mesh

# The disc, alloy and stripe move together. Keep their original triangle order,
# normals and spacing, with a constant material index per triangle in UV.x.
static func wheel_face(hub: ArrayMesh, stripe: TorusMesh, side: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tags := PackedVector2Array()
	var indices := PackedInt32Array()
	for part in 3:
		var arrays := hub.surface_get_arrays(part) if part<2 else stripe.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var base := vertices.size()
		for index in arrays[Mesh.ARRAY_INDEX]: indices.append(base+index)
		for point in points:
			# The spinner rotates local +Y to -X. The stripe sits 2 mm inboard.
			if part==2: point.y += side*0.002
			vertices.append(point)
			tags.append(Vector2(part,0))
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = tags
	data[Mesh.ARRAY_INDEX] = indices
	var face := ArrayMesh.new()
	face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return face

# Sets the car rolling straight ahead at a speed, in the gear that suits it.
# Engine turns per wheel turn in a gear (1 to 6) with this setup's gearing.
func gear_ratio(in_gear: int) -> float:
	return GEAR_RATIOS[in_gear-1]*gear_scale

func set_setup(setup: Dictionary) -> void:
	car_setup = setup.duplicate()
	downforce_scale = CarSetup.downforce(setup)*chassis_downforce
	drag_scale = CarSetup.drag(setup)
	gear_scale = CarSetup.gear_scale(setup)*gearing_scale
	brake_front = float(setup.brake)

func launch_at(value: float) -> void:
	linear_velocity = global_transform.basis.z*value
	last_velocity = linear_velocity
	clear_hits()
	speed = value
	for i in range(4): spin[i] = value/WHEEL_RADIUS
	var wheel_rpm := value/WHEEL_RADIUS*60.0/TAU
	gear = 1
	while gear<GEAR_RATIOS.size() and wheel_rpm*gear_ratio(gear)>UPSHIFT_RPM-300:
		gear += 1
	rpm = maxf(IDLE_RPM,wheel_rpm*gear_ratio(gear))

# Whether the hybrid's MGU-K still drives and harvests; failed, the car runs on its engine alone.
func ers_working() -> bool:
	return power_unit!=null and ers_fault<ERS_LIMP

# Sets the fuel load and the burn and wear rates for a session, on new tyres.
func prepare(fuel_kg: float, burn: float, wear_rate: float, starting_compound := Tyres.SOFT) -> void:
	car_contacts = 0
	harvested.fill(0.0)
	deployed_total = 0.0
	flash_left = -1.0
	if exhaust_flash: exhaust_flash.visible = false
	brake_heat = 0.0
	brake_wear = 0.0
	brake_warning = 0
	clutch = 1.0
	launch_rpm = 0.0
	fuel = fuel_kg
	fuel_used = 0.0
	burn_per_metre = burn
	wear_per_metre = wear_rate
	fit_new_tyres(starting_compound)
	mass = dry_mass+fuel
	repair_all()
	if power_unit: power_unit.reset()

# Fits the active aero flaps (on) or takes them away.
func set_active_aero(on: bool) -> void:
	active_aero = on
	flap = 0.0
	aero_request = false

# Shares of Corner Mode's air drag and downforce at the current flap position.
func aero_drag_share() -> float:
	return lerpf(1.0,STRAIGHT_DRAG,flap)

func aero_downforce_share() -> float:
	return lerpf(1.0,STRAIGHT_DOWNFORCE,flap)

# Moves the flaps one tick toward Straight Mode or Corner Mode. throttle and pedal are the
# driver's pedals this tick.
func move_flaps(throttle: float, pedal: float, dt: float) -> void:
	var can_open := active_aero and aero_zone and pedal<0.05 and throttle>=FLAP_CLOSE_THROTTLE and absf(wheel_angle)<FLAP_CLOSE_STEER and front_wing<FLAP_WING_DAMAGE and rear_wing<FLAP_WING_DAMAGE and retired.is_empty()
	# A driver's request lasts until something closes the flaps; then it takes a new one.
	if not can_open: aero_request = false
	var open := can_open and (aero_assist or aero_request)
	flap = move_toward(flap,1.0 if open else 0.0,dt/FLAP_TIME)

# Fits the hybrid power unit and the 2026 chassis (on) or goes back to the engine-only car.
# qualifying runs the session under qualifying's rules (power_unit.gd configure).
func set_hybrid(on: bool, qualifying := false) -> void:
	# The 2026 chassis comes with the hybrid.
	dry_mass = MASS_KG*(CHASSIS_MASS if on else 1.0)
	chassis_downforce = CHASSIS_DOWNFORCE if on else 1.0
	downforce_scale = CarSetup.downforce(car_setup)*chassis_downforce
	gearing_scale = HYBRID_GEARING if on else 1.0
	gear_scale = CarSetup.gear_scale(car_setup)*gearing_scale
	brake_torque = BRAKE_TORQUE*(HYBRID_BRAKE if on else 1.0)
	tyre_load = NOMINAL_LOAD*(HYBRID_TYRE_LOAD if on else 1.0)
	traction_slide = HYBRID_TRACTION_SLIDE if on else INF
	mass = dry_mass+fuel
	if not on:
		power_unit = null
		ice_scale = 1.0
		return
	power_unit = PowerUnit.new()
	power_unit.configure(qualifying)
	power_unit.reset()
	ice_scale = PowerUnit.ICE_POWER/engine_peak_power()

# Anti-lock brakes release a locking wheel to ABS_RELEASE of today's brake torque: the same
# torque whatever the brakes, so the 2026 car's stronger brakes let a light wheel turn again too.
const ABS_RELEASE := 0.35
func abs_release() -> float:
	return ABS_RELEASE*BRAKE_TORQUE/brake_torque

# Fuel the car burns at this tick's power and speed, in kg a second.
func fuel_flow() -> float:
	# The hybrid's burn follows the engine's work, so it reads even where the session burns none.
	if power_unit: return maxf(ice_power,0.0)/PowerUnit.FUEL_ENERGY
	if burn_per_metre<=0.0: return 0.0
	return speed*burn_per_metre*(0.35+0.65*gas)

# Flat out, whether the MGU-K deploys (1), harvests (-1, super-clipping) or does neither (0).
# An armed Manual Override deploys whatever the map says, and so does a car with no map
# (a test, or the hybrid fitted before the race built its maps). Otherwise the deployment map
# decides: deploy where a joule buys more time than the price, after the losses both ways; clip
# where it buys less than the price before them. The price rises while the store is below the
# mode's plan for this point of the lap, and falls while it is above; dt (the tick) lets an error
# that lasts move it further (ERS_SETTLE). On the main straight the store's error is left alone.
#
# Boost deploys too, but under a race's rules at most PowerUnit.BOOST_RACE_POWER more than the map
# would give here; boost_power holds that limit in watts for the tick (INF when there is none).
func ers_choice(dt := 0.0) -> int:
	boost_power = INF
	if power_unit.override_armed or ers_dump or map_value<0.0: return 1
	var through := PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY
	var error := (map_target-power_unit.stored)/PowerUnit.STORE_WINDOW
	if map_main: error = 0.0
	if speed>5.0 and dt>0.0:
		ers_settle = clampf(ers_settle+ERS_SETTLE*error*dt,-ERS_SETTLE_MOST,ERS_SETTLE_MOST)
	var price := map_price*exp(ERS_FOLLOW*error+ers_settle)
	var choice := 0
	if map_value*through>price: choice = 1 if power_unit.stored>map_reserve else 0
	elif map_value<price*through: choice = -1
	# No super-clipping below CLIP_MIN_SPEED: pulling away, every bit of the engine goes to the road.
	if choice<0 and speed<CLIP_MIN_SPEED: choice = 0
	if power_unit.boost:
		if power_unit.race_rules and choice<1: boost_power = PowerUnit.BOOST_RACE_POWER-(clip_power() if choice<0 else 0.0)
		return 1
	return choice

# Power in watts the MGU-K super-clips at now.
func clip_power() -> float:
	return map_clip if power_unit.clipped_lap<map_clip_seconds else CLIP_POWER

# Peak power of TORQUE_CURVE in watts, found once by stepping through the rev range.
static func engine_peak_power() -> float:
	if peak_engine_power<=0.0:
		var engine_rpm := IDLE_RPM
		while engine_rpm<=LIMITER_RPM:
			peak_engine_power = maxf(peak_engine_power,engine_torque(engine_rpm)*engine_rpm*TAU/60.0)
			engine_rpm += 10.0
	return peak_engine_power

# A fresh car for a new session.
func repair_all() -> void:
	repair_front_wing()
	rear_wing = 0.0
	floor_damage = 0.0
	cooling = 0.0
	engine_heat = 0.0
	ers_fault = 0.0
	suspension.fill(0.0)
	toe.fill(0.0)
	retired = ""
	hardest_hit = 0.0
	rear_wing_part.visible = true
	rear_wing_part.rotation = Vector3.ZERO
	show_far_body()
	# Each car's tyre cuts follow its own fixed sequence, so a session replays the same way.
	damage_rng.seed = 7919+get_index()
	clear_hits()

func repair_front_wing() -> void:
	front_wing = 0.0
	front_wing_part.visible = true
	front_wing_part.rotation = Vector3.ZERO
	show_far_body()

func clear_hits() -> void:
	hit_ring.fill(Vector3.ZERO)
	hit_peak = 0.0
	last_hit = 0.0
	quiet_ticks = HIT_TICKS
	own_change = Vector3.ZERO

# Share of grip a tyre with this much wear has lost.
static func wear_loss(amount: float) -> float:
	if amount<=CLIFF_WEAR: return WEAR_GRIP_LOSS*amount
	var cliff := minf((amount-CLIFF_WEAR)/(1.0-CLIFF_WEAR),1.0)
	return WEAR_GRIP_LOSS*amount+CLIFF_GRIP_LOSS*cliff*cliff

# Share of the grip the speed plans assume that the tyres have now, averaged over the four:
# the road's water for this compound, temperature and wear.
func tyre_grip() -> float:
	var surface := (surface_grip[0]+surface_grip[1]+surface_grip[2]+surface_grip[3])*0.25
	return surface*weather_grip/plan_grip*temperature_keep()*(1.0-(wear_loss(wear[0])+wear_loss(wear[1])+wear_loss(wear[2])+wear_loss(wear[3]))*0.25)

# Share of grip the four tyres' temperatures leave, averaged.
func temperature_keep() -> float:
	var keep := 0.0
	for i in range(4): keep += Tyres.temperature_keep(compound,tyre_temp[i])
	return keep*0.25

# Average tyre temperature, front pair and rear pair, in Ã‚Â°C.
func axle_temperatures() -> Vector2:
	return Vector2((tyre_temp[0]+tyre_temp[1])*0.5,(tyre_temp[2]+tyre_temp[3])*0.5)

# Brings each tyre's temperature one tick on: heat from load at speed and from sliding, lost
# toward the road temperature, faster at speed and on a wet road.
func heat_tyres(grounded: Array, dt: float) -> void:
	var heat_share: float = Tyres.HEAT[compound]
	var air_cooling := 1.0+speed/TYRE_COOLING_SPEED
	for i in range(4):
		var gained := 0.0
		if grounded[i]:
			var load := loads[i]/tyre_load
			var slide := minf(wheel_slide[i],3.0)
			gained = (TYRE_ROLL_HEAT+TYRE_SLIDE_HEAT*slide*slide*load)*speed*heat_share
		var lost := TYRE_COOLING*(tyre_temp[i]-road_c)*air_cooling*(1.0+WATER_COOLING*wheel_water[i])
		tyre_temp[i] += (gained-lost)*dt

# Sets all four tyres to one temperature: a session start, or out of the blankets.
func set_tyre_temperature(celsius: float) -> void:
	tyre_temp.fill(celsius)

# Average wear of the four tyres, 0 new to 1 fully worn.
func average_wear() -> float:
	return (wear[0]+wear[1]+wear[2]+wear[3])*0.25

func fit_new_tyres(new_compound: int) -> void:
	compound = new_compound
	wheel_finish.stripe = Tyres.COLOURS[compound]
	wear.fill(0.0)
	flat_spot.fill(0.0)
	debris.fill(0.0)
	stones.fill(0.0)
	flat_strength = 0.0
	flat_hz = 0.0
	grit = 0.0
	tyre_temp.fill(Tyres.fitted_temperature(compound))
	weather_grip = Tyres.road_grip(compound,line_wetness)
	punctured = [false,false,false,false]

# How much slower than the speed plan this car can corner: worn tyres grip less, fuel adds
# weight that the tyres carry but the downforce does not help with, and damage costs grip.
func condition_pace(damage: float = damage_pace()) -> float:
	return sqrt(tyre_grip())*(1.0-0.5*fuel/dry_mass)*damage

# Share of a wheel's grip its damage leaves.
func wheel_keep(i: int) -> float:
	return (1.0-SUSPENSION_GRIP*suspension[i])*(PUNCTURE_GRIP if punctured[i] else 1.0)

# Share of mechanical grip left on the weaker axle, which limits the car in a bend.
func mechanical_keep() -> float:
	return minf(wheel_keep(0)+wheel_keep(1),wheel_keep(2)+wheel_keep(3))*0.5

func front_downforce_keep() -> float:
	return 1.0-FRONT_WING_DOWNFORCE*front_wing

func rear_downforce_keep() -> float:
	return 1.0-REAR_WING_DOWNFORCE*rear_wing

# Share of cornering downforce left: the weaker end limits the car.
func aero_keep() -> float:
	return (1.0-FLOOR_DOWNFORCE*floor_damage)*minf(front_downforce_keep(),rear_downforce_keep())

# Cornering speed scales with the square root of grip; this averages the mechanical and
# aerodynamic losses, which matter about equally over a lap. A flat tyre has to be nursed
# back to the pits.
func damage_pace() -> float:
	var pace := sqrt(0.5*mechanical_keep()+0.5*aero_keep())
	if punctured.has(true): pace *= 0.6
	return pace

# Damage the team would repair at a stop: a bent or missing front wing, or a flat tyre.
func needs_repair() -> bool:
	return front_wing>=0.35 or punctured.has(true)

# The damage the driver sees, in short words; empty when the car is intact.
func damage_text() -> String:
	if front_wing<0.05 and rear_wing<0.05 and floor_damage<0.05 and brake_wear<0.35 and engine_heat<0.01 and cooling<0.05 and ers_fault<0.05 and not punctured[0] and not punctured[1] and not punctured[2] and not punctured[3] and suspension[0]<0.05 and suspension[1]<0.05 and suspension[2]<0.05 and suspension[3]<0.05:
		return ""
	var parts := PackedStringArray()
	if front_wing>=0.05: parts.append("FRONT WING %d%%" % roundi(front_wing*100.0) if front_wing<WING_LOST else "NO FRONT WING")
	if rear_wing>=0.05: parts.append("REAR WING %d%%" % roundi(rear_wing*100.0) if rear_wing<WING_LOST else "NO REAR WING")
	if floor_damage>=0.05: parts.append("FLOOR %d%%" % roundi(floor_damage*100.0))
	for i in range(4):
		if punctured[i]: parts.append("PUNCTURE "+DAMAGE_CORNERS[i])
		elif suspension[i]>=0.05: parts.append("SUSPENSION %s %d%%" % [DAMAGE_CORNERS[i],roundi(suspension[i]*100.0)])
	if brake_wear>=0.35: parts.append("BRAKE WEAR %d%%" % roundi(brake_wear*100))
	if engine_heat>=0.01: parts.append("ENGINE HOT %d%%" % roundi(engine_heat*100.0))
	elif cooling>=0.05: parts.append("COOLING %d%%" % roundi(cooling*100.0))
	if ers_fault>=ERS_LIMP: parts.append("ERS FAILED")
	elif ers_fault>=0.05: parts.append("ERS %d%%" % roundi(ers_fault*100.0))
	return "   ".join(parts)

func retire(reason: String) -> void:
	if retired.is_empty(): retired = reason

func update_wishbones(i: int) -> void:
	_wishbone_height[i] = wheel_nodes[i].position.y
	for arm in range(2): wishbones[i*2+arm].transform = ReplayBody.wishbone(wheel_nodes[i].position,arm)

func part(size: Vector3, at: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = mat
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = at
	add_child(node)
	return node

# Surface zero is the hot brake disc. Surface one keeps the alloy finish.
static func build_rim_mesh(disc_mat: StandardMaterial3D, alloy_mat: StandardMaterial3D, detailed := false, into: ArrayMesh = null) -> ArrayMesh:
	var rotor_st := SurfaceTool.new()
	rotor_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.165
	disc.bottom_radius = 0.165
	disc.height = 0.022
	disc.radial_segments = 16 if detailed else 12
	disc.rings = 0
	rotor_st.append_from(disc,0,Transform3D.IDENTITY)
	rotor_st.set_material(disc_mat)
	var mesh := rotor_st.commit(into)
	var alloy_st := SurfaceTool.new()
	alloy_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip := TorusMesh.new()
	lip.inner_radius = 0.183
	lip.outer_radius = 0.223
	lip.rings = 20 if detailed else 14
	lip.ring_segments = 4
	alloy_st.append_from(lip,0,Transform3D.IDENTITY)
	var spoke := BoxMesh.new()
	var spokes := 8 if detailed else 6
	spoke.size = Vector3(0.028 if detailed else 0.032,0.026,0.19)
	for k in range(spokes):
		var angle := k*TAU/spokes
		var basis := Basis(Vector3.UP,angle)
		alloy_st.append_from(spoke,0,Transform3D(basis,basis*Vector3(0,0,0.095)))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.078
	collar.bottom_radius = 0.078
	collar.height = 0.036
	collar.radial_segments = 12
	collar.rings = 0
	alloy_st.append_from(collar,0,Transform3D.IDENTITY)
	var nut := CylinderMesh.new()
	nut.top_radius = 0.052
	nut.bottom_radius = 0.052
	nut.height = 0.055
	nut.radial_segments = 6
	nut.rings = 0
	alloy_st.append_from(nut,0,Transform3D.IDENTITY)
	alloy_st.set_material(alloy_mat)
	alloy_st.commit(mesh)
	return mesh

# up is the road surface's upward direction, so a car set down on a banked bend sits level with it.
# Move the visuals only. Physics stays on its four suspension contacts.
var service_lift := 0.0

func jack_up(height: float) -> void:
	var delta := height-service_lift
	service_lift = height
	for piece in [shell,front_wing_part,rear_wing_part,far_body,body_shadow,intact_body,rear_lamp,exhaust_flash]:
		piece.position.y += delta
	for i in range(4):
		wheel_nodes[i].position.y = MOUNTS[i].y-spring[i]+height
		if i<2: update_wishbones(i)

func lower_car() -> void:
	if service_lift==0: return
	jack_up(0.0)
	for spinner in spin_nodes:
		spinner.position = Vector3.ZERO
		spinner.visible = true

func place(at: Vector3, ahead: Vector3, station: float, offset: float, up := Vector3.UP) -> void:
	aim_ready = false
	lower_car()
	clutch = 1.0
	launch_rpm = 0.0
	transform = Transform3D(Basis.looking_at(ahead,up,true),at+up*0.01)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	s = station
	surface_grip.fill(1.0)
	kerb_roughness.fill(0.0)
	kerb_kind.fill(0)
	on_paint.fill(0)
	deep_gravel.fill(false)
	riding_ridge.fill(false)
	last_surface_s.fill(INF)
	lane = offset
	home_lane = offset
	speed = 0.0
	gear = 1
	rpm = IDLE_RPM
	wheel_angle = 0.0
	Steering.turn(steering,0.0)
	_last_steer_visual = 0.0
	_last_wheel_angle = 0.0
	flap = 0.0
	regen_brake = 0.0
	regen_share = 0.0
	map_value = -1.0
	map_main = false
	map_reserve = 0.0
	ers_dump = false
	ers_settle = 0.0
	aero_request = false
	delivered_load = 0.0
	gas = 0
	slipped = 0
	squeal = 0
	front_scrub = 0.0
	body_slip = 0
	shift_timer = 0
	since_upshift = KICKDOWN_WAIT
	traction_cut = 1.0
	impact = 0
	tow = 0.0
	wake = 0.0
	brake_pedal = 0.0
	long_accel = 0.0
	bump = 0.0
	rub = 0.0
	flat_strength = 0.0
	grit = 0.0
	lateral_accel = 0.0
	last_velocity = Vector3.ZERO
	has_last_velocity = false
	flash_left = -1.0
	if exhaust_flash: exhaust_flash.visible = false
	clear_hits()
	aero_front = DOWNFORCE_FRONT_SHARE
	aero_scale = 1.0
	for i in range(4):
		spin[i] = 0
		spring[i] = SPRING_LENGTH
		slip_ratios[i] = 0
		loads[i] = 0
		wheel_grounded[i] = false
		wheel_slide[i] = 0
		wheel_surface[i] = 0

static func engine_torque(engine_rpm: float) -> float:
	if engine_rpm<=TORQUE_CURVE[0].x: return TORQUE_CURVE[0].y
	if engine_rpm>TORQUE_CURVE[5].x: return 0.0
	var i: int
	if engine_rpm<=TORQUE_CURVE[2].x:
		i = 1 if engine_rpm<=TORQUE_CURVE[1].x else 2
	elif engine_rpm<=TORQUE_CURVE[3].x:
		i = 3
	else:
		i = 4 if engine_rpm<=TORQUE_CURVE[4].x else 5
	var a := TORQUE_CURVE[i-1]
	var b := TORQUE_CURVE[i]
	return lerpf(a.y,b.y,(engine_rpm-a.x)/(b.x-a.x))

# Shares of drag (x) and downforce (y) a car loses with another car ahead metres in front of
# it and side metres to one side.
static func air_shares(ahead: float, side: float) -> Vector2:
	if ahead<=0.0 or side>=AIR_EDGE: return Vector2.ZERO
	var across := clampf((AIR_EDGE-side)/(AIR_EDGE-AIR_WIDTH),0.0,1.0)
	var drag := TOW_DRAG*clampf((TOW_RANGE-ahead)/(TOW_RANGE-AIR_NEAR),0.0,1.0)
	var down := WAKE_DOWNFORCE*clampf((WAKE_RANGE-ahead)/(WAKE_RANGE-AIR_NEAR),0.0,1.0)
	return Vector2(drag,down)*across

static func tyre_force(slip_ratio: float, slip_tan: float, peak: float) -> Vector3:
	# x: force along the wheel, y: force to the wheel's left, z: combined slip where 1 is peak grip.
	return combined_force(slip_ratio,slip_tan*INV_TAN_PEAK_SLIP_ANGLE,peak)

static func combined_force(slip_ratio: float, sy: float, peak: float) -> Vector3:
	var sx := slip_ratio/PEAK_SLIP_RATIO
	var combined := sqrt(sx*sx+sy*sy)
	if combined<0.000001: return Vector3.ZERO
	var share := combined*(2.0-combined)
	if combined>1.0:
		share = SLIDING_GRIP+(1.0-SLIDING_GRIP)*exp(-(combined-1.0)*2.0)
	var total := peak*share
	return Vector3(total*sx/combined,-total*sy/combined,combined)

# Friction discs lose authority at the extremes. Regeneration bypasses the discs.
func brake_efficiency() -> float:
	return (0.94+0.06*smoothstep(0.0,0.18,brake_heat)-0.22*smoothstep(0.76,1.0,brake_heat))*(1.0-0.35*brake_wear)

# Repeated overheating damages the discs. Cooling arrests further damage.
func stress_brakes(dt: float) -> void:
	if brake_heat>0.82 and brake_pedal>0.1 and speed>8.0:
		brake_wear = minf(1.0,brake_wear+smoothstep(0.82,1.0,brake_heat)*dt/24.0)
	if brake_wear>=1.0: retire("brakes")

# Use wheel rotation along the tyre, so a sideways slide cannot count as a lock.
func locked_wheel(i: int) -> bool:
	return wheel_grounded[i] and wheel_surface[i]<GRASS and brake_pedal>0.05 and absf(_long_speed[i])>8.0 and absf(spin[i])*WHEEL_RADIUS<absf(_long_speed[i])*0.15

func update_tread(dt: float) -> void:
	flat_strength = 0.0
	flat_hz = 0.0
	grit = 0.0
	for i in range(4):
		if not wheel_grounded[i]: continue
		# A clean, rolling tyre on tarmac has no debris or flat spot to update.
		if wheel_surface[i]<GRASS and debris[i]==0.0 and stones[i]==0.0 and flat_spot[i]==0.0 and brake_pedal<=0.05: continue
		var roll := absf(spin[i])*WHEEL_RADIUS
		var distance := absf(_long_speed[i])*dt
		if wheel_surface[i]>=GRASS:
			var gravel := wheel_surface[i]==GRAVEL
			debris[i] = move_toward(debris[i],1.0 if gravel else 0.65,distance/6.0)
			if gravel: stones[i] = debris[i]
		else:
			debris[i] = maxf(0.0,debris[i]-roll*dt/55.0)
			if locked_wheel(i):
				flat_spot[i] = minf(1.0,flat_spot[i]+distance*(1.0-wheel_water[i])/38.0)
		if wheel_surface[i]==GRAVEL: grit = 1.0
		else: stones[i] = maxf(0.0,stones[i]-roll*dt/55.0)
		grit = maxf(grit,stones[i]*0.55)
		var strength := flat_spot[i]*smoothstep(1.0,16.0,roll)
		if strength>flat_strength:
			flat_strength = strength
			flat_hz = absf(spin[i])/TAU

# Use the same cross section as the triangles under each individual contact.
func boundary_contact(i: int, station: float, signed_lane: float, edge: float, water: float, load_n: float) -> void:
	var cell := boundaries.at(station,signed_lane)
	var t := fposmod(station,boundaries.step)/boundaries.step
	var distance := absf(signed_lane)
	var width := lerpf(cell.width,cell.next_width,t)
	if distance<=edge+width:
		wheel_surface[i] = CURB
		kerb_kind[i] = cell.kind
		kerb_roughness[i] = Boundary.RUMBLE[cell.kind]
		surface_grip[i] = (1.025-0.04*kerb_roughness[i])*(1.0-0.23*water)
		# Only a fast strike on the high outer ridge can harm the floor.
		if cell.kind==Boundary.Kerb.SAUSAGE and absf((distance-edge)/width-0.75)<0.1 and cell.height(3,t)>0.065:
			if not riding_ridge[i] and speed>22:
				floor_damage = minf(1.0,floor_damage+0.055*smoothstep(22.0,55.0,speed))
			riding_ridge[i] = true
			return
		riding_ridge[i] = false
		return
	riding_ridge[i] = false
	var layer := cell.surface(distance,t)
	match layer:
		Boundary.Ground.SHALLOW, Boundary.Ground.DEEP:
			deep_gravel[i] = layer==Boundary.Ground.DEEP
			wheel_surface[i] = GRAVEL
			_rolling_resistance[i] += load_n*(GRAVEL_DRAG if deep_gravel[i] else 0.29)
			_rolling_resistance[i] += load_n*0.045*water
			surface_grip[i] = (0.94 if deep_gravel[i] else 1.18)*(1.0-0.14*water)
		Boundary.Ground.GRASS, Boundary.Ground.TURF:
			wheel_surface[i] = GRASS
			var turf := layer==Boundary.Ground.TURF
			_rolling_resistance[i] += load_n*(0.075 if turf else GRASS_DRAG)
			surface_grip[i] = lerpf(1.22,0.63,water) if turf else lerpf(1.0,0.53,water)
		Boundary.Ground.PAINT:
			on_paint[i] = 1
			surface_grip[i] = lerpf(0.95,0.62,water)
		Boundary.Ground.DIRTY: surface_grip[i] = lerpf(0.85,0.69,water)
		Boundary.Ground.CONCRETE: surface_grip[i] = lerpf(0.96,0.83,water)
		Boundary.Ground.DRAIN: surface_grip[i] = lerpf(0.83,0.52,water)

func water_at(signed_lane: float) -> float:
	return lerpf(line_wetness,wetness,smoothstep(LINE_DRY_NEAR,LINE_DRY_FAR,absf(signed_lane-line_lane)))

# Longitudinal offset from the car centre, projected along the track tangent.
func wheel_station(offset: Vector3) -> float:
	return s+offset.x*road_right.z-offset.z*road_right.x

func tread_grip(i: int, water: float) -> float:
	return tread_factor(i,water)*surface_grip[i]

func tread_factor(i: int, water: float) -> float:
	var grip: float = Tyres.GRIP[compound] if water<=0.0 else Tyres.road_grip(compound,water)
	if water>Tyres.STANDING_WATER: grip *= Tyres.aquaplane_keep(compound,water,speed)
	var window: Vector2 = Tyres.WINDOW[compound]
	var celsius: float = tyre_temp[i]
	if celsius<window.x: grip *= 1.0-Tyres.COLD_LOSS*clampf((window.x-celsius)/Tyres.COLD_SPAN,0.0,1.0)
	elif celsius>window.y: grip *= 1.0-Tyres.HOT_LOSS*clampf((celsius-window.y)/Tyres.HOT_SPAN,0.0,1.0)
	var w: float = wear[i]
	if w<=CLIFF_WEAR: grip *= 1.0-WEAR_GRIP_LOSS*w
	else:
		var cliff := minf((w-CLIFF_WEAR)/(1.0-CLIFF_WEAR),1.0)
		grip *= 1.0-(WEAR_GRIP_LOSS*w+CLIFF_GRIP_LOSS*cliff*cliff)
	if suspension[i]!=0.0 or punctured[i]: grip *= wheel_keep(i)
	if debris[i]!=0.0 or flat_spot[i]!=0.0: grip *= 1.0-0.14*debris[i]-0.04*flat_spot[i]
	return grip

# Horizontal cornering acceleration the tyres allow at the current speed, in m/s². On a banked
# road (the wheels' average contact normal leans) the slope carries part of the turn and adds
# load. The aids use it as a ceiling, so it assumes the bend turns toward the low side.
func cornering_accel() -> float:
	var limits := axle_cornering()
	return minf(limits.x,limits.y)

# Sample the contact patches and airflow once for steering and driving.
func _sample_cornering() -> void:
	var axle_grip := Vector2.ZERO
	var normal := Vector3.ZERO
	_aim_standing_water = false
	for i in range(4):
		if wheel_grounded[i]: normal += wheel_normal[i]
		var water := wheel_water[i] if wheel_grounded[i] else line_wetness
		if water>Tyres.STANDING_WATER: _aim_standing_water = true
		var surface := wheel_surface[i] if wheel_grounded[i] else ROAD
		# Store only the tyre factors. The contact pass refreshes surface grip.
		_tread_water[i] = water
		_tread_factor[i] = tread_factor(i,water)
		axle_grip[i/2] += _tread_factor[i]*surface_grip[i]*SURFACE_GRIP[surface]*0.5
	_aim_grip = axle_grip
	var frame := global_transform.basis
	var airspeed := maxf((linear_velocity-wind).dot(frame.z),0.0)
	var downforce := DOWNFORCE*downforce_scale*air_density*(1.0-wake)*aero_downforce_share()*(1.0-FLOOR_DOWNFORCE*floor_damage)*airspeed*airspeed
	var front_share := DOWNFORCE_FRONT_SHARE-WAKE_BALANCE*wake
	_aim_down = Vector2(downforce*front_share*front_downforce_keep(),downforce*(1.0-front_share)*rear_downforce_keep())
	# Only the sideways lean counts; a climb or a descent tilts the normal along the car.
	_aim_lean = 0.0
	var across := Vector3(frame.x.x,0,frame.x.z)
	if normal.length_squared()>0.01 and across.length_squared()>0.01:
		normal = normal.normalized()
		_aim_lean = atan2(absf(normal.dot(across.normalized())),normal.y)
	_aim_drag = DRAG_SQUARE*drag_scale*air_density*(1.0-tow)*aero_drag_share()*airspeed*airspeed

# Horizontal cornering acceleration each axle's tyres allow at the current speed, in m/s²: front
# (x) and rear (y). In a steady bend each axle carries the share of the sideways force that its
# share of the weight sets, so each axle's limit is its grip over its share of the car's mass.
# Each axle's grip counts its own share of the downforce and the tyres' load sensitivity at its
# average wheel load.
func axle_cornering(reuse_aim := false) -> Vector2:
	if not reuse_aim: _sample_cornering()
	var weight := Vector2(FRONT_WEIGHT,1.0-FRONT_WEIGHT)
	var lean := _aim_lean
	# Air drag acts at the centre of mass and the driven rear tyres hold it at the road, so it
	# moves load from the front axle to the rear.
	var drag := DRAG_LINEAR*speed+_aim_drag
	var drag_shift := drag*COM_HEIGHT/WHEELBASE
	var limits := Vector2.ZERO
	var outer_excess := 0.0
	for axle in range(2):
		var axle_mass: float = mass*weight[axle]
		var axle_load: float = axle_mass*GRAVITY+_aim_down[axle]+(-drag_shift if axle==0 else drag_shift)
		var bias: float = GRIP*_aim_grip[axle]*(REAR_GRIP_BIAS if axle==1 else 1.0)
		# Cornering moves load to the outside wheel, ROLL_SHARE of it through this axle's springs
		# and anti-roll bar, and a more heavily loaded tyre grips less per newton of load.
		var accel: float = bias*axle_load/axle_mass
		var force := 0.0
		for pass_index in range(3):
			var shift: float = mass*accel*COM_HEIGHT/TRACK_WIDTH[axle]*ROLL_SHARE[axle]
			# Keep both wheel loads and the three iterations. Avoid building
			# a side array in every iteration for both steering and stability.
			var inner := maxf(0.0,axle_load*0.5-shift)
			var outer := maxf(0.0,axle_load*0.5+shift)
			var inner_force := bias*clampf(1.0-LOAD_SENSITIVITY*(inner/NOMINAL_LOAD-1.0),0.6,1.2)*inner
			var outer_force := bias*clampf(1.0-LOAD_SENSITIVITY*(outer/NOMINAL_LOAD-1.0),0.6,1.2)*outer
			force = inner_force+outer_force
			accel = force/axle_mass
			if axle==0: outer_excess = (outer_force-inner_force)/maxf(force,1.0)
		var friction: float = force/maxf(axle_load,1.0)
		var aero: float = friction*(axle_load-axle_mass*GRAVITY)/axle_mass
		# A curb's bevel leans the wheels about 4 degrees; anything under about 6 counts as flat.
		if lean<0.1: limits[axle] = friction*GRAVITY+aero
		else: limits[axle] = (friction*GRAVITY*cos(lean)+GRAVITY*sin(lean)+aero)/maxf(cos(lean)-friction*sin(lean),0.5)
	# The steered front tyres push across their own heading, so only the cosine of the lock
	# turns the car; in a tight, slow bend that lock is large. The sine pushes backward, harder on
	# the outside tyre, and that difference holds the nose out of the bend.
	var lock := limit_lock(limits)
	limits.x *= cos(lock)-outer_excess*sin(lock)*TRACK_WIDTH[0]*0.5/(WHEELBASE*(1.0-FRONT_WEIGHT))
	return limits

# The rear tyres' slip angle in radians while the car corners at the axle limits' lower value:
# the combined slip c where the tyre curve's force share c(2 - c) equals the rear's share used.
static func rear_slip_angle(limits: Vector2) -> float:
	var rear_use := clampf(minf(limits.x,limits.y)/maxf(limits.y,0.1),0.0,1.0)
	return (1.0-sqrt(1.0-rear_use))*PEAK_SLIP_ANGLE

# Steering angle in radians that holds the car at the axle limits' lower value at the current
# speed: the turn's own angle (wheelbase over radius) plus the front tyres' slip angle at
# STEER_PEAK of their peak, less the rear tyres' slip angle, which already points the car into
# the bend.
func limit_lock(limits: Vector2) -> float:
	var turn_angle := WHEELBASE*minf(limits.x,limits.y)/maxf(speed*speed,1.0)
	return clampf(STEER_PEAK*PEAK_SLIP_ANGLE+turn_angle-rear_slip_angle(limits),0.0,0.45)

# Steering angle of full lock in radians. With the steering aid, full lock holds the car at its
# cornering limit at this speed, so the front tyres work at their peak grip.
func steer_limit() -> float:
	if aids.steering: return maxf(limit_lock(axle_cornering()),0.05)
	return lerpf(0.45,0.10,clampf(speed/70.0,0,1))

# Steering command, as a share of full lock, for a computer driver aiming at a point bearing
# radians to the right of the car's heading. The wheels turn by the bearing over AIM_BEARING
# times the aim lock: the front tyres' peak slip angle plus the turn's own angle at the
# cornering limit, the reference the rivals' steering is tuned to. The command stops at full
# lock.
func aim_turn(bearing: float) -> float:
	if not aids.steering: return clampf(bearing/AIM_BEARING,-1.0,1.0)
	_paired_limits = native_wheels and not _corner.is_empty()
	var limits: Vector2
	if _paired_limits:
		_sample_cornering()
		_corner[Corner.MASS] = mass
		_corner[Corner.GRIP_F] = _aim_grip.x
		_corner[Corner.GRIP_R] = _aim_grip.y
		_corner[Corner.DOWN_F] = _aim_down.x
		_corner[Corner.DOWN_R] = _aim_down.y
		_corner[Corner.LEAN] = _aim_lean
		_corner[Corner.DRAG] = _aim_drag
		_corner[Corner.AIM_SPEED] = speed
		_corner[Corner.DRIVE_SPEED] = maxf(0,linear_velocity.dot(global_basis.z))
		if _has_corner_slot:
			_corner_slot[0] = _corner
			_corner = PackedFloat64Array()
			ClassDB.class_call_static(&"FormulaWheels",&"corner_slot",_corner_slot)
			_corner = _corner_slot[0]
			_corner_slot[0] = null
		else:
			_corner = ClassDB.class_call_static(&"FormulaWheels",&"corner_pair",_corner)
		limits = Vector2(_corner[Corner.AIM_F],_corner[Corner.AIM_R])
	else:
		limits = axle_cornering()
	aim_ready = true
	var aim_lock := minf(0.45,PEAK_SLIP_ANGLE+WHEELBASE*minf(limits.x,limits.y)/maxf(speed*speed,1.0))
	return clampf(bearing/AIM_BEARING*aim_lock/maxf(limit_lock(limits),0.05),-1.0,1.0)

# Fused track.road() + to_local() + atan2() + corner_pair() in native C++.
# Returns full-precision steer command; stores bearing error in _aim_error.
func aim_turn_at(s_aim: float, lane_aim: float) -> float:
	_paired_limits = true
	_sample_cornering()
	var xf := global_transform
	var b := xf.basis
	_corner[Corner.MASS] = mass
	_corner[Corner.GRIP_F] = _aim_grip.x
	_corner[Corner.GRIP_R] = _aim_grip.y
	_corner[Corner.DOWN_F] = _aim_down.x
	_corner[Corner.DOWN_R] = _aim_down.y
	_corner[Corner.LEAN] = _aim_lean
	_corner[Corner.DRAG] = _aim_drag
	_corner[Corner.AIM_SPEED] = speed
	_corner[Corner.DRIVE_SPEED] = maxf(0,linear_velocity.dot(b.z))
	_corner[Corner.AIM_S] = s_aim
	_corner[Corner.AIM_LANE] = lane_aim
	_corner[Corner.POS_X] = xf.origin.x
	_corner[Corner.POS_Y] = xf.origin.y
	_corner[Corner.POS_Z] = xf.origin.z
	_corner[Corner.BX_X] = b.x.x
	_corner[Corner.BX_Y] = b.x.y
	_corner[Corner.BX_Z] = b.x.z
	_corner[Corner.BY_X] = b.y.x
	_corner[Corner.BY_Y] = b.y.y
	_corner[Corner.BY_Z] = b.y.z
	_corner[Corner.BZ_X] = b.z.x
	_corner[Corner.BZ_Y] = b.z.y
	_corner[Corner.BZ_Z] = b.z.z
	_corner_slot[0] = _corner
	_corner = PackedFloat64Array()
	ClassDB.class_call_static(&"FormulaWheels",&"aim_corner_slot",_corner_slot)
	_corner = _corner_slot[0]
	_corner_slot[0] = null
	_aim_error = _corner[Corner.AIM_ERROR]
	var limits := Vector2(_corner[Corner.AIM_F],_corner[Corner.AIM_R])
	aim_ready = true
	var aim_lock := minf(0.45,PEAK_SLIP_ANGLE+WHEELBASE*minf(limits.x,limits.y)/maxf(speed*speed,1.0))
	return clampf(_aim_error/AIM_BEARING*aim_lock/maxf(limit_lock(limits),0.05),-1.0,1.0)

# Velocity change summed over the last HIT_TICKS ticks of a contact turns into damage as the
# sum grows; a sum that stops growing fades so a second hit soon after counts again.
func sense_hits() -> void:
	# Most cars have no contact manifold. Still advance the damage
	# history and let the previous hit decay on those ticks.
	var state := PhysicsServer3D.body_get_direct_state(get_rid()) if get_contact_count()>0 else null
	var contacts := 0
	var point := Vector3.ZERO
	var normal := Vector3.ZERO
	var other: Object = null
	if state!=null:
		for k in range(state.get_contact_count()):
			var body := state.get_contact_collider_object(k)
			if body is RigidBody3D or is_barrier(body):
				contacts += 1
				point += state.get_contact_local_position(k)
				normal += state.get_contact_local_normal(k)
				other = body
	hit_slot = (hit_slot+1)%HIT_TICKS
	hit_ring[hit_slot] = contact_change() if contacts>0 else Vector3.ZERO
	# A car sliding along a wall touches it in flickers, so each touch fades over about 0.15 s.
	rub = maxf(0.0,rub-0.11)
	if contacts>0 and absf(normal.normalized().dot(global_transform.basis.y))<0.6: rub = maxf(rub,smoothstep(2.0,28.0,speed))
	if contacts==0:
		hit_peak *= 0.7
		return
	var total := Vector3.ZERO
	for v in hit_ring: total += v
	var size := total.length()
	if size<=hit_peak:
		hit_peak = maxf(size,hit_peak*0.7)
		return
	var before := hit_peak
	hit_peak = size
	hardest_hit = maxf(hardest_hit,size)
	# The contact normal says which face was hit; friction along a wall would mislead the
	# velocity change's own direction.
	var push := normal if normal.length_squared()>0.01 else total
	aim_ready = false
	take_hit(to_local(point/contacts),global_transform.basis.inverse()*push,before,size,other)

# Share of a part destroyed as a hit grows from before to size m/s; curve is (start, span).
static func dose(before: float, size: float, curve: Vector2) -> float:
	return (maxf(0.0,size-curve.x)-maxf(0.0,before-curve.x))/curve.y

# A hit growing from before to size m/s at a point in car space, pushing the car along push
# (car space). Hits on the nose and tail break the wings, then the suspension; hits on the
# side bend the nearest wheel's suspension, can cut its tyre, or break the floor and cooling.
func take_hit(at: Vector3, push: Vector3, before: float, size: float, other: Object) -> void:
	# Soft barriers dissipate part of the impact before it reaches the car.
	if boundaries!=null and other is StaticBody3D and other.is_in_group(BARRIER_GROUP) and absf(lane)>boundaries.wall_at(s,lane)-3.5:
		var keep := boundaries.at(s,lane).wall_keep
		before *= keep
		size *= keep
	last_hit = size
	last_hit_at = global_transform*at
	if not retired.is_empty(): return
	if size>=ACCIDENT_HIT: retire("accident")
	if absf(push.z)>=absf(push.x):
		var nose := push.z<0.0
		if nose: front_wing = minf(1.0,front_wing+dose(before,size,FRONT_WING_HIT))
		else: rear_wing = minf(1.0,rear_wing+dose(before,size,REAR_WING_HIT))
		var bent := dose(before,size,NOSE_SUSPENSION_HIT if nose else TAIL_SUSPENSION_HIT)
		if bent>0.0:
			var first := 0 if nose else 2
			if at.x>-0.35: bend(first,bent)
			if at.x<0.35: bend(first+1,bent)
	else:
		# The car is pushed away from the side that was hit; +X is the car's left.
		var left := at.x>0.3 or (absf(at.x)<=0.3 and push.x<0.0)
		var corner := -1
		if at.z>1.0: corner = 0 if left else 1
		elif at.z<-1.0: corner = 2 if left else 3
		if corner<0:
			floor_damage = minf(1.0,floor_damage+dose(before,size,FLOOR_HIT))
			cooling = minf(1.0,cooling+dose(before,size,COOLING_HIT))
			if power_unit: ers_fault = minf(1.0,ers_fault+dose(before,size,ERS_HIT))
		else:
			bend(corner,dose(before,size,WHEEL_HIT))
			if corner<2: front_wing = minf(1.0,front_wing+dose(before,size,ENDPLATE_HIT))
			var start := PUNCTURE_CAR_START if other is RigidBody3D else PUNCTURE_BARRIER_START
			if not punctured[corner] and damage_rng.randf()<dose(before,size,Vector2(start,PUNCTURE_SPAN)):
				punctured[corner] = true
	for i in range(4):
		if suspension[i]>=1.0: retire("suspension")
	if ers_fault>=1.0: retire("ERS")
	show_wings()

func bend(corner: int, amount: float) -> void:
	if amount<=0.0: return
	suspension[corner] = minf(1.0,suspension[corner]+amount)
	toe[corner] = (TOE if corner%2==0 else -TOE)*suspension[corner]

# A damaged wing sags to one side; a broken one is gone.
func show_wings() -> void:
	if front_wing_part.visible and front_wing>=WING_LOST: part_lost.emit(front_wing_part.global_position)
	if rear_wing_part.visible and rear_wing>=WING_LOST: part_lost.emit(rear_wing_part.global_position)
	front_wing_part.visible = front_wing<WING_LOST
	front_wing_part.rotation = ReplayBody.wing_sag(true,front_wing)
	rear_wing_part.visible = rear_wing<WING_LOST
	rear_wing_part.rotation = ReplayBody.wing_sag(false,rear_wing)
	show_far_body()

# How the car looks at this moment, for a replay to show again: wing damage, brake glow, brake
# light, tyre compound, then each wheel's drop, steer and turn. ReplayBody.pose() reads it.
const LOOK_FLOATS := 17
# The network keeps the original 17 values. Replays also store lift, a
# hidden-wheel bit mask and four lateral offsets from the wheel guns.
const REPLAY_FLOATS := LOOK_FLOATS+6

func write_replay_look(state: PackedFloat32Array, offset: int) -> void:
	write_look(state,offset)
	var start := offset+LOOK_FLOATS
	state[start] = service_lift
	var hidden := 0
	if service_lift>0.0:
		for i in 4:
			if not spin_nodes[i].visible: hidden |= 1<<i
			state[start+2+i] = spin_nodes[i].position.x
	state[start+1] = hidden

# Metres from the camera within which the wheels are seen to turn.
const SPIN_SEEN := 110.0

func write_look(state: PackedFloat32Array, offset := 0) -> void:
	state[offset] = front_wing
	state[offset+1] = rear_wing
	state[offset+2] = wheel_finish.glow
	state[offset+3] = 1.0 if rear_lamp.material_override==lamp_on else 0.0
	state[offset+4] = compound
	for i in range(4):
		var base := 5+i*3
		state[offset+base] = wheel_nodes[i].position.y
		state[offset+base+1] = wheel_nodes[i].rotation.y
		state[offset+base+2] = turned[i]

func look() -> PackedFloat32Array:
	var state := PackedFloat32Array()
	state.resize(LOOK_FLOATS)
	write_look(state)
	return state

# The car's state at a moment of the session clock, for a car drawn on another computer: where it
# is, how it moves, how it looks and what its engine and pedals are doing.
func snapshot(time: float) -> Dictionary:
	return {"time":time,"pose":global_transform,"velocity":linear_velocity,"angular":angular_velocity,
		"look":look(),"rpm":rpm,"gear":gear,"throttle":gas,"brake":brake_pedal,"steer":wheel_angle}

# Puts the car where a snapshot says, for a car driven on another computer, when it is far from
# there; otherwise it chases the snapshots (chase()). Its sounds, lights, wings and wheels follow
# the snapshot; its own physics, damage and tyre model do not run.
func follow(state: Dictionary) -> void:
	global_transform = state.pose
	linear_velocity = state.velocity
	angular_velocity = state.angular
	show_state(state)

# How a car driven on another computer moves here when it can be pushed: it takes the speed and
# turning it has there, plus whatever brings it back to where it is there, a 1/CHASE_RATE
# second correction. A bump from a car on this computer moves it, and both cars share the
# push as two cars would; it then returns to its place. More than CHASE_SNAP metres off, as
# after a recovery there, it is put straight there.
const CHASE_RATE := 8.0
const CHASE_SNAP := 4.0

func chase(state: Dictionary) -> void:
	var pose: Transform3D = state.pose
	if global_position.distance_to(pose.origin)>CHASE_SNAP:
		follow(state)
		reset_physics_interpolation()
		return
	linear_velocity = (state.velocity as Vector3)+(pose.origin-global_position)*CHASE_RATE
	var turn := (pose.basis.get_rotation_quaternion()*global_basis.get_rotation_quaternion().inverse()).normalized()
	if turn.w<0.0: turn = -turn
	var angle := turn.get_angle()
	var axis := turn.get_axis() if angle>0.0001 else Vector3.UP
	angular_velocity = (state.angular as Vector3)+axis*angle*CHASE_RATE
	show_state(state)

# Sounds, lights, wings and wheels as a snapshot shows them.
func show_state(state: Dictionary) -> void:
	last_velocity = linear_velocity
	own_change = Vector3.ZERO
	rub = 0.0
	speed = maxf(0.0,(state.velocity as Vector3).dot(global_transform.basis.z))
	rpm = state.rpm
	gear = state.gear
	gas = state.throttle
	delivered_load = gas
	brake_pedal = state.brake
	wheel_angle = state.steer
	Steering.turn(steering,wheel_angle)
	var shown: PackedFloat32Array = state.look
	front_wing = shown[0]
	rear_wing = shown[1]
	show_wings()
	wheel_finish.glow = shown[2]
	rear_lamp.material_override = lamp_on if shown[3]>0.5 else lamp_off
	if int(shown[4])!=compound:
		compound = int(shown[4])
		wheel_finish.stripe = Tyres.COLOURS[compound]
	for i in range(4):
		var k := 5+i*3
		wheel_nodes[i].position.y = shown[k]
		if i<2:
			wheel_nodes[i].rotation.y = shown[k+1]
			update_wishbones(i)
		turned[i] = shown[k+2]
		spin_nodes[i].rotation.x = turned[i]
		# Rolling with the road, so the engine sound and a handover to this computer start smoothly.
		spin[i] = speed/WHEEL_RADIUS

# Hidden batch sources are local poses only. Stop the car's movement from
# invalidating every descendant transform. Godot normally converts the pose
# on a top_level change, so restore the local coordinates in both directions.
static func _batch_source(part: Node3D, enabled: bool) -> void:
	var local := part.transform
	part.top_level = enabled
	part.transform = local
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF if enabled else Node.PHYSICS_INTERPOLATION_MODE_INHERIT

func set_parts_batched(enabled: bool) -> void:
	if _parts_batched==enabled: return
	_parts_batched = enabled
	var layer := 0 if enabled else 1
	var tire_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Batched parts use the car's interpolated pose and the current hub
	# coordinates. Their hidden source nodes need no separate interpolation.
	for hub in wheel_nodes: _batch_source(hub,enabled)
	for spinner in spin_nodes:
		var tire := spinner.get_child(0) as MeshInstance3D
		var rim := spinner.get_child(1) as MeshInstance3D
		# Batch transforms come from the interpolated car pose and local
		# hubs. Suppress duplicate render instances, keeping pit animations.
		tire.visible = not enabled
		rim.visible = not enabled
		tire.layers = layer
		tire.cast_shadow = tire_shadow
		rim.layers = layer
	for link in wishbones:
		_batch_source(link,enabled)
		link.layers = layer
		link.visible = not enabled
	if rear_lamp!=null:
		_batch_source(rear_lamp,enabled)
		rear_lamp.layers = layer
		rear_lamp.visible = not enabled

# Replays own their visual parts and follow the replay body's transform.
func replay_body() -> ReplayBody:
	var body := ReplayBody.new()
	body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	body.wheel_finish.stripe = wheel_finish.stripe
	body.wheel_finish.glow = wheel_finish.glow
	body.lamp_on = lamp_on
	body.lamp_off = lamp_off
	body.wheels.resize(4)
	body.spinners.resize(4)
	body.links.resize(wishbones.size())
	for part in get_children():
		if not ((part is VisualInstance3D and not part is Label3D) or part.get_class()=="Node3D"): continue
		# The exhaust flash belongs to the live car only.
		if part==exhaust_flash or part==far_body or part==body_shadow or part==intact_body: continue
		var copy: Node3D = part.duplicate()
		if copy.top_level: _batch_source(copy,false)
		body.add_child(copy)
		if part==shell:
			body.steering = copy.get_child(steering.get_index())
			body.steering.material_override = steering.material_override.duplicate()
		elif part==front_wing_part: body.front_wing = copy
		elif part==rear_wing_part: body.rear_wing = copy
		elif part==rear_lamp:
			body.lamp = copy
			body.lamp.visibility_range_end = 0.0
			body.lamp.show()
			body.lamp.layers = 1
		elif part is MeshInstance3D and wishbones.has(part):
			copy.show()
			copy.layers = 1
			copy.visibility_range_end = 0.0
			body.links[wishbones.find(part)] = copy
		elif wheel_nodes.has(part):
			var i := wheel_nodes.find(part)
			body.wheels[i] = copy
			body.spinners[i] = copy.get_child(0)
			var copy_tire: MeshInstance3D = body.spinners[i].get_child(0)
			var copy_rim: MeshInstance3D = body.spinners[i].get_child(1)
			copy_tire.show()
			copy_rim.show()
			copy_tire.layers = 1
			copy_tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			copy_tire.visibility_range_end = 0.0
			copy_rim.visibility_range_end = 0.0
			copy_rim.layers = 1
			copy_rim.material_override = body.wheel_finish
	# The replay's cameras zoom in from far away, so its copies are always drawn in parts.
	for piece: GeometryInstance3D in [body.steering.get_parent(),body.front_wing,body.rear_wing]:
		piece.layers = 1
		piece.visibility_range_end = 0.0
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# A replay may be opened while the source car is on the jacks.
	body.lift = service_lift
	return body

class ReplayBody extends Node3D:
	var lift := 0.0
	var steering: MeshInstance3D
	var front_wing: Node3D
	var rear_wing: Node3D
	var lamp: MeshInstance3D
	var lamp_on: Material
	var lamp_off: Material
	var wheels: Array[Node3D] = []
	var spinners: Array[Node3D] = []
	var links: Array[Node3D] = []
	var wheel_finish := WheelFinish.new()

	# Shows the car as look() recorded it, blending two moments by share.
	func pose(a: PackedFloat32Array, b: PackedFloat32Array, share: float, offset := 0) -> void:
		var start := offset+LOOK_FLOATS
		var next_lift := lerpf(a[start],b[start],share)
		if next_lift!=lift:
			for piece in [steering.get_parent(),front_wing,rear_wing,lamp]:
				piece.position.y += next_lift-lift
			lift = next_lift
		var hidden := int(a[start+1])
		var front := lerpf(a[offset],b[offset],share)
		var rear := lerpf(a[offset+1],b[offset+1],share)
		Steering.turn(steering,lerpf(a[offset+6],b[offset+6],share))
		front_wing.visible = a[offset]<WING_LOST
		front_wing.rotation = wing_sag(true,front)
		rear_wing.visible = a[offset+1]<WING_LOST
		rear_wing.rotation = wing_sag(false,rear)
		wheel_finish.glow = lerpf(a[offset+2],b[offset+2],share)
		lamp.material_override = lamp_on if a[offset+3]>0.5 else lamp_off
		wheel_finish.stripe = Tyres.COLOURS[int(a[offset+4])]
		for i in range(4):
			var k := offset+5+i*3
			wheels[i].position.y = lerpf(a[k],b[k],share)
			if i<2:
				wheels[i].rotation.y = lerpf(a[k+1],b[k+1],share)
				for arm in range(2): links[i*2+arm].transform = wishbone(wheels[i].position,arm)
			spinners[i].visible = (hidden & (1<<i))==0
			# Unused ring-buffer offsets may belong to an earlier stop.
			var x0 := a[start+2+i] if a[start]>0.0 else 0.0
			var x1 := b[start+2+i] if b[start]>0.0 else 0.0
			spinners[i].position.x = lerpf(x0,x1,share)
			spinners[i].rotation.x = lerp_angle(a[k+2],b[k+2],share)

	# Shared with the car itself, so the copy bends the same way.
	static func wing_sag(front: bool, damage: float) -> Vector3:
		return Vector3(0.06*damage,0,0.14*damage) if front else Vector3(-0.08*damage,0,-0.12*damage)

	static func wishbone(hub: Vector3, arm: int) -> Transform3D:
		var inner := Vector3(signf(hub.x)*0.15,0.42,hub.z-0.42+arm*0.65)
		var outer := hub+Vector3(-signf(hub.x)*0.13,0.06,0)
		var axis := outer-inner
		return Transform3D(Basis.looking_at(axis.normalized(),Vector3.UP).scaled_local(Vector3(1,1,axis.length())),(inner+outer)*0.5)

func drive(turn_right: float, throttle: float, pedal: float, dt: float, reuse_aim := false, cam_dist_sq := 0.0, precast_rays: PackedFloat64Array = PackedFloat64Array(), car_index := -1) -> void:
	var previous_speed := speed
	sense_hits()
	if not retired.is_empty(): throttle = 0.0
	var applied := Vector3.ZERO
	var body_pose := global_transform
	var frame := body_pose.basis
	var forward := frame.z
	var left := frame.x
	var up := frame.y
	var velocity := linear_velocity
	var forward_speed := velocity.dot(forward)
	speed = maxf(0,forward_speed)
	impact = move_toward(impact,0.0,dt*4.0)
	body_slip = 0.0
	if forward_speed>3.0:
		body_slip = atan2(velocity.dot(left),forward_speed)
	if dt>0.0:
		var change := (velocity-last_velocity)/dt
		long_accel = clampf(change.dot(forward),-80.0,80.0)
		lateral_accel = clampf(change.dot(left),-80.0,80.0)
	last_velocity = velocity
	has_last_velocity = true
	gas = throttle
	brake_pedal = pedal
	# The steering aid's lock and the stability aid's grip ceiling both come from the cornering
	# limits at this tick's speed; nothing they depend on changes in between, so they are worked
	# out once for both.
	var steering_aid: bool = aids.steering
	var stability_aid: bool = aids.stability
	var limits := Vector2.ZERO
	var used_limits: bool = steering_aid or (stability_aid and speed>5.0)
	if used_limits:
		# Steering sampled the same airflow, banking and tyres before the speed
		# update. The paired solve evaluated load transfer at both speeds.
		# Hits and repositioning invalidate the sample, as does aquaplaning.
		var reuse := reuse_aim and aim_ready and (not _aim_standing_water or maxf(speed,previous_speed)<=Tyres.AQUAPLANE_SPEED[compound])
		if reuse and _paired_limits and speed==_corner[Corner.DRIVE_SPEED] and mass==_corner[Corner.MASS]:
			limits = Vector2(_corner[Corner.DRIVE_F],_corner[Corner.DRIVE_R])
		else:
			limits = axle_cornering(reuse)
	_paired_limits = false
	var target := -turn_right*(maxf(limit_lock(limits),0.05) if steering_aid else steer_limit())
	if stability_aid and absf(body_slip)>0.06:
		# Steer toward the direction of travel once the car slides beyond about 3.4 degrees.
		target += (body_slip-signf(body_slip)*0.06)*0.9
	wheel_angle = move_toward(wheel_angle,clampf(target,-0.5,0.5),dt*2.4)
	shift(dt)
	if active_aero: move_flaps(throttle,pedal,dt)
	var command := throttle
	if stability_aid and absf(body_slip)>0.10:
		command *= clampf(1.0-(absf(body_slip)-0.10)*6.0,0.0,1.0)
	# The stability aid compares the yaw rate with the rate the steering asks for, capped by
	# grip, and brakes the outside front wheel when the car rotates faster than that.
	_corrective_brakes.fill(0.0)
	if stability_aid and speed>5.0:
		var yaw := angular_velocity.dot(up)
		var grip_accel := minf(limits.x,limits.y)
		var wanted := clampf(speed*wheel_angle/WHEELBASE,-grip_accel/speed,grip_accel/speed)
		var excess := 0.0
		if yaw>0: excess = yaw-maxf(wanted,0.0)
		else: excess = -yaw+minf(wanted,0.0)
		if excess>0.05:
			var torque := minf(STABILITY_BRAKE,(excess-0.05)*STABILITY_GAIN)
			# Yawing left (positive) is slowed by the right front wheel, and the reverse.
			_corrective_brakes[1 if yaw>0 else 0] = torque
			command *= clampf(1.0-(excess-0.05)*3.0,0.0,1.0)
	var centre := body_pose*center_of_mass
	bump = maxf(0.0,bump-dt*9.0)
	var used_precast := false
	if car_index>=0 and not precast_rays.is_empty() and precast_rays[WR.ACTIVE+car_index]!=0.0:
		var pi := WR.POS+car_index*3
		if body_pose.origin.x==precast_rays[pi] and body_pose.origin.y==precast_rays[pi+1] and body_pose.origin.z==precast_rays[pi+2]:
			used_precast = true
			var wi := car_index*4
			if native_wheels:
				bump = precast_rays[WR.BUMP_OUT+car_index]
				# The grid solve has already rounded spring lengths and clamped
				# loads after anti-roll. Apply support in the same wheel order.
				for i in range(4):
					var vi := (wi+i)*3
					wheel_grounded[i] = precast_rays[WR.HIT+wi+i]!=0.0
					wheel_contact[i] = Vector3(precast_rays[WR.CONTACT+vi],precast_rays[WR.CONTACT+vi+1],precast_rays[WR.CONTACT+vi+2])
					wheel_normal[i] = Vector3(precast_rays[WR.NORMAL+vi],precast_rays[WR.NORMAL+vi+1],precast_rays[WR.NORMAL+vi+2])
					_spring_lengths[i] = precast_rays[WR.LENGTH+wi+i]
					spring[i] = _spring_lengths[i]
					loads[i] = precast_rays[WR.LOAD+wi+i]
					if wheel_grounded[i]:
						var support := up*loads[i]
						apply_force(support,frame*MOUNTS[i])
						applied += support
			else:
				for i in range(4):
					var vi := (wi+i)*3
					if precast_rays[WR.HIT+wi+i]==0.0:
						loads[i] = 0.0
						wheel_grounded[i] = false
						wheel_contact[i] = Vector3.ZERO
						wheel_normal[i] = up
						_spring_lengths[i] = SPRING_LENGTH
						continue
					var mount := body_pose*MOUNTS[i]
					var contact := Vector3(precast_rays[WR.CONTACT+vi],precast_rays[WR.CONTACT+vi+1],precast_rays[WR.CONTACT+vi+2])
					wheel_grounded[i] = true
					wheel_contact[i] = contact
					wheel_normal[i] = Vector3(precast_rays[WR.NORMAL+vi],precast_rays[WR.NORMAL+vi+1],precast_rays[WR.NORMAL+vi+2])
					_spring_lengths[i] = maxf(0.0,mount.distance_to(contact)-WHEEL_RADIUS)
					var rate := FRONT_SPRING if i<2 else REAR_SPRING
					var length := _spring_lengths[i]
					var closing := (spring[i]-length)/dt
					bump = maxf(bump,smoothstep(0.35,2.6,closing))
					var force := rate*(SPRING_LENGTH-length)+closing*(BUMP_DAMPING if closing>0 else REBOUND_DAMPING)
					if length<BUMP_STOP_LENGTH: force += BUMP_STOP_RATE*(BUMP_STOP_LENGTH-length)
					loads[i] = force
				for axle in range(0,4,2):
					if wheel_grounded[axle] and wheel_grounded[axle+1]:
						var roll := (_spring_lengths[axle]-_spring_lengths[axle+1])*(FRONT_ANTI_ROLL if axle==0 else REAR_ANTI_ROLL)
						loads[axle] -= roll
						loads[axle+1] += roll
	if not used_precast:
		var ray_drop := up*(SPRING_LENGTH+WHEEL_RADIUS)
		var space := get_world_3d().direct_space_state
		for i in range(4):
			var mount := body_pose*MOUNTS[i]
			wheel_ray.from = mount
			wheel_ray.to = mount-ray_drop
			var hit := space.intersect_ray(wheel_ray)
			if native_wheels:
				_suspension[S.PREVIOUS+i] = spring[i]
				_suspension[S.DISTANCE+i] = -1.0
			if hit.is_empty():
				loads[i] = 0.0
				wheel_grounded[i] = false
				wheel_contact[i] = Vector3.ZERO
				wheel_normal[i] = up
				_spring_lengths[i] = SPRING_LENGTH
				continue
			var contact: Vector3 = hit.position
			wheel_grounded[i] = true
			wheel_contact[i] = contact
			wheel_normal[i] = hit.normal
			if native_wheels:
				_suspension[S.DISTANCE+i] = mount.distance_to(contact)
				continue
			_spring_lengths[i] = maxf(0.0,mount.distance_to(contact)-WHEEL_RADIUS)
			# Read back the rounded spring length before computing the damper load.
			var rate := FRONT_SPRING if i<2 else REAR_SPRING
			var length := _spring_lengths[i]
			var closing := (spring[i]-length)/dt
			bump = maxf(bump,smoothstep(0.35,2.6,closing))
			var force := rate*(SPRING_LENGTH-length)+closing*(BUMP_DAMPING if closing>0 else REBOUND_DAMPING)
			if length<BUMP_STOP_LENGTH: force += BUMP_STOP_RATE*(BUMP_STOP_LENGTH-length)
			loads[i] = force
		if native_wheels:
			_suspension[S.DT] = dt
			_suspension[S.BUMP] = bump
			_suspension = ClassDB.class_call_static(&"FormulaWheels",&"suspension",_suspension)
			bump = _suspension[S.BUMP]
			for i in range(4):
				_spring_lengths[i] = _suspension[S.LENGTH+i]
				loads[i] = _suspension[S.LOAD+i]
		else:
			for axle in range(0,4,2):
				if wheel_grounded[axle] and wheel_grounded[axle+1]:
					var roll := (_spring_lengths[axle]-_spring_lengths[axle+1])*(FRONT_ANTI_ROLL if axle==0 else REAR_ANTI_ROLL)
					loads[axle] -= roll
					loads[axle+1] += roll
	if not (used_precast and native_wheels):
		for i in range(4):
			spring[i] = _spring_lengths[i]
			loads[i] = maxf(0.0,loads[i])
			if wheel_grounded[i]:
				var support := up*loads[i]
				apply_force(support,frame*MOUNTS[i])
				applied += support
	# Air. Each axle's ride height is compared with where its springs settle on a straight at
	# this speed, under its share of the weight and of the downforce.
	var native_contacts := used_precast and native_wheels and _has_contact_slot and dt>0.0
	var native_aero := native_contacts and _has_aero_slot
	if native_aero:
		# Capture damage before this tick's kerb strikes. The force calls
		# remain between spring support and the first tyre force.
		if mass!=_cached_mass:
			_cached_mass = mass
			_tyres[T.MASS] = mass
		if downforce_scale!=_cached_df_scale:
			_cached_df_scale = downforce_scale
			_tyres[T.DF_SCALE] = downforce_scale
		if air_density!=_cached_density:
			_cached_density = air_density
			_tyres[T.DENSITY] = air_density
		_tyres[T.WAKE] = wake
		_tyres[T.TOW] = tow
		_tyres[T.FLAP] = flap
		_tyres[T.FLOOR_DAMAGE] = floor_damage
		_tyres[T.FRONT_DAMAGE] = front_wing
		_tyres[T.REAR_DAMAGE] = rear_wing
		if drag_scale!=_cached_drag_scale:
			_cached_drag_scale = drag_scale
			_tyres[T.DRAG_SCALE] = drag_scale
		_tyres[T.WIND] = wind.x
		_tyres[T.WIND+1] = wind.y
		_tyres[T.WIND+2] = wind.z
	else:
		var air := velocity-wind
		var airspeed := air.dot(forward)
		var downforce := DOWNFORCE*downforce_scale*air_density*(1.0-wake)*aero_downforce_share()*airspeed*airspeed
		var heights := Vector2.ZERO
		for axle in range(2):
			var settled := SPRING_LENGTH
			if axle==0: settled -= (mass*GRAVITY*FRONT_WEIGHT+downforce*DOWNFORCE_FRONT_SHARE)*0.5/FRONT_SPRING
			else: settled -= (mass*GRAVITY*(1.0-FRONT_WEIGHT)+downforce*(1.0-DOWNFORCE_FRONT_SHARE))*0.5/REAR_SPRING
			var wheels := 0
			var total := 0.0
			for i in range(axle*2,axle*2+2):
				if wheel_grounded[i]:
					wheels += 1
					total += _spring_lengths[i]
			heights[axle] = total/wheels-settled if wheels>0 else 0.0
		aero_scale = clampf(1.0-RIDE_GAIN*(heights.x+heights.y)*0.5,1.0-RIDE_LIMIT,1.0+RIDE_LIMIT)
		aero_front = DOWNFORCE_FRONT_SHARE+clampf(PITCH_SHIFT*(heights.y-heights.x),-PITCH_LIMIT,PITCH_LIMIT)-WAKE_BALANCE*wake
		downforce *= aero_scale*(1.0-FLOOR_DOWNFORCE*floor_damage)
		# A damaged wing loses its end's downforce; the balance moves toward the other end.
		var nose_force := -up*downforce*aero_front*front_downforce_keep()
		var tail_force := -up*downforce*(1.0-aero_front)*rear_downforce_keep()
		apply_force(nose_force,frame*Vector3(0,0.3,MOUNTS[0].z))
		apply_force(tail_force,frame*Vector3(0,0.3,MOUNTS[2].z))
		var drag_keep := 1.0-FRONT_WING_DRAG*front_wing-REAR_WING_DRAG*rear_wing
		var drag := -velocity*DRAG_LINEAR-air*air.length()*DRAG_SQUARE*drag_scale*air_density*(1.0-tow)*drag_keep*aero_drag_share()
		apply_central_force(drag)
		applied += nose_force+tail_force+drag
	# Tyres. Wheel spin is integrated in substeps; body forces are their average.
	var across_road := road_right if road_right!=Vector3.ZERO else -left
	var ratio := gear_ratio(gear)
	var steps := SUBSTEPS
	var h := dt/steps
	var rear_inertia := WHEEL_INERTIA+ENGINE_INERTIA*ratio*ratio*0.5
	var rotation_rate := angular_velocity
	var dry_road := wetness==0.0 and line_wetness==0.0
	var with_film := surface_map!=null and (not dry_road or surface_map.has_dirt)
	var inner_edge := road_profile.clearance_at(s) if road_profile!=null else road_half_width
	var steered := forward if wheel_angle==0.0 else forward*cos(wheel_angle)+left*sin(wheel_angle)
	var sample_dry := native_contacts and _has_dry_slot and dry_road and surface_map!=null and not with_film
	var dry_mask := 0
	if native_contacts:
		_tyres[T.RAY_CAR] = car_index
		_tyres[T.CENTRE] = centre.x
		_tyres[T.CENTRE+1] = centre.y
		_tyres[T.CENTRE+2] = centre.z
		_tyres[T.VELOCITY] = velocity.x
		_tyres[T.VELOCITY+1] = velocity.y
		_tyres[T.VELOCITY+2] = velocity.z
		_tyres[T.ROTATION_RATE] = rotation_rate.x
		_tyres[T.ROTATION_RATE+1] = rotation_rate.y
		_tyres[T.ROTATION_RATE+2] = rotation_rate.z
	var has_toe: bool = toe[0]!=0.0 or toe[1]!=0.0 or toe[2]!=0.0 or toe[3]!=0.0
	var fast_dry: bool = sample_dry and native_aero and not has_toe and wheel_grounded[0] and wheel_grounded[1] and wheel_grounded[2] and wheel_grounded[3] and absf(lane)<inner_edge-2.8 and not (punctured[0] or punctured[1] or punctured[2] or punctured[3])
	if fast_dry:
		dry_mask = 15
		if not _was_fast_dry:
			wheel_surface.fill(ROAD)
			kerb_roughness.fill(0.0)
			kerb_kind.fill(0)
			wheel_water.fill(0.0)
			on_paint.fill(0)
			deep_gravel = [false,false,false,false]
			riding_ridge = [false,false,false,false]
			_was_fast_dry = true
		_tyres[T.FAST_DRY] = 1.0
		_tyres[T.CAR_S] = s
		_tyres[T.CAR_LANE] = lane
		_tyres[T.ROAD_RIGHT] = road_right.x
		_tyres[T.ROAD_RIGHT+1] = road_right.y
		_tyres[T.ROAD_RIGHT+2] = road_right.z
		_tyres[T.ACROSS_ROAD] = across_road.x
		_tyres[T.ACROSS_ROAD+1] = across_road.y
		_tyres[T.ACROSS_ROAD+2] = across_road.z
		_tyres[T.STEERED] = steered.x
		_tyres[T.STEERED+1] = steered.y
		_tyres[T.STEERED+2] = steered.z
		_tyres[T.FORWARD_AXIS] = forward.x
		_tyres[T.FORWARD_AXIS+1] = forward.y
		_tyres[T.FORWARD_AXIS+2] = forward.z
		for i in range(4):
			_tyres[T.GRIP_MUL+i] = _tread_factor[i] if used_limits and _tread_water[i]==0.0 else tread_factor(i,0.0)
	else:
		_was_fast_dry = false
		if native_wheels: _tyres[T.FAST_DRY] = 0.0
		for i in range(4):
			if not wheel_grounded[i]:
				_long_speed[i] = 0.0
				_side_speed[i] = 0.0
				wheel_slide[i] = 0
				surface_grip[i] = 1.0
				_peak_grip[i] = 0.0
				_rolling_resistance[i] = 0.0
				continue
			var heading := steered if i<2 else forward
			if has_toe and toe[i]!=0.0:
				var angle := (wheel_angle if i<2 else 0.0)+toe[i]
				heading = forward if angle==0.0 else forward.rotated(up,angle)
			if native_contacts:
				var axis := T.HEADING+i*3
				_tyres[axis] = heading.x
				_tyres[axis+1] = heading.y
				_tyres[axis+2] = heading.z
			else:
				var n := wheel_normal[i]
				var wf := (heading-n*heading.dot(n)).normalized()
				var wl := n.cross(wf)
				_axis_forward[i] = wf
				_axis_left[i] = wl
				var point_velocity := velocity+rotation_rate.cross(wheel_contact[i]-centre)
				_long_speed[i] = point_velocity.dot(wf)
				_side_speed[i] = point_velocity.dot(wl)
			# The wheel's distance from the centreline is measured across the road, so it stays
			# right when the car is sliding sideways.
			var offset := wheel_contact[i]-body_pose.origin
			var signed_lane := lane+offset.dot(across_road)
			var wheel_lane := absf(signed_lane)
			var station := s+offset.x*road_right.z-offset.z*road_right.x
			contact_station[i] = station
			_rolling_resistance[i] = (ROLLING_RESISTANCE+(PUNCTURE_DRAG if punctured[i] else 0.0))*loads[i]
			wheel_surface[i] = ROAD
			kerb_roughness[i] = 0.0
			kerb_kind[i] = 0
			deep_gravel[i] = false
			# Plain dry road, safely inside the narrowest edge. Only the
			# interpolated rubber channels are needed. Keep every edge, paint,
			# wet and soil contact on the existing surface classification path.
			if sample_dry and wheel_lane<inner_edge-0.13:
				dry_mask |= 1<<i
				_tyres[T.STATION+i] = station
				_tyres[T.LANE+i] = signed_lane
				wheel_water[i] = 0.0
				on_paint[i] = 0
				riding_ridge[i] = false
				_tyres[T.ROLL_RES+i] = _rolling_resistance[i]
				_tyres[T.GRIP_MUL+i] = _tread_factor[i] if used_limits and _tread_water[i]==0.0 else tread_factor(i,0.0)
				continue
			# Only edge contacts need the exact local width. Include the paint
			# and a margin for the rounding of interpolated edge coordinates.
			var boundary := inner_edge
			if road_profile!=null and wheel_lane>=boundary-0.13:
				var edges := road_profile.at(station)
				boundary = -edges.x if signed_lane<0 else edges.y
			var on_curb := curb_beside
			if boundaries==null and wheel_lane>boundary and wheel_lane<=boundary+CURB_WIDTH and curb_at_contact.is_valid():
				on_curb = curb_at_contact.call(wheel_contact[i],s)
			var water := 0.0 if dry_road else water_at(signed_lane)
			surface_grip[i] = 1.0
			on_paint[i] = int(absf(wheel_lane-boundary)<0.12)
			if wheel_lane<=boundary or (signed_lane*pit_side>boundary and signed_lane*pit_side<paved_pit_side):
				riding_ridge[i] = false
			elif boundaries!=null:
				boundary_contact(i,station,signed_lane,boundary,water,loads[i])
			elif wheel_lane>(boundary+CURB_WIDTH) and runoff_side!=0.0 and signf(signed_lane)==runoff_side:
				# Paved run-off drives like road; a gravel trap slows the car hard.
				if not runoff_paved:
					_rolling_resistance[i] += GRAVEL_DRAG*loads[i]
					wheel_surface[i] = GRAVEL
			elif wheel_lane>(boundary+CURB_WIDTH) or (wheel_lane>boundary and not on_curb):
				# Where no curb lines the road, the grass starts at the road's edge.
				_rolling_resistance[i] += GRASS_DRAG*loads[i]
				wheel_surface[i] = 2
			elif wheel_lane>boundary:
				wheel_surface[i] = 1
			if surface_map!=null and wheel_surface[i]==ROAD and wheel_lane<=boundary:
				if dry_road and not with_film:
					surface_grip[i] = surface_map.sample_dry_grip(station,signed_lane)
				else:
					var patch := surface_map.sample_at(station,signed_lane,with_film,dry_road)
					var film := surface_map.sampled_residue if with_film else Color.BLACK
					if not dry_road: water = Evolution.water(patch,water,wetness,film.g)
					surface_grip[i] = Evolution.grip(patch,water,film.r)
			wheel_water[i] = water
			var tread := _tread_factor[i] if used_limits and water==_tread_water[i] else tread_factor(i,water)
			if native_wheels:
				if not native_contacts: _tyres[T.SIDE_SPEED+i] = _side_speed[i]
				_tyres[T.GRIP_MUL+i] = (tread*surface_grip[i])*SURFACE_GRIP[wheel_surface[i]]
				_tyres[T.ROLL_RES+i] = _rolling_resistance[i]
			else:
				var sensitivity := clampf(1.0-LOAD_SENSITIVITY*(loads[i]/NOMINAL_LOAD-1.0),0.6,1.2)
				_peak_grip[i] = GRIP*(tread*surface_grip[i])*SURFACE_GRIP[wheel_surface[i]]*sensitivity*loads[i]*(REAR_GRIP_BIAS if i>=2 else 1.0)
				# Contact speed and load stay fixed while wheel spin changes over the substeps.
				var reference := maxf(absf(_long_speed[i]),SLIP_REFERENCE_SPEED)
				_reference_speed[i] = reference
				_lateral_slip[i] = (_side_speed[i]/reference)*INV_TAN_PEAK_SLIP_ANGLE
				_rolling_torque[i] = _rolling_resistance[i]*WHEEL_RADIUS
				var stiffness := WHEEL_RADIUS*WHEEL_RADIUS*_peak_grip[i]*2.0/(PEAK_SLIP_RATIO*reference)
				_effective_inertia[i] = (WHEEL_INERTIA if i<2 else rear_inertia)+h*stiffness
	var sum_long_force := Vector4.ZERO
	var sum_side_force := Vector4.ZERO
	var most_slip := 0.0
	var hard_slip := 0.0
	var dry := burn_per_metre>0 and fuel<=0.0
	ice_power = 0.0
	ers_power = 0.0
	regen_share = 0.0
	# Whether the MGU-K deploys (1), clips (-1) or does neither (0) when flat out this tick.
	var choice := ers_choice(dt) if power_unit else 0
	var clipping := clip_power() if power_unit else 0.0
	# Rear brake torque the pedal asks for, both wheels together.
	var efficiency := brake_efficiency()
	var disc_work := 0.0
	var rear_request := pedal*brake_torque*(1.0-brake_front)
	var front_brake := pedal*brake_torque*brake_front*0.5
	var abs_enabled: bool = aids.abs
	var traction_enabled: bool = aids.traction
	var abs_factor := abs_release() if abs_enabled else 1.0
	var cooling_keep := 1.0-COOLING_TORQUE*cooling
	var heat_keep := 1.0-0.35*engine_heat
	var use_ers := clutch>=1.0 and ers_working()
	var flat_out := command>DEPLOY_THROTTLE and not dry and pedal<REGEN_PEDAL
	var brake_response := minf(1.0,h/BRAKE_BY_WIRE_LAG)
	var front_left := (front_brake+_corrective_brakes[0])*efficiency
	var front_right := (front_brake+_corrective_brakes[1])*efficiency
	var airborne_reference := maxf(absf(forward_speed),SLIP_REFERENCE_SPEED)
	var locking := lerpf(DIFF_LOCKING_SLOW,DIFF_LOCKING,smoothstep(4.0,9.0,absf(forward_speed)))
	var travelled := velocity.length()*dt
	var native_scrub := 0.0
	var final_forces := native_wheels and _has_force_slot and dt>0.0
	if native_wheels:
		if dt!=_cached_dt:
			_cached_dt = dt
			_tyres[T.DT] = h
			_tyres[T.FULL_DT] = dt
		_tyres[T.TRAVELLED] = travelled
		if compound!=_cached_tyre_compound:
			_cached_tyre_compound = compound
			_tyres[T.HEAT_SHARE] = Tyres.HEAT[compound]
			_tyres[T.WINDOW_HI] = Tyres.WINDOW[compound].y
			_cached_wear_rate = -1.0
		_tyres[T.AIR_COOLING] = 1.0+speed/TYRE_COOLING_SPEED
		if road_c!=_cached_road_c:
			_cached_road_c = road_c
			_tyres[T.ROAD_C] = road_c
		if tyre_load!=_cached_tyre_load:
			_cached_tyre_load = tyre_load
			_tyres[T.TYRE_LOAD] = tyre_load
		var w_rate := wear_per_metre*Tyres.WEAR[compound]
		if w_rate!=_cached_wear_rate:
			_cached_wear_rate = w_rate
			_tyres[T.WEAR_RATE] = w_rate
		_tyres[T.LOCKING] = locking
		_tyres[T.LEFT_BRAKE] = front_left
		_tyres[T.RIGHT_BRAKE] = front_right
		if abs_factor!=_cached_abs_factor:
			_cached_abs_factor = abs_factor
			_tyres[T.ABS_FACTOR] = abs_factor
		_tyres[T.SPEED] = forward_speed
		_tyres[T.SPEED_ABS] = speed
		_tyres[T.AIR_REFERENCE] = airborne_reference
		if rear_inertia!=_cached_rear_inertia:
			_cached_rear_inertia = rear_inertia
			_tyres[T.REAR_INERTIA] = rear_inertia
		if ratio!=_cached_ratio:
			_cached_ratio = ratio
			_tyres[T.RATIO] = ratio
		_tyres[T.MIN_RPM] = maxf(IDLE_RPM,launch_rpm)
		_tyres[T.COMMAND] = command
		if ice_scale!=_cached_ice_scale:
			_cached_ice_scale = ice_scale
			_tyres[T.ICE_SCALE] = ice_scale
		if cooling_keep!=_cached_cooling_keep:
			_cached_cooling_keep = cooling_keep
			_tyres[T.COOLING] = cooling_keep
		if heat_keep!=_cached_heat_keep:
			_cached_heat_keep = heat_keep
			_tyres[T.HEAT] = heat_keep
		if clutch!=_cached_clutch:
			_cached_clutch = clutch
			_tyres[T.CLUTCH] = clutch
		_tyres[T.SHIFTING] = int(shift_timer>0)
		_tyres[T.DISCONNECTED] = int(shift_timer>0 or dry)
		var tr_int := int(traction_enabled)
		if tr_int!=_cached_traction:
			_cached_traction = tr_int
			_tyres[T.TRACTION] = tr_int
		if traction_slide!=_cached_slide_limit:
			_cached_slide_limit = traction_slide
			_tyres[T.SLIDE_LIMIT] = traction_slide
		if efficiency!=_cached_brake_eff:
			_cached_brake_eff = efficiency
			_tyres[T.BRAKE_EFF] = efficiency
		_tyres[T.PEDAL_TORQUE] = pedal*brake_torque
		_tyres[T.REAR_REQUEST] = rear_request
		_tyres[T.RESPONSE] = brake_response
		_tyres[T.REGEN] = regen_brake
		_tyres[T.CUT] = traction_cut
		var ers_int := int(use_ers)
		if ers_int!=_cached_use_ers:
			_cached_use_ers = ers_int
			_tyres[T.USE_ERS] = ers_int
		if use_ers:
			_tyres[T.BRAKING_NOW] = int(pedal>=REGEN_PEDAL)
			_tyres[T.FLAT_OUT] = int(flat_out)
			_tyres[T.OVERLOAD] = int(command>OVERLOAD_THROTTLE and not dry and shift_timer<=0 and not ers_dump)
			_tyres[T.CHOICE] = choice
			_tyres[T.CLIPPING] = clipping
			_tyres[T.BOOST] = boost_power
			_tyres[T.CAP] = power_unit.harvest_cap+(PowerUnit.OVERRIDE_HARVEST if power_unit.override_used else 0.0)
			_tyres[T.DEPLOY_POWER] = PowerUnit.K_POWER*power_unit.taper(speed)
			_tyres[T.STORED] = power_unit.stored
			_tyres[T.HARVESTED_LAP] = power_unit.harvested_lap
			_tyres[T.DEPLOYED_LAP] = power_unit.deployed_lap
			_tyres[T.CLIPPED_LAP] = power_unit.clipped_lap
			_tyres[T.DEPLOYED] = deployed_total
			for i in range(4): _tyres[T.HARVEST+i] = harvested[i]
		for i in range(4):
			_tyres[T.SPIN+i] = spin[i]
			_tyres[T.SLIP+i] = slip_ratios[i]
			_tyres[T.SURFACE+i] = wheel_surface[i] if wheel_grounded[i] else -1
			if not native_contacts: _tyres[T.LONG_SPEED+i] = _long_speed[i]
			_tyres[T.TYRE_TEMP+i] = tyre_temp[i]
			_tyres[T.WHEEL_WATER+i] = wheel_water[i]
			_tyres[T.WHEEL_LOAD+i] = loads[i]
			_tyres[T.WEAR+i] = wear[i]
		if _has_drive_slot:
			if final_forces:
				var cm := dry_mass*0.25
				if cm!=_cached_corner_mass:
					_cached_corner_mass = cm
					_tyres[T.CORNER_MASS] = cm
			if dry_mask:
				_tyres[T.DRY_MASK] = dry_mask
				if surface_map.rows!=_cached_dry_rows or surface_map.width!=_cached_dry_width or surface_map.rows_per_metre!=_cached_dry_rpm:
					_cached_dry_rows = surface_map.rows
					_cached_dry_width = surface_map.width
					_cached_dry_rpm = surface_map.rows_per_metre
					_tyres[T.ROWS] = surface_map.rows
					_tyres[T.WIDTH] = surface_map.width
					_tyres[T.ROWS_PER_METRE] = surface_map.rows_per_metre
			# Transfer the only reference for the duration of the native solve.
			_drive_slot[0] = _tyres
			_tyres = PackedFloat64Array()
			if dry_mask:
				ClassDB.class_call_static(&"FormulaWheels",&"dry_aero_slot" if native_aero else &"dry_contact_slot",_drive_slot,precast_rays,surface_map.cell_bytes)
			elif native_contacts:
				ClassDB.class_call_static(&"FormulaWheels",&"aero_slot" if native_aero else &"contact_slot",_drive_slot,precast_rays)
			else:
				ClassDB.class_call_static(&"FormulaWheels",&"force_slot" if final_forces else &"drive_slot",_drive_slot)
			_tyres = _drive_slot[0]
			_drive_slot[0] = null
		else:
			_tyres = ClassDB.class_call_static(&"FormulaWheels",&"drivetrain",_tyres)
		if native_aero:
			aero_scale = _tyres[T.AERO_SCALE]
			aero_front = _tyres[T.AERO_FRONT]
			var nose := Vector3(_tyres[T.NOSE],_tyres[T.NOSE+1],_tyres[T.NOSE+2])
			var tail := Vector3(_tyres[T.TAIL],_tyres[T.TAIL+1],_tyres[T.TAIL+2])
			var drag := Vector3(_tyres[T.DRAG_VECTOR],_tyres[T.DRAG_VECTOR+1],_tyres[T.DRAG_VECTOR+2])
			apply_force(nose,frame*Vector3(0,0.3,MOUNTS[0].z))
			apply_force(tail,frame*Vector3(0,0.3,MOUNTS[2].z))
			apply_central_force(drag)
			applied += nose+tail+drag
		native_scrub = _tyres[T.SCRUB_OUT]
		rpm = _tyres[T.RPM]
		delivered_load = _tyres[T.LOAD_OUT]
		traction_cut = _tyres[T.CUT]
		regen_brake = _tyres[T.REGEN]
		regen_share = _tyres[T.REGEN_SHARE]
		ice_power = _tyres[T.ICE_POWER]
		ers_power = _tyres[T.ERS_POWER]
		if use_ers:
			ers_source = int(_tyres[T.SOURCE])
			power_unit.stored = _tyres[T.STORED]
			power_unit.harvested_lap = _tyres[T.HARVESTED_LAP]
			power_unit.deployed_lap = _tyres[T.DEPLOYED_LAP]
			power_unit.clipped_lap = _tyres[T.CLIPPED_LAP]
			power_unit.power = _tyres[T.MOTOR_POWER]
			deployed_total = _tyres[T.DEPLOYED]
			for i in range(4): harvested[i] = _tyres[T.HARVEST+i]
		disc_work = _tyres[T.DISC_WORK]
		most_slip = _tyres[T.MOST_SLIP]
		hard_slip = _tyres[T.HARD_SLIP]
		for i in range(4):
			spin[i] = _tyres[T.SPIN+i]
			slip_ratios[i] = _tyres[T.SLIP+i]
			wheel_slide[i] = _tyres[T.SLIDE+i]
			if native_contacts:
				if dry_mask & (1<<i): surface_grip[i] = _tyres[T.DRY_GRIP+i]
				if fast_dry: contact_station[i] = _tyres[T.STATION+i]
				_long_speed[i] = _tyres[T.LONG_SPEED+i]
				_side_speed[i] = _tyres[T.SIDE_SPEED+i]
				if wheel_grounded[i]:
					var k := T.WORLD_FORCE+i*3
					var force := Vector3(_tyres[k],_tyres[k+1],_tyres[k+2])
					apply_force(force,wheel_contact[i]-body_pose.origin)
					applied += force
			elif final_forces:
				if wheel_grounded[i]:
					var force := _axis_forward[i]*_tyres[T.LONG_SUM+i]+_axis_left[i]*_tyres[T.SIDE_SUM+i]
					apply_force(force,wheel_contact[i]-body_pose.origin)
					applied += force
			else:
				sum_long_force[i] = _tyres[T.LONG_SUM+i]
				sum_side_force[i] = _tyres[T.SIDE_SUM+i]
			tyre_temp[i] = _tyres[T.TYRE_TEMP+i]
			wear[i] = _tyres[T.WEAR+i]
	else:
		for step in range(steps):
			var wheel_rpm := (spin[2]+spin[3])*0.5*60.0/TAU
			rpm = maxf(maxf(IDLE_RPM,launch_rpm),wheel_rpm*ratio)
			delivered_load = 0.0 if shift_timer>0 or dry else command*traction_cut
			var full_ice := engine_torque(rpm)*ice_scale*cooling_keep*heat_keep
			var engine_out := delivered_load*full_ice
			var crank_omega := rpm*TAU/60.0
			var engine_drag := (1.0-command)*(30.0+rpm*0.004) if wheel_rpm*ratio>IDLE_RPM else 0.0
			var k := 0.0
			var regen_now := 0.0
			if use_ers:
				# One MGU-K call a substep, at the crankshaft, so traction control trims its torque
				# with the engine's. Braking: brake-by-wire asks it for the rear axle's share of the
				# pedal, less when anti-lock releases a rear wheel. Flat out: it drives, filling part
				# of a gear change's gap, or harvests (super-clipping) where the map says. Part throttle: the engine runs at full load and it stores what
				# the driver did not ask for. Off the throttle: it takes the engine braking's place.
				var request := 0.0
				var shaft := crank_omega
				var source := -1
				if pedal>=REGEN_PEDAL:
					var release := abs_factor if abs_enabled and minf(slip_ratios[2],slip_ratios[3])<-PEAK_SLIP_RATIO*1.3 else 1.0
					request = -rear_request*release/(ratio*DRIVELINE_EFFICIENCY)
					shaft = maxf(wheel_rpm,0.0)*ratio*TAU/60.0
					source = HARVEST_BRAKING
				elif flat_out:
					if choice<0:
						# Clipping takes clip_power() of the engine's 400 kW at the top of the rev range,
						# and never more than that share of its torque: at idle revs from a standstill a
						# flat figure would outpull the engine and drive the wheels backwards.
						if shift_timer<=0: request = -minf(minf(PowerUnit.K_TORQUE,clipping/crank_omega),engine_out*clipping/PowerUnit.ICE_POWER)
						source = HARVEST_CLIP
					elif choice>0:
						request = minf(PowerUnit.K_TORQUE,boost_power/crank_omega)*command*traction_cut*(SHIFT_FILL if shift_timer>0 else 1.0)
				elif command>OVERLOAD_THROTTLE and not dry and shift_timer<=0 and not ers_dump:
					request = -(full_ice-engine_out)
					source = HARVEST_PART
				elif engine_drag>0.0:
					request = -engine_drag
					source = HARVEST_OVERRUN
				var before := power_unit.stored
				k = power_unit.run(request,shaft,speed,h)
				ers_source = source
				if source==HARVEST_CLIP and k<0.0: power_unit.clipped_lap += h
				if source>=0: harvested[source] += power_unit.stored-before
				elif k>0.0: deployed_total += k*shaft*h
				if source==HARVEST_PART: engine_out -= k
				elif source==HARVEST_OVERRUN: engine_drag += k
				elif source==HARVEST_BRAKING: regen_now = -k*ratio*DRIVELINE_EFFICIENCY
				ers_power += power_unit.power/steps
			# The friction brakes follow the regen they make up for a moment late, as brake-by-wire does.
			regen_brake = lerpf(regen_brake,regen_now,brake_response)
			if pedal>0.0: regen_share += minf(1.0,regen_brake/(pedal*brake_torque))/steps
			ice_power += engine_out*crank_omega/steps
			var torque := engine_out+k-engine_drag
			var axle_torque := torque*ratio*DRIVELINE_EFFICIENCY*clutch
			var rear_slide := 0.0
			var rear_brake := maxf(0.0,rear_request*0.5-regen_brake*0.5)*efficiency
			var lock := clampf(locking*(spin[2]-spin[3])*0.5,-absf(axle_torque)*0.4-60.0,absf(axle_torque)*0.4+60.0)
			for i in range(4):
				var drive_torque := 0.0
				if i>=2:
					drive_torque = axle_torque*0.5+(-lock if i==2 else lock)
				var brake := (front_left if i==0 else front_right) if i<2 else rear_brake
				var previous_spin := spin[i]
				if brake!=0.0:
					if abs_enabled and slip_ratios[i]<-PEAK_SLIP_RATIO*1.3: brake *= abs_factor
					disc_work += brake*absf(previous_spin)*h
				if not wheel_grounded[i]:
					var inertia := WHEEL_INERTIA if i<2 else rear_inertia
					spin[i] = move_toward(previous_spin+h*drive_torque/inertia,0.0,h*(brake+5.0)/inertia)
					slip_ratios[i] = (spin[i]*WHEEL_RADIUS-forward_speed)/airborne_reference
					continue
				var reference := _reference_speed[i]
				var longitudinal := _long_speed[i]
				var lateral := _lateral_slip[i]
				var peak := _peak_grip[i]
				# The spin predictor needs only longitudinal force. Keep its original
				# single precision rounding before applying the wheel torque.
				var sx := ((previous_spin*WHEEL_RADIUS-longitudinal)/reference)/PEAK_SLIP_RATIO
				var combined := sqrt(sx*sx+lateral*lateral)
				var predicted := 0.0
				if combined>=0.000001:
					var share := combined*(2.0-combined)
					if combined>1.0: share = SLIDING_GRIP+(1.0-SLIDING_GRIP)*exp(-(combined-1.0)*2.0)
					predicted = Vector2(peak*share*sx/combined,0.0).x
				# Implicit step: the tyre's restoring torque is treated as stiff so the wheel never oscillates.
				var effective := _effective_inertia[i]
				var rolling := _rolling_torque[i]*signf(previous_spin)
				var free_spin := previous_spin+h*(drive_torque-predicted*WHEEL_RADIUS-rolling)/effective
				spin[i] = free_spin if brake==0.0 else move_toward(free_spin,0.0,h*brake/effective)
				slip_ratios[i] = (spin[i]*WHEEL_RADIUS-longitudinal)/reference
				var force := combined_force(slip_ratios[i],lateral,peak)
				sum_long_force[i] += force.x
				sum_side_force[i] += force.y
				most_slip = maxf(most_slip,force.z)
				if wheel_surface[i]<GRASS: hard_slip = maxf(hard_slip,force.z)
				if i>=2: rear_slide = maxf(rear_slide,force.z)
				if step==steps-1: wheel_slide[i] = force.z
			# Traction control trims engine torque within the substep where the rear wheels pass peak slip.
			var rear_slip := maxf(slip_ratios[2],slip_ratios[3])
			var allowed := 1.0
			if traction_enabled and rear_slip>PEAK_SLIP_RATIO*TRACTION_SLIP:
				allowed = clampf(1.0-(rear_slip-PEAK_SLIP_RATIO*TRACTION_SLIP)*8.0,0.05,1.0)
			# Driving through a corner the rears slide past their grip with little wheel spin: the 2026
			# hybrid's traction control also trims torque by their combined slide.
			if traction_enabled and torque>0.0 and rear_slide>traction_slide:
				allowed = minf(allowed,clampf(1.0-(rear_slide-traction_slide)*TRACTION_SLIDE_GAIN,0.05,1.0))
			traction_cut = allowed if allowed<traction_cut else move_toward(traction_cut,1.0,h*2.5)
	# Apply the averaged tyre forces. At very low speed each force is limited to what
	# stops that corner of the car within one tick, so a parked car does not creep or jitter.
	var corner_mass := dry_mass*0.25
	var scrub := native_scrub if native_wheels else 0.0
	if not final_forces:
		for i in range(4):
			if not wheel_grounded[i]: continue
			if not native_wheels and i<2 and wheel_surface[i]<GRASS:
				scrub = maxf(scrub,smoothstep(0.40,1.05,absf(_lateral_slip[i]))*smoothstep(2.0,12.0,speed))
			var along := sum_long_force[i]/steps
			var across := sum_side_force[i]/steps
			across = clampf(across,-corner_mass*absf(_side_speed[i])/dt,corner_mass*absf(_side_speed[i])/dt)
			# Only a braked or rolling wheel (turning slower than the ground) is limited; a driven one is not.
			if along*_long_speed[i]<0 and absf(spin[i]*WHEEL_RADIUS)<=absf(_long_speed[i]):
				along = clampf(along,-corner_mass*absf(_long_speed[i])/dt,corner_mass*absf(_long_speed[i])/dt)
			var wheel_force := _axis_forward[i]*along+_axis_left[i]*across
			apply_force(wheel_force,wheel_contact[i]-body_pose.origin)
			applied += wheel_force
	front_scrub = move_toward(front_scrub,scrub,dt*(13.0 if scrub>front_scrub else 6.0))
	slipped = clampf((most_slip-0.9)*2.0,0,1)
	squeal = clampf((hard_slip-0.9)*2.0,0,1)
	# Fuel burns with distance and throttle; the hybrid's engine burns it by the work it does.
	# Tyres wear with distance, much faster when sliding.
	var road_water := line_wetness
	if surface_map!=null and wetness>0.0:
		var total := 0.0
		for i in range(4): total += wheel_water[i] if wheel_grounded[i] else line_wetness
		road_water = total*0.25
	weather_grip = Tyres.road_grip(compound,road_water)
	update_tread(dt)
	if not native_wheels: heat_tyres(wheel_grounded,dt)
	if burn_per_metre>0:
		var burnt := travelled*burn_per_metre*(0.35+0.65*throttle)
		if power_unit: burnt = maxf(ice_power,0.0)*dt/PowerUnit.FUEL_ENERGY
		burnt = minf(burnt,fuel)
		fuel -= burnt
		fuel_used += burnt
		if absf(mass-(dry_mass+fuel))>0.2: mass = dry_mass+fuel
	# An overheating engine fails after a distance; a flat tyre at speed breaks the floor.
	var overheating := cooling+WAKE_HEAT*wake-COOLING_SAFE
	if (overheating>0.0 or engine_heat>0.0) and retired.is_empty():
		var shed := (1.0-throttle)*(ENGINE_COOLS.x-ENGINE_COOLS.y*cooling)
		engine_heat = clampf(engine_heat+travelled*(throttle*overheating-shed)/ENGINE_LIFE_M,0.0,1.0)
		if engine_heat>=1.0: retire("engine")
		if power_unit and engine_heat>ERS_HEAT: ers_fault = maxf(ers_fault,ERS_LIMP)
	if speed>PUNCTURE_FLOOR_SPEED:
		for i in range(4):
			if punctured[i] and wheel_grounded[i]: floor_damage = minf(1.0,floor_damage+travelled*PUNCTURE_FLOOR)
	if wear_per_metre>0 and not native_wheels:
		for i in range(4):
			if wheel_grounded[i]:
				var slide := minf(wheel_slide[i],3.0)
				wear[i] = minf(1.0,wear[i]+travelled*wear_per_metre*Tyres.WEAR[compound]*(0.5+0.5*slide*slide)*Tyres.wear_factor(compound,tyre_temp[i],wheel_water[i]))
	# Cover the 95 m visibility range, its 10 m margin and the front axle offset.
	# Live batches rebuild visible links once at presentation. Keep updating
	# the hubs every tick for replays, remote snapshots and tyre contact.
	var near_wishbones := cam_dist_sq<110.0*110.0 and not (_parts_batched and car_index>=0)
	# Beyond FAR_BODY + FAR_OVERLAP the individual wheels, rims and hubs are hidden by far_body.
	var near_wheels := cam_dist_sq<(FAR_BODY+FAR_OVERLAP+4.0)*(FAR_BODY+FAR_OVERLAP+4.0)
	# The rims and tyre markings are drawn up to 105 m away; a plain tyre looks the same as it turns.
	var spin_seen := cam_dist_sq<SPIN_SEEN*SPIN_SEEN
	var reentered_wheels := near_wheels and not _was_near_wheels
	_was_near_wheels = near_wheels
	var steer_changed := reentered_wheels or wheel_angle!=_last_wheel_angle
	if near_wheels: _last_wheel_angle = wheel_angle
	for i in range(4):
		turned[i] = fposmod(turned[i]+spin[i]*dt,TAU)
		var length := _spring_lengths[i] if wheel_grounded[i] else SPRING_LENGTH
		# Compare at Node3D precision so a settled hub does not dirty its entire subtree.
		var hub := wheel_nodes[i].position
		var old_y := hub.y
		hub.y = MOUNTS[i].y-length
		if old_y!=hub.y: wheel_nodes[i].position = hub
		if not near_wheels: continue
		if i<2 and near_wishbones and _wishbone_height[i]!=hub.y:
			update_wishbones(i)
		if i<2 and steer_changed: wheel_nodes[i].rotation.y = wheel_angle
		if spin_seen and not _parts_batched: spin_nodes[i].rotation.x = turned[i]
	if cam_dist_sq<225.0 and wheel_angle!=_last_steer_visual:
		_last_steer_visual = wheel_angle
		Steering.turn(steering,wheel_angle)
	# Only the friction brakes heat up; the MGU-K's share of the braking does not.
	brake_heat = clampf(brake_heat+disc_work*WHEEL_RADIUS/brake_torque*HEAT_RATE-brake_heat*COOLING*(0.18+0.012*absf(speed))*dt,0.0,1.0)
	# Material and lamp changes go to the renderer, so they are made only when the value changes.
	if near_wheels:
		var glow := 3.0*smoothstep(GLOW_HEAT,1.0,brake_heat)
		wheel_finish.glow = glow
	rain_flash = fmod(rain_flash+dt,0.46)
	var lamp := lamp_on if pedal>0.15 or (wetness>0.2 and rain_flash<0.29) else lamp_off
	if rear_lamp.material_override!=lamp: rear_lamp.material_override = lamp
	# What this tick's forces and gravity will change the velocity by, for the next hit check.
	own_change = (applied/mass+Vector3.DOWN*GRAVITY*gravity_scale)*dt

func shift(dt: float) -> void:
	shift_timer = maxf(0,shift_timer-dt)
	since_upshift += dt
	var wheel_rpm := (spin[2]+spin[3])*0.5*60.0/TAU
	# The hybrid's smaller engine cannot pull top gear at low revs, so flat out its gearbox picks
	# the gear with the most engine drive at the wheels: it holds a gear past UPSHIFT_RPM while
	# the next gives less, and changes down whenever the one below gives more and would run at least
	# 500 rpm below where it is held to (so a car slowing in a high gear, as when the store runs out,
	# drops back to the gear it would have held on the way up), but not within KICKDOWN_WAIT of
	# an upshift.
	if power_unit and gas>DEPLOY_THROTTLE and shift_timer<=0:
		if gear<GEAR_RATIOS.size() and wheel_rpm*gear_ratio(gear)>UPSHIFT_RPM and wheel_drive(gear+1,wheel_rpm)<wheel_drive(gear,wheel_rpm) and wheel_rpm*gear_ratio(gear)<LIMITER_RPM-100:
			return
		if gear>1 and since_upshift>=KICKDOWN_WAIT and wheel_rpm*gear_ratio(gear-1)<LIMITER_RPM-600 and wheel_drive(gear-1,wheel_rpm)>wheel_drive(gear,wheel_rpm)*1.03:
			gear -= 1
			shift_timer = SHIFT_TIME*0.5
			shifts += 1
			last_shift_up = false
			return
	if gear<GEAR_RATIOS.size() and wheel_rpm*gear_ratio(gear)>UPSHIFT_RPM:
		gear += 1
		shift_timer = SHIFT_TIME
		since_upshift = 0.0
		shifts += 1
		last_shift_up = true
	elif gear>1 and wheel_rpm*gear_ratio(gear)<DOWNSHIFT_RPM and wheel_rpm*gear_ratio(gear-1)<UPSHIFT_RPM-400:
		gear -= 1
		shift_timer = SHIFT_TIME*0.5
		shifts += 1
		last_shift_up = false

# Full-throttle engine torque at the wheels in a gear, at a wheel speed in rpm.
func wheel_drive(in_gear: int, wheel_rpm: float) -> float:
	return engine_torque(wheel_rpm*gear_ratio(in_gear))*gear_ratio(in_gear)

static func _ensure_tunnel_bus() -> AudioEffectDelay:
	var index := AudioServer.get_bus_index(TUNNEL_BUS)
	if index<0:
		AudioServer.add_bus()
		index = AudioServer.bus_count-1
		AudioServer.set_bus_name(index,TUNNEL_BUS)
		var delay := AudioEffectDelay.new()
		delay.tap1_delay_ms = 33
		delay.tap2_delay_ms = 91
		delay.tap1_pan = -0.32
		delay.tap2_pan = 0.36
		AudioServer.add_bus_effect(index,delay)
		var tail := AudioEffectReverb.new()
		tail.dry = 1.0
		tail.wet = 0.0
		AudioServer.add_bus_effect(index,tail)
	return AudioServer.get_bus_effect(index,0) as AudioEffectDelay

func set_tunnel_echo(amount: float, broad := -1.0, sustain := -1.0, damping := 0.5, pan := 0.0) -> void:
	if broad<0: broad = amount
	if sustain<0: sustain = amount
	if maxf(amount,maxf(broad,sustain))<0.01:
		if tunnel_active: clear_tunnel_echo()
		return
	var delay := _ensure_tunnel_bus()
	if not tunnel_active:
		tunnel_active = true
		for voice in [engine_voice,engine_low_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice,turbo_voice,mgu_voice]:
			voice.bus = TUNNEL_BUS
	delay.tap1_pan = clampf(pan-0.24,-1,1)
	delay.tap2_pan = clampf(pan+0.28,-1,1)
	delay.tap1_level_db = linear_to_db(maxf(0.0001,0.32*amount))
	delay.tap2_level_db = linear_to_db(maxf(0.0001,0.22*broad))
	var tail := AudioServer.get_bus_effect(AudioServer.get_bus_index(TUNNEL_BUS),1) as AudioEffectReverb
	tail.wet = 0.38*sustain
	tail.room_size = 0.24+0.62*sustain
	tail.damping = damping

func clear_tunnel_echo() -> void:
	tunnel_active = false
	for voice in [engine_voice,engine_low_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice,turbo_voice,mgu_voice]:
		voice.bus = &"Master"

func _exit_tree() -> void:
	if tunnel_active: clear_tunnel_echo()

func stop_audio() -> void:
	for voice in [engine_voice,engine_low_voice,engine_off_voice,shift_voice,pop_voice,tire_voice,impact_voice,exhaust_voice,curb_voice,turbo_voice,mgu_voice]:
		voice.stream_paused = false
		voice.stop()
	audio_culled = false
	kerb_level = 0.0
	engine_life = 1.0
	set_tunnel_echo(0.0)
	heard_shifts = shifts
	held_gas = 0.0
	load_mix = 0.0
	settled_throttle = 0.0
	mgu_mix = 0.0
	clip_mix = 0.0
	spool = 0.0

func _set_loop_voices_paused(paused_state: bool) -> void:
	engine_voice.stream_paused = paused_state
	engine_low_voice.stream_paused = paused_state
	engine_off_voice.stream_paused = paused_state
	exhaust_voice.stream_paused = paused_state
	turbo_voice.stream_paused = paused_state
	mgu_voice.stream_paused = paused_state
	tire_voice.stream_paused = paused_state
	if paused_state and curb_voice.playing:
		curb_voice.stop()

# The car the camera follows is heard as the driver hears it; every other car from where it is.
# Watching an online race, the camera moves from car to car.
func set_player_audio(value: bool) -> void:
	if value==player_audio: return
	player_audio = value
	if not value and tunnel_active: clear_tunnel_echo()
	set_voices_heard()

func set_voices_heard() -> void:
	for voice in [engine_voice,engine_low_voice,engine_off_voice,exhaust_voice,shift_voice,pop_voice,turbo_voice,mgu_voice]:
		if player_audio:
			# The camera moves between the nose and chase positions. Keep the driver's motor centred.
			voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
			voice.attenuation_filter_db = 0
			voice.panning_strength = 0
			voice.max_db = 3.0
		else:
			voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			voice.attenuation_filter_db = -24.0
			voice.panning_strength = 1.0
			voice.max_db = -14
	if player_audio and audio_culled:
		audio_culled = false
		_set_loop_voices_paused(false)

# The pitch change of a source heard from offset metres away and moving at velocity m/s, both
# relative to the listener. Within a few metres the change from coming to going is softened.
static func doppler(offset: Vector3, velocity: Vector3) -> float:
	return clampf(343.0/maxf(1.0,343.0+offset.dot(velocity)/sqrt(offset.length_squared()+9.0)),0.6,1.6)

# Out of earshot the pedals and gearbox are still followed, so a car coming back into range does
# not sound a gear change or a throttle lift that happened while it was away.
func follow_unheard() -> void:
	heard_shifts = shifts
	held_gas = gas
	settled_throttle = gas

func _set_voice_level(voice: AudioStreamPlayer3D, db: float, pitch: float) -> void:
	if db<-55.0:
		if voice.volume_db!=db: voice.volume_db = db
		if not voice.stream_paused: voice.stream_paused = true
		return
	if voice.stream_paused: voice.stream_paused = false
	voice.pitch_scale = pitch
	voice.volume_db = db

func update_audio(curbed_section := false, dt := 0.016667, nose_view := false, listener_pos := Vector3.INF, listener_velocity := Vector3.ZERO, distance_sq := -1.0, allow_audio := true) -> void:
	update_kerb_cue(curbed_section)
	if flash_left>-1.0: fade_flash(dt)
	if not player_audio and listener_pos.is_finite():
		var d2 := distance_sq if distance_sq>=0.0 else global_position.distance_squared_to(listener_pos)
		if not allow_audio:
			if not audio_culled:
				audio_culled = true
				_set_loop_voices_paused(true)
			follow_unheard()
			return
		if not audio_culled:
			if d2 > 80.0 * 80.0:
				audio_culled = true
				_set_loop_voices_paused(true)
				follow_unheard()
				return
		else:
			if d2 >= 72.0 * 72.0:
				follow_unheard()
				return
			audio_culled = false
			_set_loop_voices_paused(false)
	if not engine_voice.playing:
		engine_voice.play()
		if engine_low_voice.stream: engine_low_voice.play()
		engine_off_voice.play()
		exhaust_voice.play()
		if turbo_voice.stream: turbo_voice.play()
		if mgu_voice.stream and power_unit: mgu_voice.play()
		tire_voice.play()
	engine_life = move_toward(engine_life,0.0,dt/1.4) if retired=="engine" else 1.0
	var shifted := doppler(global_position-listener_pos,linear_velocity-listener_velocity) if not player_audio and listener_pos.is_finite() else 1.0
	var note := shifted*lerpf(0.4,1.0,engine_life)
	var pitch := clampf(rpm/Sound.ENGINE_NOTE_RPM,0.85,3.4)*note
	var firing_load := delivered_load
	if shift_timer>0.0 and not last_shift_up:
		firing_load = maxf(firing_load,0.62*clampf(shift_timer/(SHIFT_TIME*0.5),0.0,1.0))
	load_mix = move_toward(load_mix,firing_load,dt*(45.0 if shift_timer>0 else 14.0))
	var level := linear_to_db(maxf(engine_gain*engine_life,0.00001))
	var revs := clampf((rpm-IDLE_RPM)/(LIMITER_RPM-IDLE_RPM),0,1)
	var perspective := (0.0 if nose_view else 1.5) if player_audio else -12.0
	level += perspective
	# Super-clipping, the MGU-K takes part of the engine's power at full throttle: the note drops.
	clip_mix = move_toward(clip_mix,1.0 if ers_source==HARVEST_CLIP else 0.0,dt*4.0)
	var loaded_level := -7.0+revs*2.0+level-5.0*clip_mix
	var overrun := 1.0-load_mix
	if shift_timer>0 and last_shift_up: overrun *= 0.35
	var off_db := -8.0+revs*2.0+level+linear_to_db(maxf(overrun,0.00001))
	if player_audio:
		# At a held RPM, opening the throttle brings the loaded register in earlier.
		var register_rpm := rpm+lerpf(-550.0,400.0,load_mix)
		var mid_weight := smoothstep(4900.0,7600.0,register_rpm) if engine_low_voice.stream else 1.0
		_set_voice_level(engine_low_voice,loaded_level+linear_to_db(maxf(load_mix*(1.0-mid_weight),0.00001)),pitch)
		_set_voice_level(engine_voice,loaded_level+linear_to_db(maxf(load_mix*mid_weight,0.00001)),pitch)
		_set_voice_level(engine_off_voice,off_db,pitch)
		var boost_target := load_mix*smoothstep(4200.0,UPSHIFT_RPM,rpm)
		# With no MGU-H to spin the turbocharger up, the hybrid's turbo spools up more slowly.
		var spool_up := 1.6 if power_unit else 5.0
		spool = lerpf(spool,boost_target,1.0-exp(-dt*(spool_up if boost_target>spool else 3.0)))
		_set_voice_level(turbo_voice,level-23.0+linear_to_db(maxf(spool,0.00001)),(0.63+0.91*spool)*note)
		# The MGU-K whines with the crankshaft's speed, louder with its power either way.
		if mgu_voice.stream and power_unit:
			var motor := absf(ers_power)/PowerUnit.K_POWER
			mgu_mix = lerpf(mgu_mix,motor,1.0-exp(-dt*12.0))
			_set_voice_level(mgu_voice,level-19.0+linear_to_db(maxf(mgu_mix,0.00001)),clampf(rpm/Sound.ENGINE_NOTE_RPM,0.5,3.4)*note)
		elif not mgu_voice.stream_paused:
			mgu_voice.stream_paused = true
		# Follow pedal movement so a gearbox torque cut cannot retrigger the exhaust accent.
		settled_throttle = lerpf(settled_throttle,gas,1.0-exp(-dt/0.19))
		var pickup := maxf(0.0,gas-settled_throttle)
		var middle := smoothstep(3200.0,4200.0,rpm)*(1.0-smoothstep(6100.0,7200.0,rpm))
		var collector := middle*(0.19*load_mix*load_mix+2.7*pickup)
		var resonance := (smoothstep(6800.0,UPSHIFT_RPM,rpm)+collector)*load_mix
		var exhaust_focus := -4.0 if nose_view else 1.5
		_set_voice_level(exhaust_voice,-13.0+exhaust_focus+level+linear_to_db(maxf(resonance,0.00001)),pitch)
	else:
		# Rivals run a 2-voice engine mix (loaded + overrun) to keep active streams low in traffic.
		_set_voice_level(engine_voice,loaded_level+linear_to_db(maxf(load_mix,0.00001)),pitch)
		_set_voice_level(engine_off_voice,off_db,pitch)
		if not engine_low_voice.stream_paused: engine_low_voice.stream_paused = true
		if not exhaust_voice.stream_paused: exhaust_voice.stream_paused = true
		if not turbo_voice.stream_paused: turbo_voice.stream_paused = true
		if not mgu_voice.stream_paused: mgu_voice.stream_paused = true
		settled_throttle = gas
	if shifts!=heard_shifts:
		heard_shifts = shifts
		if engine_gain>0:
			shift_voice.pitch_scale = (0.92+0.18*revs) if last_shift_up else (1.05+0.30*revs)
			shift_voice.volume_db = level+(3.0 if player_audio else 0.0)-(9.0 if last_shift_up else 13.0)
			shift_voice.play()
			shift_sounds += 1
	# Lifting sharply at high revs pops the exhaust, with a flash at the tailpipe.
	var lifting := held_gas>0.7 and gas<0.2 and rpm>6000
	if lifting and flash_left<=-0.2 and (engine_gain<=0 or not pop_voice.playing): pop_flash()
	if lifting and not pop_voice.playing and engine_gain>0:
		pop_voice.pitch_scale = randf_range(0.9,1.15)
		pop_voice.volume_db = level-10.0
		pop_voice.play()
		pop_sounds += 1
	held_gas = gas if gas>held_gas else move_toward(held_gas,gas,dt*2.5)
	var tyre_mix := squeal*0.16
	if player_audio:
		tyre_mix = maxf(tyre_mix,sqrt(front_scrub)*(0.24 if nose_view else 0.14))
		tire_voice.pitch_scale = 0.84+front_scrub*0.34
	else: tire_voice.pitch_scale = shifted
	var tire_quiet := (squeal <= 0.14 and (not player_audio or front_scrub <= 0.05)) or speed <= 0.5 or effects_gain <= 0.0
	if tire_quiet:
		if not tire_voice.stream_paused: tire_voice.stream_paused = true
	else:
		if tire_voice.stream_paused: tire_voice.stream_paused = false
		tire_voice.volume_db = linear_to_db(maxf(0.00001,tyre_mix*clampf(speed/14.0,0,1)*effects_gain))
	if kerb_level<=0.0 or effects_gain<=0.0:
		if curb_voice.playing: curb_voice.stop()
		return
	curb_voice.pitch_scale = kerb_pitch*shifted
	curb_voice.volume_db = linear_to_db(kerb_level*effects_gain)
	if not curb_voice.playing: curb_voice.play()

# Replay can follow a car outside the live listener's range.
func update_kerb_cue(curbed_section: bool) -> void:
	var wheels := 0
	var rumble := 0.0
	var pattern := 0
	if (curbed_section or boundaries!=null) and speed>3.0:
		for i in range(4):
			if wheel_grounded[i] and wheel_surface[i]==CURB:
				wheels += 1
				if kerb_roughness[i]>=rumble: pattern = kerb_kind[i]
				rumble = maxf(rumble,kerb_roughness[i] if boundaries!=null else 1.0)
	if wheels==0:
		kerb_level = 0.0
		return
	const PULSE_RATE := [1.0,0.68,0.85,1.48,0.92,1.17,0.56,1.32,0.77]
	kerb_pitch = speed/40.0*PULSE_RATE[pattern]
	var strength := rumble*(0.08+0.04*wheels)*smoothstep(3.0,32.0,speed)
	kerb_level = strength

func pop_flash() -> void:
	flash_left = FLASH_TIME
	exhaust_flash.visible = visible
	exhaust_flash.scale = Vector3.ONE*randf_range(0.85,1.15)

# The flame shrinks away over FLASH_TIME, then stays hidden until the next pop.
func fade_flash(dt: float) -> void:
	flash_left -= dt
	if flash_left<=0.0:
		exhaust_flash.visible = false
		return
	var left := flash_left/FLASH_TIME
	exhaust_flash.scale = Vector3.ONE*(0.45+0.75*left)

static func exhaust_flash_mesh() -> QuadMesh:
	if flash_mesh!=null: return flash_mesh
	# A blue-white core inside an orange flame, added to whatever is behind it.
	var flame := Gradient.new()
	flame.offsets = PackedFloat32Array([0.0,0.22,0.52,1.0])
	flame.colors = PackedColorArray([Color(0.88,0.94,1.0,1.0),Color(0.36,0.60,1.0,0.9),Color(1.0,0.56,0.20,0.6),Color(1.0,0.38,0.08,0.0)])
	var sprite := GradientTexture2D.new()
	sprite.gradient = flame
	sprite.fill = GradientTexture2D.FILL_RADIAL
	sprite.fill_from = Vector2(0.5,0.5)
	sprite.fill_to = Vector2(1.0,0.5)
	sprite.width = 32
	sprite.height = 32
	var look := StandardMaterial3D.new()
	look.albedo_texture = sprite
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.billboard_keep_scale = true
	look.no_depth_test = false
	flash_mesh = QuadMesh.new()
	flash_mesh.size = Vector2(0.62,0.62)
	flash_mesh.material = look
	return flash_mesh
