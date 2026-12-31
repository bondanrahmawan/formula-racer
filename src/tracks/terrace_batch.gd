extends RefCounted

# A group of neighbouring banks shares a single crowd atlas and draw surface.
# Each cross section gives the front and rear XZ coordinates in plan metres.
const Tribune := preload("res://src/tracks/covered_tribune.gd")
const UP := Vector3.UP
var surface := SurfaceTool.new()
static var spectators: ArrayMesh
static var crowd: ShaderMaterial
const Seating := preload("res://src/tracks/grandstand.gd")
var track
var fascia: Color
var bays: Array[Rect2] = []
# A covered bank's roof colour, and how far it reaches forward over the seats as a share of the
# stand's depth.
var roof_tint := Tribune.LIGHT
var roof_reach := 1.04
# A tall stand seen from behind gets floor slabs, concourse openings at ground level, piers
# between bays, a stair ramp in every other bay and a roof edge, in the same surface.
var back_detail := false
# How far the front row stands above the hillside under it, in metres. A circuit with stands on
# the road's embankment, which covers the hillside there, gives more.
var front_height := 1.7

func _init(course, atlas: Material, trim: Color) -> void:
	track = course
	fascia = trim if track.venue==null else trim.lerp(track.venue.accent,0.24)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(atlas)

# Give the front rows a silhouette at driving distance. The atlas continues
# up the bank and takes over at distance, with a shared mesh for every bay.
func front_rows(a: Vector3,b: Vector3,c: Vector3,d: Vector3,u: float,covered: bool) -> void:
	if track.venue==null or a.distance_to(b)<1.4: return
	if spectators==null:
		spectators = Seating._get_shared_seated()
		crowd = spectators.surface_get_material(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(a)+track.venue.seed_value
	var along := (b-a).slide(UP).normalized()
	var basis := Basis(along,UP,along.cross(UP))
	var count := maxi(1,floori(a.distance_to(b)/0.70))
	var turnout: float = track.venue.occupancy*rng.randf_range(0.82,1.0)
	for col in count:
		var t := (col+0.5)/count
		var front := a.lerp(b,t)
		var rear := d.lerp(c,t)
		if fposmod(u+front.distance_to(a)/39.0,0.5)<0.035: continue
		for row in 3:
			if rng.randf()>turnout: continue
			var ratio := (0.32+row*0.88)/maxf(0.1,rear.distance_to(front))
			if ratio>0.9: continue
			var pos := front.lerp(rear,ratio)+along*rng.randf_range(-0.085,0.085)
			var shirt: Color = Seating.SHIRTS[rng.randi_range(0,Seating.SHIRTS.size()-1)]
			if rng.randf()<0.32: shirt = track.venue.accent
			var seat := Transform3D(basis.scaled_local(Vector3(1.12,rng.randf_range(0.92,1.21),1.0)),pos)
			track.scenery.add(spectators,seat,crowd,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				shirt.darkened(0.17 if covered else 0.0),0.0,145.0,true)

func bank(sections: Array, covered := false, rise := 0.50, gallery := false) -> void:
	var last: Array[Vector3] = []
	var u := 0.0
	for i in sections.size():
		var p: Array = sections[i]
		var front: Vector3 = track.forest_floor(track.plan_point(Vector2(p[0],p[1])))
		var rear: Vector3 = track.forest_floor(track.plan_point(Vector2(p[2],p[3])))
		var foot := minf(front.y,rear.y)-4.0
		var ground := rear.y
		var span := (rear-front).slide(UP)
		front.y += front_height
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
			var width := last[0].distance_to(front)
			var v := u+width/39.0
			front_rows(last[0],front,rear,last[1],u,covered)
			if track.venue!=null and track.venue.terrace_view==Transform3D.IDENTITY and covered and width>7:
				var outward := span.normalized()
				track.venue.terrace_view = Transform3D(Basis(outward,UP,outward.cross(UP)),front.lerp(last[0],0.5))
			if track.illumination!=null:
				var outline := PackedVector2Array()
				for point: Vector3 in [front,rear,last[1],last[0]]:
					outline.append(Vector2(point.x,point.z))
				track.illumination.structure(outline,rear.y-ground+(3.2 if covered else 0.0))
			if gallery:
				var left := last[0].lerp(last[1],0.46)
				var right := front.lerp(rear,0.46)
				var deck := UP*1.8
				Tribune.panel(surface,last[0],front,right,left,Color.WHITE,u,v)
				Tribune.panel(surface,left,right,right+deck,left+deck,Tribune.GLASS)
				Tribune.panel(surface,left+deck,right+deck,rear,last[1],Color.WHITE,u,v)
				Tribune.aisles(surface,last[0],front,right,left,u,v)
				Tribune.aisles(surface,left+deck,right+deck,rear,last[1],u,v)
			else:
				Tribune.panel(surface,last[0],front,rear,last[1],Color.WHITE,u,v)
				Tribune.aisles(surface,last[0],front,rear,last[1],u,v)
			Tribune.panel(surface,last[2],a,front,last[0],fascia)
			Tribune.panel(surface,last[1],rear,b,last[3],Tribune.CONCRETE)
			if back_detail or (covered and width>12 and rear.y-ground>5):
				back_face(last[1],rear,last[6].y,ground,last[7],span.normalized(),i,covered)
			if covered:
				Tribune.panel(surface,last[1],rear,roof,last[4],Tribune.GLASS)
				Tribune.panel(surface,last[4],roof,lip,last[5],roof_tint)
				Tribune.panel(surface,last[5],lip,lip-UP*0.8,last[5]-UP*0.8,fascia)
				Tribune.panel(surface,last[4]-UP*0.34,roof-UP*0.34,lip-UP*0.46,last[5]-UP*0.46,Color("#929ba0"))
				var supports := maxi(1,ceili(width/10.0))
				for k in supports:
					var t := (k+0.5)/supports
					var upper := last[4].lerp(roof,t)
					var end := last[5].lerp(lip,t)
					var lower := upper-UP*3.2
					var brace := upper.lerp(end,0.38)
					Tribune.panel(surface,upper,end,end-UP*0.46,upper-UP*0.32,Tribune.CONCRETE)
					Tribune.panel(surface,lower,brace,brace-UP*0.24,lower-UP*0.27,fascia)
					Tribune.panel(surface,lower,upper,upper+span.normalized()*0.23,lower+span.normalized()*0.23,SLAB)
				Tribune.panel(surface,roof,lip,lip-UP*0.8,roof-UP*0.5,Tribune.CONCRETE)
			u = v
		last = [front,rear,a,b,roof,lip,Vector3.UP*ground,span.normalized()]
		if back_detail and i==0:
			# The pier at the first end of the stand.
			pier(rear,ground,span.normalized())

const SLAB := Color("#b9bdc0")
const STAIR := Color("#9ca2a7")

# The back wall of one bay, from the top edge at left to the top edge at right. ground_* are
# the ground heights and out_* the outward directions at each end.
func back_face(left: Vector3, right: Vector3, ground_l: float, ground_r: float,
		out_l: Vector3, out_r: Vector3, index: int, covered: bool) -> void:
	var at := func(t: float, height: float, off: float) -> Vector3:
		var p := left.lerp(right,t)
		p.y = lerpf(ground_l,ground_r,t)+height
		return p+out_l.lerp(out_r,t).normalized()*off
	var tall := minf(left.y-ground_l,right.y-ground_r)
	# Floor slabs every 6 m up the wall.
	var level := 6.0
	while level<tall-2.0:
		Tribune.panel(surface,at.call(0.0,level,0.12),at.call(1.0,level,0.12),
			at.call(1.0,level+0.6,0.12),at.call(0.0,level+0.6,0.12),SLAB)
		level += 6.0
	# Concourse openings at ground level, about 6 m apart.
	var width := Vector2(right.x-left.x,right.z-left.z).length()
	var count := maxi(1,roundi(width/6.0))
	for k in count:
		var t0 := (k+0.18)/count
		var t1 := (k+0.82)/count
		Tribune.panel(surface,at.call(t0,0.0,0.15),at.call(t1,0.0,0.15),
			at.call(t1,3.2,0.15),at.call(t0,3.2,0.15),Tribune.GLASS)
	# A stair ramp climbing the bay from the concourse to the second slab.
	if index%2==1 and tall>14.0:
		var rise := minf(12.0,tall-4.0)
		Tribune.panel(surface,at.call(0.08,3.6,0.5),at.call(0.92,3.6+rise,0.5),
			at.call(0.92,5.0+rise,0.5),at.call(0.08,5.0,0.5),STAIR)
	pier(right,ground_r,out_r)
	# The roof edge: a coloured band over the glazed top of a covered stand, a coping otherwise.
	var lift := UP*(3.2 if covered else 0.0)
	var l := left+lift+out_l*0.35
	var r := right+lift+out_r*0.35
	Tribune.panel(surface,l-UP,r-UP,r+UP*0.3,l+UP*0.3,roof_tint if covered else SLAB)

# A pier 1.2 m wide from the ground to the top of the back wall.
func pier(top: Vector3, ground: float, out: Vector3) -> void:
	var side := out.cross(UP).normalized()*0.6
	var face := top+out*0.25
	var low := Vector3(face.x,ground,face.z)
	Tribune.panel(surface,low-side,low+side,face+side,face-side,SLAB)

func finish(label: String) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	surface.index()
	node.mesh = surface.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(node)
