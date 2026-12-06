extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var start=Time.get_ticks_msec()
	var t=load("res://src/tracks/imola.gd").new()
	root.add_child(t)
	print("Build ms ",Time.get_ticks_msec()-start)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-55,30,0)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.SKY_BLUE
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=0.55
	cam.environment=env
	var sheet=Image.create(800,900,false,Image.FORMAT_RGB8)
	var row=0
	for d in [2250,2800,3400,3900]:
		var s=t.LINE+d
		for side in [-1,1]:
			var w=t.embankment_reach_at(s,side)
			print(d," side ",side," run ",w-13," drop ",t.road(s).y-t.forest_floor(t.road(s,w*side)).y)
		for col in 2:
			cam.position=t.road(s-35)+Vector3.UP*2.4 if col==0 else t.road(s,105)+Vector3.UP*26
			cam.look_at(t.road(s)+Vector3.UP*1 if col==0 else t.road(s)+Vector3.DOWN*11)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var pic=root.get_texture().get_image()
			pic.resize(400,225)
			pic.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(pic,Rect2i(0,0,400,225),Vector2i(col*400,row*225))
		row+=1
	sheet.save_png("res://imola-after.png")
	quit()
