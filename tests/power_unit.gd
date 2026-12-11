extends SceneTree

# The hybrid power unit on its own (src/car/power_unit.gd): energy in and out of the store with
# its losses, the MGU-K's power and torque limits, the deployment taper with road speed, Manual
# Override, the per-lap harvest allowance and the saved state. No car or circuit is built.
const PowerUnit := preload("res://src/car/power_unit.gd")
# The car's physics substep: 60 ticks a second, four substeps each.
const H := 1.0/240.0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS ",description)
	else:
		push_error(description)
		failures += 1

func run() -> void:
	limits()
	taper()
	deployment()
	harvest()
	round_trip()
	lap_allowance()
	saved_state()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

# Crankshaft speed in rad/s at an engine speed in rpm.
static func omega(rpm: float) -> float:
	return rpm*TAU/60.0

func limits() -> void:
	var unit := PowerUnit.new()
	unit.reset()
	var low := unit.run(1000.0,omega(3000),30.0,H)
	print("at 3000 rpm the MGU-K gives %.1f Nm (%.1f kW)" % [low,unit.power/1000.0])
	check(is_equal_approx(low,PowerUnit.K_TORQUE),"at low revs the MGU-K is held to its torque limit")
	var high := unit.run(1000.0,omega(9000),30.0,H)
	print("at 9000 rpm the MGU-K gives %.1f Nm (%.1f kW)" % [high,unit.power/1000.0])
	check(absf(unit.power-PowerUnit.K_POWER)<1.0,"at high revs the MGU-K is held to its power limit")
	check(is_equal_approx(unit.run(40.0,omega(9000),30.0,H),40.0),"a smaller request is met exactly")
	check(unit.run(1000.0,omega(9000),30.0,0.0)==0.0 and unit.run(0.0,omega(9000),30.0,H)==0.0,"no time step or no request gives no torque")
	unit.stored = 0.0
	var braking := unit.run(-1000.0,omega(9000),60.0,H)
	check(braking<0.0 and absf(absf(unit.power)-PowerUnit.K_POWER)<1.0,"harvest is held to the same power limit, with braking torque negative")
	check(unit.run(-1000.0,PowerUnit.HARVEST_MIN_OMEGA*0.5,1.0,H)==0.0,"nothing is harvested with the crankshaft nearly stopped")

func taper() -> void:
	var unit := PowerUnit.new()
	unit.reset()
	var middle := (PowerUnit.TAPER_FULL+PowerUnit.TAPER_ZERO)*0.5
	print("taper: %.2f at 200 km/h, %.2f at %.0f km/h, %.2f at 259 km/h" % [unit.taper(200/3.6),unit.taper(middle),middle*3.6,unit.taper(PowerUnit.TAPER_ZERO)])
	check(unit.taper(PowerUnit.TAPER_FULL)==1.0 and unit.taper(30.0)==1.0,"full deployment up to the taper's start")
	check(is_equal_approx(unit.taper(middle),0.5),"deployment falls linearly through the taper")
	check(unit.taper(PowerUnit.TAPER_ZERO)==0.0 and unit.taper(80.0)==0.0,"no deployment from the taper's end")
	check(unit.run(1000.0,omega(9000),PowerUnit.TAPER_ZERO+1.0,H)==0.0,"the MGU-K gives nothing above the taper's end")
	var plain := unit.taper(65.0)
	unit.set_override(true)
	print("at 234 km/h: %.2f without Override, %.2f with it" % [plain,unit.taper(65.0)])
	check(plain<1.0 and unit.taper(65.0)==1.0,"Manual Override holds full power to a higher speed")
	check(unit.taper(PowerUnit.TAPER_ZERO)==0.0,"Manual Override still ends deployment at the same speed")
	unit.new_lap()
	check(unit.override_armed and unit.override_used,"an armed Manual Override runs on past the line to the end of its straight")
	unit.set_override(false)
	unit.new_lap()
	check(not unit.override_used,"Manual Override's extra allowance ends with the lap after it")

func deployment() -> void:
	var unit := PowerUnit.new()
	unit.reset()
	var seconds := 0.0
	var lowest := INF
	while unit.stored>0.0 and seconds<60.0:
		unit.run(1000.0,omega(9000),40.0,H)
		lowest = minf(lowest,unit.stored)
		seconds += H
	var expected := PowerUnit.STORE_WINDOW*PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY/PowerUnit.K_POWER
	print("a full store gives %.2f s of full MGU-K power (expected %.2f s) and %.3f MJ at the crankshaft" % [seconds,expected,unit.deployed_lap/1e6])
	check(absf(seconds-expected)<2.0*H,"a full store lasts as long as its energy allows")
	check(absf(unit.deployed_lap-PowerUnit.STORE_WINDOW*PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY)<1.0,"the energy deployed is the store's energy less the losses")
	check(lowest>=0.0,"the store never goes below empty")
	check(unit.run(1000.0,omega(9000),40.0,H)==0.0 and unit.deploy_limit(omega(9000),40.0)==0.0,"an empty store gives nothing")

func harvest() -> void:
	var unit := PowerUnit.new()
	unit.configure(PowerUnit.REFERENCE_LAP_M)
	unit.reset(false)
	var seconds := 0.0
	var highest := 0.0
	while unit.harvest_room()>0.0 and seconds<60.0:
		unit.run(-1000.0,omega(9000),50.0,H)
		highest = maxf(highest,unit.stored)
		seconds += H
	print("an empty store fills in %.2f s of full harvest" % seconds)
	check(highest<=PowerUnit.STORE_WINDOW and is_equal_approx(unit.stored,PowerUnit.STORE_WINDOW),"harvest fills the store to its window and no further")
	check(unit.run(-1000.0,omega(9000),50.0,H)==0.0 and unit.harvest_limit(omega(9000))==0.0,"a full store takes no more")

func round_trip() -> void:
	var unit := PowerUnit.new()
	unit.reset(false)
	var absorbed := 0.0
	for k in range(1200):
		absorbed += -unit.run(-1000.0,omega(8000),50.0,H)*omega(8000)*H
	var stored := unit.stored
	while unit.stored>0.0:
		unit.run(1000.0,omega(8000),40.0,H)
	var ratio := unit.deployed_lap/absorbed
	print("round trip: %.3f MJ harvested at the crankshaft, %.3f MJ stored, %.3f MJ deployed again (%.1f%%)" % [absorbed/1e6,stored/1e6,unit.deployed_lap/1e6,ratio*100.0])
	check(absf(ratio-pow(PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY,2.0))<0.001,"a harvested joule comes back less the four conversion losses")

func lap_allowance() -> void:
	var unit := PowerUnit.new()
	unit.configure(3337.0)
	var monaco := unit.harvest_cap
	unit.configure(1000.0)
	var short := unit.harvest_cap
	unit.configure(20000.0)
	var long := unit.harvest_cap
	print("harvest per lap: %.2f MJ at Monaco's length, %.2f MJ at 1 km, %.2f MJ at 20 km" % [monaco/1e6,short/1e6,long/1e6])
	check(is_equal_approx(monaco,PowerUnit.HARVEST_PER_REFERENCE_LAP*3337.0/PowerUnit.REFERENCE_LAP_M),"the harvest allowance follows the lap length")
	check(is_equal_approx(short,PowerUnit.HARVEST_PER_REFERENCE_LAP*PowerUnit.LAP_SCALE_RANGE.x) and is_equal_approx(long,PowerUnit.HARVEST_PER_REFERENCE_LAP*PowerUnit.LAP_SCALE_RANGE.y),"very short and very long laps are capped")
	# Harvest and deploy in turns, so the lap allowance binds before the store's window does.
	unit.configure(PowerUnit.REFERENCE_LAP_M)
	unit.reset(false)
	var most := 0.0
	for k in range(40000):
		if unit.harvest_room()<=0.0: break
		if unit.stored>=PowerUnit.STORE_WINDOW*0.9:
			while unit.stored>0.0: unit.run(1000.0,omega(9000),40.0,H)
		unit.run(-1000.0,omega(9000),50.0,H)
		most = maxf(most,unit.harvested_lap)
	print("harvested in one lap: %.3f MJ of %.3f MJ allowed" % [most/1e6,unit.harvest_cap/1e6])
	check(most<=unit.harvest_cap+0.001 and most>unit.harvest_cap-1.0,"the store takes exactly the lap's allowance and no more")
	check(unit.run(-1000.0,omega(9000),50.0,H)==0.0,"with the allowance used, braking harvests nothing")
	unit.stored = 0.0
	unit.set_override(true)
	var extra := 0.0
	for k in range(2000): extra += -unit.run(-1000.0,omega(9000),50.0,H)*omega(9000)*H*PowerUnit.K_EFFICIENCY*PowerUnit.STORE_EFFICIENCY
	print("Manual Override lets the store take %.3f MJ more" % (extra/1e6))
	check(absf(extra-PowerUnit.OVERRIDE_HARVEST)<1.0,"Manual Override adds its extra allowance")
	unit.new_lap()
	check(unit.harvested_lap==0.0 and unit.deployed_lap==0.0 and unit.harvest_room()>0.0,"a new lap clears the lap's counters")

func saved_state() -> void:
	var unit := PowerUnit.new()
	unit.reset()
	unit.run(1000.0,omega(9000),40.0,0.5)
	unit.mode = PowerUnit.Mode.PUSH
	unit.boost = true
	var copy := PowerUnit.new()
	copy.apply_state(unit.state())
	check(copy.state()==unit.state(),"the saved state brings back the same power unit")
	copy.apply_state({"stored":-5.0,"mode":99})
	check(copy.stored==0.0 and copy.mode==PowerUnit.Mode.QUALIFYING,"a broken saved state is held inside its limits")
	copy.apply_state({"stored":1e9})
	check(copy.stored==PowerUnit.STORE_WINDOW,"a saved store above its window is cut to it")
