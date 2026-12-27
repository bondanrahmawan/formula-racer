extends SceneTree

const Race := preload("res://src/race/race.gd")
const Evolution := preload("res://src/tracks/track_evolution.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else:
		push_error(label)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name()!="headless":
		await render_road()
	else:
		await check_race()
	print("FAILURES ",failures)
	quit(1 if failures else 0)

func check_race() -> void:
	var race: Race = preload("res://src/race/race.tscn").instantiate()
	race.profile.file = "user://evolution_test.cfg"
	race.profile.persist = false
	race.profile.circuit = "monza"
	root.add_child(race)
	race.profile.options.grid_size = 22
	race.set_spectate(true)
	race.rival_mistakes = false
	race.random_faults = false
	race.session_wind = Vector3(3,0,0)
	race.set_weather(false)
	race.start_session("race")
	race.countdown = 0
	race.grid_intro = 0
	var map := race.surface_map
	var car := race.cars[0]
	var road: ShaderMaterial = race.track.pavement_materials[Race.Track.Pavement.ASPHALT]
	check(road.get_shader_parameter("evolution")==map.texture and car.surface_map==map,"shader and physics share the same track")
	var changed := false
	var gust := false
	for tick in range(610):
		await physics_frame
		var first := race.track.acoustics.exposure_at(car.s)
		var second := race.track.acoustics.exposure_at(race.cars[1].s)
		if car.surface_grip[0]!=1 or car.surface_grip[1]!=1: changed = true
		var shared := Evolution.wind_at(race.track.wind,race.elapsed)
		if shared!=race.track.wind and car.wind.is_equal_approx(shared*first) and race.cars[1].wind.is_equal_approx(shared*second): gust = true
	check(changed and race.cars.size()==22,"22-car traffic changes actual wheel grip")
	check(gust and race.track.wind==race.session_wind,"gust reaches cars without changing the baseline wind")
	check(Evolution.wind_at(Vector3.ZERO,8.0)==Vector3.ZERO and Evolution.wind_at(race.track.wind,16.0)==race.track.wind,"calm air and gaps between gusts")
	check(car.wheel_station(race.track.direction(car.s)*1.2)>car.s+1.0,"forward offset follows the lap")
	race.start_session("race")
	map = race.surface_map
	var s := 20.0/map.rows_per_metre
	var clean := map.sample_at(s,0)
	check(Evolution.grip(map.sample_at(s,0,false,true),0)==1.0,"untouched dry asphalt has neutral grip")
	check(clean.r==0 and clean.g==0 and clean.b==0,"restart replaces the worn surface")
	for n in range(18): map.cross_row(20,0,1.4,0,45)
	var between := 19.5/map.rows_per_metre
	var mixed := map.sample_at(between,0.25)
	var dry := map.sample_at(between,0.25,false,true)
	check(mixed.r>0 and dry.r==mixed.r and dry.g==mixed.g,"dry grip includes rubber from the second row")
	var rubber := map.sample_at(s,0)
	var marbles := map.sample_at(s,3)
	check(Evolution.grip(rubber,0)>1 and Evolution.grip(rubber,1)==1,"rubber improves dry grip only")
	check(Evolution.grip(marbles,0)<1 and map.sample_at(s,5).g==0,"marbles lower grip beside traffic")
	check(map.sample_at(s+race.track.length_m,0).is_equal_approx(rubber) and map.sample_at(s-16,0).r==0,"continuous lap seam and localized changes")
	for n in range(10): map.cross_row(20,3,0.2,0,45)
	check(map.sample_at(s,3).g<marbles.g,"cars sweep a second line clean")
	var deepest := 0.0
	for row in range(map.rows):
		var edge := map.sample_at(row/map.rows_per_metre,map.row_edges[row].y-1.5)
		deepest = maxf(deepest,Evolution.water(edge,0.4,0.4))
	check(deepest>0.6,"puddles reach standing water while the road is damp")
	for n in range(10): map.cross_row(20,-3,0.5,0.8,45)
	var cleared := map.sample_at(s,-3)
	check(Evolution.water(cleared,0.8,0.8)<0.65 and cleared.r==0,"wet traffic clears its own lane without laying rubber")
	map.advance(2.0,false,0.8)
	check(map.sample_at(s,-3).b==cleared.b,"cleared path persists after rain stops")
	map.advance(20,true,1)
	check(map.sample_at(s,-3).b==0,"rain replenishes displaced water")
	map.cross_row(20,-3,0.5,0.8,45)
	map.advance(0.1,false,0)
	check(map.sample_at(s,-3).b==0,"fully dry road retains no displacement")
	# A row that has washed clean must reactivate on a later crossing.
	map.cross_row(20,0,0.5,0.8,45,0,0,1.0)
	var film := map.residue_at(between,0.25)
	map.sample_at(between,0.25,true,true)
	check(film.r>0 and map.sampled_residue.r==film.r,"dry contact includes soil from the next row")
	map.sample_at(30.0/map.rows_per_metre,0,true,true)
	check(map.sampled_residue.r==0,"clean rows discard the previous soil sample")
	var soil := map.residue_at(s,0).r
	map.advance(1.0,true,1)
	var remaining := map.residue_at(s,0).r
	check(remaining>0.0 and remaining<soil,"rain washes fresh soil on a reused row")
	check(road.get_shader_parameter("has_soil")==true,"uploaded soil enables residue sampling")
	map.advance(1.0,true,1)
	check(map.residue_at(s,0).r<remaining and map.sample_at(s,0).b==0.0,"soil keeps washing after displaced water refills")
	check(map.has_dirt,"remaining soil keeps sampling enabled")
	map.advance(60.0,true,1)
	check(not map.has_dirt and map.residue_at(s,0).r==0,"last washed cell disables dry soil sampling")
	check(road.get_shader_parameter("has_soil")==false,"last wash restores clean pavement rendering")
	for n in range(300): map.cross_row(20,0,1,0,45)
	map.advance(1,false,0)
	map.cross_row(20,0,1,0,45)
	check(not map.dirty and not map.residue_dirty,"saturated track skips identical uploads")
	map.cross_row(0,0,1,0,45)
	var seam := -0.5/map.rows_per_metre
	var wrapped := map.sample_at(seam,0,false,true)
	check(wrapped.r>0 and wrapped.r==map.sample_at(seam,0).r,"dry grip interpolates across the finish line")
	race.set_weather(true)
	race.start_session("race")
	race.countdown = 0
	race.grid_intro = 0
	var driest := 1.0
	for tick in range(500):
		await physics_frame
		for driver in race.cars:
			if driver.speed>20 and driver.wheel_grounded[0]:
				driest = minf(driest,driver.wheel_water[0])
	check(driest<0.98 and race.line_wetness==1.0,"tyres find water cleared by earlier traffic in steady rain")
	race.start_session("trial")
	check(car.surface_map==null and road.get_shader_parameter("lap_metres")==0.0,"timed trials use a fixed surface")

# Render a small piece of asphalt with constant UVs so only the surface state changes.
class SampleCourse:
	var half_width := 7.0
	var length_m := 160.0
	var pavement_materials := {}
	func edge_at(_s: float, _side: float) -> float: return half_width
	func road(_s: float) -> Vector3: return Vector3.ZERO
	func bank_at(_s: float) -> float: return 0.0

func brightness() -> float:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	return frame.get_pixel(frame.get_width()/2,frame.get_height()/2).get_luminance()

func render_road() -> void:
	var material := ShaderMaterial.new()
	material.shader = Race.Track.ROAD_SHADER
	var course := SampleCourse.new()
	course.pavement_materials[0] = material
	var map := Evolution.new(course)
	var mesh := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in [Vector3(-4,-3,-3),Vector3(0,4,-3),Vector3(4,-3,-3)]:
		st.set_color(Color(0.6,0.6,0.6))
		st.set_uv(Vector2(0,8))
		st.set_uv2(Vector2.ZERO)
		st.set_normal(Vector3.BACK)
		st.add_vertex(point)
	mesh.mesh = st.commit()
	mesh.material_override = material
	root.add_child(mesh)
	root.add_child(Camera3D.new())
	root.add_child(DirectionalLight3D.new())
	await RenderingServer.frame_post_draw
	var clean := await brightness()
	for n in range(35): map.cross_row(1,0,1.6,0,40)
	map.advance(1,false,0)
	var rubber := await brightness()
	material.set_shader_parameter("wetness",0.75)
	material.set_shader_parameter("line_wetness",0.75)
	var wet := await brightness()
	for n in range(22): map.cross_row(1,0,0,0.75,40)
	map.advance(1,false,0.75)
	var drying := await brightness()
	print("Road luminance clean %.3f rubber %.3f wet %.3f drying %.3f" % [clean,rubber,wet,drying])
	check(clean>0.05 and rubber<clean-0.01,"rendered asphalt darkens with traffic")
	check(absf(wet-drying)>0.01,"rendered sheen responds to local drying")
