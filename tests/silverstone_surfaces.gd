extends SceneTree

# Isolated wheel-surface and graphics preset checks. Run the live grid
# separately with race_baseline.gd -- --silverstone --full-lap.
const Silverstone := preload("res://src/tracks/silverstone.gd")
const Ground := Silverstone.Boundary.Ground
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func run() -> void:
	var track := Silverstone.new()
	root.add_child(track)
	var kerb: ShaderMaterial = track.pavement_materials[Silverstone.Pavement.KERB]
	var apron: ShaderMaterial = track.pavement_materials[Silverstone.Pavement.APRON]
	var dark := track.kerb_paint(1,track.curb_dark)
	check(dark.to_html(false)==track.curb_dark.to_html(false),"Original dark stripe retained")
	check(dark.a<0.9 and track.kerb_paint(0,track.curb_light)==track.curb_light,"Only dark kerb stripes opt into recolouring")
	for on in [false,true,false]:
		track.set_ultra_scenery(on)
		check(track.ultra_extras.visible==on and track.ultra_extras.get_child_count()>0,"Ultra visibility")
		for mat: ShaderMaterial in [kerb,apron]:
			check(mat.get_shader_parameter("ultra_detail")==on and mat.get_shader_parameter("use_ultra_paint"),"Paint toggle")
		# Station, side, metres beyond kerb, wheel contact material.
		for sample: Array in [
			[2110,1,0.5,Ground.GRASS,"Luffield inside"],
			[3020,-1,1.2,Ground.SHALLOW,"Copse near gravel"],
			[3020,-1,4.0,Ground.DEEP,"Copse deep gravel"],
			[3560,1,0.3,Ground.PAINT,"Maggotts lip"],
			[3660,-1,2.0,Ground.PAINT,"Becketts apron"],
			[4160,1,0.3,Ground.TURF,"Chapel turf"],
			[5000,-1,4.0,Ground.DEEP,"Stowe gravel"],
			[5460,1,1.0,Ground.ASPHALT,"Vale escape"],
			[5580,-1,0.3,Ground.PAINT,"Club paint"],
			[5710,-1,4.0,Ground.DEEP,"Club gravel"]
		]:
			var cell := track.boundaries.at(sample[0],sample[1])
			var lane: float = track.edge_at(sample[0],sample[1])+cell.width+sample[2]
			check(cell.surface(lane,0.0)==sample[3],sample[4])
	print("FAILURES ",failures)
	quit(1 if failures else 0)
