extends SceneTree

const Scenery := preload("res://src/tracks/scenery_batch.gd")
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scenery := Scenery.new()
	root.add_child(scenery)
	var far := BoxMesh.new()
	var other := BoxMesh.new()
	var material := StandardMaterial3D.new()
	scenery.far_woodland_mesh = far
	var off := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base := Transform3D(Basis.IDENTITY,Vector3(10,3,10))
	var extra := Transform3D(Basis.IDENTITY,Vector3(20,9,20))
	scenery.add(far,base,material,off,Color.RED,300.0,0.0,false,150.0)
	scenery.add(far,extra,material,off,Color.BLUE,300.0,0.0,true,150.0)
	# Different mesh and a different LOD must remain separate.
	scenery.add(other,base,material,off,Color.RED,300.0,0.0,false,150.0)
	scenery.add(other,extra,material,off,Color.BLUE,300.0,0.0,true,150.0)
	scenery.add(far,base,material,off,Color.RED,0.0,300.0,false,150.0)
	scenery.add(far,extra,material,off,Color.BLUE,0.0,300.0,true,150.0)
	scenery.extras.visible = false
	scenery.finish()
	check(scenery.woodland_batches.size()==1,"only matching far woodland is merged")
	check(scenery.get_child_count()==4 and scenery.extras.get_child_count()==2,"other batches remain separate")
	if scenery.woodland_batches.size()==1:
		var mm: MultiMesh = scenery.woodland_batches[0][0]
		check(mm.instance_count==2 and mm.visible_instance_count==1,"Low keeps the base prefix")
		var item: MultiMeshInstance3D
		for child in scenery.get_children():
			if child is MultiMeshInstance3D and child.multimesh==mm: item = child
		check(item!=null,"merged batch is under scenery")
		if item!=null:
			check(item.position==Vector3(75,3,75),"base midpoint is unchanged")
			if DisplayServer.get_name()!="headless":
				check(item.transform*mm.get_instance_transform(0)==base and item.transform*mm.get_instance_transform(1)==extra,"instance poses are unchanged")
		if DisplayServer.get_name()!="headless":
			check(mm.get_instance_color(0).is_equal_approx(Color.RED) and mm.get_instance_color(1).is_equal_approx(Color.BLUE),"instance colors are preserved")
		else:
			print("Rendered verification needed for instance pose and color readback")
		scenery.extras.visible = true
		check(mm.visible_instance_count==-1,"Standard shows all instances")
		scenery.visible = false
		scenery.extras.visible = false
		check(mm.visible_instance_count==1,"Low applies while scenery is hidden")
		scenery.extras.visible = true
		check(mm.visible_instance_count==-1,"Standard applies while scenery is hidden")
		scenery.extras.visible = false
		scenery.visible = true
		check(mm.visible_instance_count==1,"Low persists when scenery is shown")
	var near := Scenery.new()
	root.add_child(near)
	near.near_woodland_meshes[other] = true
	near.add(other,base,material,off,Color.RED,0.0,300.0,false,150.0)
	near.add(other,extra,material,off,Color.BLUE,0.0,300.0,true,150.0)
	near.add(other,extra,material,off,Color.BLUE,0.0,200.0,true,150.0)
	near.finish()
	check(near.woodland_batches.size()==1 and near.drawn.size()==2,"near batches retain distinct ranges")
	if near.woodland_batches.size()==1:
		var crowns: MultiMesh = near.woodland_batches[0][0]
		check(crowns.instance_count==2 and crowns.visible_instance_count==-1,"both near trees visible")
		near.extras.hide()
		check(crowns.visible_instance_count==1,"Low keeps the base near tree")
		near.extras.show()
		check(crowns.visible_instance_count==-1,"near trees restored")
	near.queue_free()
	scenery.queue_free()
	print("FAILURES ",failures)
	quit(1 if failures else 0)
