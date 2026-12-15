extends RefCounted

# A group of neighbouring banks shares a single crowd atlas and draw surface.
# Each cross section gives the front and rear XZ coordinates in plan metres.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const UP := Vector3.UP
var surface := SurfaceTool.new()
var track
var fascia: Color
var bays: Array[Rect2] = []
# A covered bank's roof colour, and how far it reaches forward over the seats as a share of the
# stand's depth.
var roof_tint := Tribune.LIGHT
var roof_reach := 1.04

func _init(course, atlas: Material, trim: Color) -> void:
	track = course
	fascia = trim
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(atlas)

func bank(sections: Array, covered := false, rise := 0.50, gallery := false) -> void:
	var last: Array[Vector3] = []
	var u := 0.0
	for i in sections.size():
		var p: Array = sections[i]
		var front: Vector3 = track.forest_floor(track.plan_point(Vector2(p[0],p[1])))
		var rear: Vector3 = track.forest_floor(track.plan_point(Vector2(p[2],p[3])))
		var foot := minf(front.y,rear.y)-4.0
		var span := (rear-front).slide(UP)
		front.y += 1.7
		rear.y = maxf(rear.y+1.5,front.y+span.length()*rise)
		var a := Vector3(front.x,foot,front.z)
		var b := Vector3(rear.x,foot,rear.z)
		var roof := rear+UP*3.2
		var lip := roof-span*roof_reach+UP*1.3
		if i==0 or i==sections.size()-1:
			Tribune.panel(surface,a,front,rear,b,Tribune.CONCRETE)
		if i>0:
			# Reserve each bay separately so the gaps stay available for planting.
			var rect := Rect2(Vector2(front.x,front.z),Vector2.ZERO)
			for point: Vector3 in [rear,last[0],last[1]]:
				rect = rect.expand(Vector2(point.x,point.z))
			bays.append(rect.grow(3))
			var v := u+last[0].distance_to(front)/39.0
			if gallery:
				var left := last[0].lerp(last[1],0.46)
				var right := front.lerp(rear,0.46)
				var deck := UP*1.8
				Tribune.panel(surface,last[0],front,right,left,Color.WHITE,u,v)
				Tribune.panel(surface,left,right,right+deck,left+deck,Tribune.GLASS)
				Tribune.panel(surface,left+deck,right+deck,rear,last[1],Color.WHITE,u,v)
			else:
				Tribune.panel(surface,last[0],front,rear,last[1],Color.WHITE,u,v)
			Tribune.panel(surface,last[2],a,front,last[0],fascia)
			Tribune.panel(surface,last[1],rear,b,last[3],Tribune.CONCRETE)
			if covered:
				Tribune.panel(surface,last[1],rear,roof,last[4],Tribune.GLASS)
				Tribune.panel(surface,last[4],roof,lip,last[5],roof_tint)
				Tribune.panel(surface,last[5],lip,lip-UP*0.8,last[5]-UP*0.8,fascia)
				Tribune.panel(surface,roof,lip,lip-UP*0.8,roof-UP*0.5,Tribune.CONCRETE)
			u = v
		last = [front,rear,a,b,roof,lip]

func finish(label: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = surface.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(node)
