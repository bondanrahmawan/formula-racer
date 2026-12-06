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
	var sites=[t.bends[2].x-100,t.bends[5].x-95,t.bends[5].x+97,t.bends[6].y+18]
	for pose in t.scenery.box_poses:
		if pose.basis.get_scale().is_equal_approx(Vector3(2.0,0.93,4.9)):
			print("Van ",pose.origin)
			sites.append(pose.origin)
	for i in mini(12,sites.size()):
		var s=sites[i] if i<4 else 0.0
		cam.position=t.road(s-64)+Vector3.UP*15 if i<4 else sites[i]+Vector3(8,5,9)
		cam.look_at(t.road(s,[-50,51,-46,t.outside_of(t.bends[6])*23][i]) if i<4 else sites[i])
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var pic=root.get_texture().get_image()
		pic.resize(400,225)
		pic.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(pic,Rect2i(0,0,400,225),Vector2i(i%3*400,i/3*225))
	sheet.save_png("res://details_tmp.png")
	quit()

