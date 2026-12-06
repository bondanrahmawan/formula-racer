extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var race=load("res://src/race/race.tscn").instantiate()
	root.add_child(race)
	race.profile.persist=false
	race.select_circuit("imola",false)
	race.set_weather(false)
	race.process_mode=Node.PROCESS_MODE_DISABLED
	for node in race.find_children("*","CanvasLayer",true,false): node.visible=false
	var t=race.track
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov=65
	cam.far=4000
	var sheet=Image.create(1200,900,false,Image.FORMAT_RGB8)
	for i in 12:
		var s=t.LINE+t.length_m*i/12.0
		cam.position=t.road(s)+Vector3.UP*2.4
		cam.look_at(t.road(s+24)+Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var pic=root.get_texture().get_image()
		pic.resize(400,225)
		pic.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(pic,Rect2i(0,0,400,225),Vector2i(i%3*400,i/3*225))
	sheet.save_png("res://imola-lap.png")
	quit()
