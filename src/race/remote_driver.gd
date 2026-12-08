extends RefCounted

# The states received for one car driven on another computer, by session time. The car is drawn
# a little in the past, blended between the two states either side of that moment, so it moves
# smoothly although states arrive about 30 times a second and unevenly. When the next state is
# late the car carries on along its last heading at its last speed for up to EXTRAPOLATE seconds,
# then waits where it is.

# How long states are kept.
const KEEP := 2.0
const EXTRAPOLATE := 0.25

var states: Array[Dictionary] = []

# The sending computer's session clock is not this one's: its race started a moment earlier or
# later, and each state spends time on the way. lag is how far behind this computer's clock the
# states run, taken from the quickest arrivals over LAG_WINDOW seconds, so a state on a slow trip
# is still in time. The car is drawn at this computer's time less lag, less the drawing delay.
# The drawn lag eases towards a new estimate at LAG_EASE seconds a second, so the car does not
# jump. Without observe() the lag stays 0: the states carry this computer's own clock.
const LAG_WINDOW := 3.0
const LAG_EASE := 0.1
var lag := 0.0
var lag_target := NAN
var arrived_at := PackedFloat64Array()
var arrival_lag := PackedFloat64Array()

func observe(stamp: float, local: float) -> void:
	arrived_at.append(local)
	arrival_lag.append(local-stamp)
	while arrived_at.size()>1 and arrived_at[0]<local-LAG_WINDOW:
		arrived_at.remove_at(0)
		arrival_lag.remove_at(0)
	var least := arrival_lag[0]
	for value in arrival_lag: least = minf(least,value)
	if is_nan(lag_target): lag = least
	lag_target = least

# This computer's clock was set again: the lag is measured afresh from the next state.
func forget_lag() -> void:
	arrived_at.clear()
	arrival_lag.clear()
	lag_target = NAN

# The time on the sender's clock to draw at this computer's time.
func drawn_time(local: float, delay: float, dt: float) -> float:
	if not is_nan(lag_target): lag = move_toward(lag,lag_target,LAG_EASE*dt)
	return local-lag-delay

func push(state: Dictionary) -> void:
	var at := states.size()
	while at>0 and float(states[at-1].time)>float(state.time): at -= 1
	# A state for a moment already received replaces it.
	if at>0 and is_equal_approx(float(states[at-1].time),float(state.time)):
		states[at-1] = state
	else:
		states.insert(at,state)
	var newest := float(states[-1].time)
	while states.size()>2 and float(states[1].time)<newest-KEEP: states.pop_front()

func is_empty() -> bool:
	return states.is_empty()

func newest_time() -> float:
	return float(states[-1].time) if not states.is_empty() else -INF

# The car's state at this session time: blended between received states, carried on from the
# last one when none is that recent yet, or the first one before any is that old.
func sample(time: float) -> Dictionary:
	if states.is_empty(): return {}
	if time<=float(states[0].time): return states[0]
	var last: Dictionary = states[-1]
	if time>=float(last.time):
		var ahead := time-float(last.time)
		if ahead<=EXTRAPOLATE: return carried(last,ahead)
		# Waiting for news, the car stands where it was carried to.
		var waiting := carried(last,EXTRAPOLATE)
		waiting.velocity = Vector3.ZERO
		waiting.angular = Vector3.ZERO
		return waiting
	var after := 1
	while float(states[after].time)<time: after += 1
	var a: Dictionary = states[after-1]
	var b: Dictionary = states[after]
	return blend(a,b,(time-float(a.time))/(float(b.time)-float(a.time)))

static func blend(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var pose_a: Transform3D = a.pose
	var pose_b: Transform3D = b.pose
	var turn := pose_a.basis.get_rotation_quaternion().slerp(pose_b.basis.get_rotation_quaternion(),share)
	var look_a: PackedFloat32Array = a.look
	var look_b: PackedFloat32Array = b.look
	var look := look_a.duplicate()
	# Wing damage, brake glow and each wheel's drop and steer blend; the brake light and tyre
	# compound switch; wheel turn takes the shorter way round.
	for k in [0,1,2]: look[k] = lerpf(look_a[k],look_b[k],share)
	for i in range(4):
		var k := 5+i*3
		look[k] = lerpf(look_a[k],look_b[k],share)
		look[k+1] = lerpf(look_a[k+1],look_b[k+1],share)
		look[k+2] = lerp_angle(look_a[k+2],look_b[k+2],share)
	return {"time":lerpf(a.time,b.time,share),"pose":Transform3D(Basis(turn),pose_a.origin.lerp(pose_b.origin,share)),
		"velocity":(a.velocity as Vector3).lerp(b.velocity,share),"angular":(a.angular as Vector3).lerp(b.angular,share),
		"look":look,"rpm":lerpf(a.rpm,b.rpm,share),"gear":b.gear if share>0.5 else a.gear,
		"throttle":lerpf(a.throttle,b.throttle,share),"brake":lerpf(a.brake,b.brake,share),"steer":lerpf(a.steer,b.steer,share)}

# A state carried on for seconds at its speed and turning rate.
static func carried(state: Dictionary, seconds: float) -> Dictionary:
	if seconds<=0.0: return state
	var out := state.duplicate()
	var pose: Transform3D = state.pose
	var spin: Vector3 = state.angular
	var basis := pose.basis
	if spin.length_squared()>1e-8: basis = Basis(spin.normalized(),spin.length()*seconds)*basis
	out.pose = Transform3D(basis.orthonormalized(),pose.origin+(state.velocity as Vector3)*seconds)
	out.time = float(state.time)+seconds
	return out
