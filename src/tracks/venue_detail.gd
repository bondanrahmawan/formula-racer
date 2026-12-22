extends RefCounted

# Local palette, summer grass stress, understorey density, typical stand occupancy.
# The circuit's mapped terrain, tree mix and building outlines remain authoritative.
const VENUES := {
	"monza":["982d26",0.27,0.54,0.97],
	"spa":["405954",0.06,0.76,0.91],
	"suzuka":["b53a35",0.14,0.65,0.95],
	"imola":["a54b38",0.28,0.43,0.94],
	"interlagos":["376855",0.16,0.48,0.95],
	"silverstone":["394e67",0.23,0.27,0.96],
	"monaco":["a62638",0.34,0.08,0.93],
	"zandvoort":["db7124",0.44,0.28,0.98],
	"mexico":["267567",0.45,0.24,0.96],
	"bahrain":["b65532",0.91,0.02,0.73],
	"jeddah":["267d83",0.84,0.04,0.79],
	"spielberg":["40547b",0.09,0.57,0.96],
	"austin":["a13d36",0.65,0.26,0.86],
	"hungaroring":["657a48",0.52,0.38,0.90],
	"barcelona":["ae4735",0.71,0.30,0.83],
	"montreal":["993637",0.15,0.57,0.94],
	"melbourne":["3e6d75",0.32,0.23,0.95],
	"las_vegas":["605084",0.85,0.03,0.81],
	"baku":["2e6c91",0.54,0.09,0.76],
	"singapore":["387d71",0.03,0.51,0.92],
	"abu_dhabi":["24888b",0.83,0.06,0.87],
	"shanghai":["a63a30",0.21,0.36,0.88],
	"portimao":["8d5536",0.68,0.32,0.78],
	"sepang":["306d72",0.07,0.81,0.72],
	"miami":["398da2",0.25,0.23,0.87],
}
# Pit gallery design in local metres. Window divisions, terrace depth,
# canopy rise at the track edge and spacing of stair/service bays.
const GALLERIES := {
	"monza": Vector4(5,1.18,0.08,5),
	"spa": Vector4(6,1.52,0.22,4),
	"suzuka": Vector4(7,1.22,0.12,5),
	"imola": Vector4(4,1.10,0.05,3),
	"interlagos": Vector4(5,1.43,0.32,4),
	"silverstone": Vector4(7,1.82,1.15,3),
	"monaco": Vector4(4,1.05,0.0,4),
	"zandvoort": Vector4(5,1.32,0.46,5),
	"mexico": Vector4(6,1.34,0.16,3),
	"bahrain": Vector4(5,1.94,0.78,4),
	"jeddah": Vector4(7,1.77,0.52,5),
	"spielberg": Vector4(6,1.63,0.37,5),
	"austin": Vector4(5,1.87,0.65,3),
	"hungaroring": Vector4(6,1.24,0.26,4),
	"barcelona": Vector4(5,1.68,0.18,4),
	"montreal": Vector4(6,1.62,0.49,3),
	"melbourne": Vector4(4,1.48,0.24,3),
	"las_vegas": Vector4(8,1.92,0.06,5),
	"baku": Vector4(4,1.19,0.21,4),
	"singapore": Vector4(7,1.86,0.29,3),
	"abu_dhabi": Vector4(8,2.05,0.81,4),
	"shanghai": Vector4(7,1.57,0.91,5),
	"portimao": Vector4(5,1.51,0.43,4),
	"sepang": Vector4(6,2.12,1.04,3),
	"miami": Vector4(6,1.98,0.38,3)
}
var gallery: Vector4
var urban := false
const STEEL := Color("#707a7e")
const DARK := Color("#28353a")
const IVORY := Color("#e1ded2")
const SAFETY := Color("#ef7026")
const RED := Color("#bd3127")
const GLASS := Color("#354856")
var accent: Color
var dryness: float
var density: float
var occupancy: float
var seed_value: int
var terrace_view := Transform3D.IDENTITY
var sites: Array[Dictionary] = []
var gates := 0
var paths := PackedVector2Array()
var understory := 0
static var wheel: CylinderMesh
static var plates: Array[ArrayMesh] = []
static var enamel: StandardMaterial3D

# Four high-contrast equipment labels share one mipmapped strip.
static func build_labels() -> void:
	if enamel!=null: return
	var image := Image.create(256,64,false,Image.FORMAT_RGB8)
	image.fill(IVORY)
	for y in 64:
		for x in 64:
			var stripe := posmod(x-y,22)<11
			image.set_pixel(x,y,RED if stripe else IVORY)
			image.set_pixel(64+x,y,DARK if stripe else Color("#f1b921"))
			if abs(x-32)<6 or abs(y-32)<6: image.set_pixel(128+x,y,Color("#207951"))
			if y>14 and y<49 and posmod(y,6)<3: image.set_pixel(192+x,y,DARK)
	image.generate_mipmaps()
	enamel = StandardMaterial3D.new()
	enamel.albedo_texture = ImageTexture.create_from_image(image)
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	for icon in 4:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv(Vector2((icon+0.03+uv.x*0.94)*0.25,0.03+uv.y*0.94))
			surface.set_normal(Vector3.LEFT)
			surface.add_vertex(Vector3(0,0.5-uv.y,uv.x-0.5))
		plates.append(surface.commit())
	wheel = CylinderMesh.new()
	wheel.radial_segments = 12
	wheel.rings = 1
	wheel.height = 0.38
	wheel.top_radius = 0.44
	wheel.bottom_radius = 0.44

func label(owner,p: Transform3D,at: Vector3,size: Vector2,icon: int) -> void:
	var pose := p*Transform3D(Basis.from_scale(Vector3(1,size.y,size.x)),at)
	owner.track.scenery.add(plates[icon],pose,enamel,GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,Color.WHITE,0,160)

func _init(id: String) -> void:
	var spec: Array = VENUES.get(id,VENUES.monza)
	accent = Color(spec[0])
	dryness = spec[1]
	density = spec[2]
	occupancy = spec[3]
	gallery = GALLERIES.get(id,GALLERIES.monza)
	urban = id in ["monaco","baku","las_vegas","singapore","jeddah","melbourne","montreal","miami"]
	seed_value = hash(id)

# Locate equipment behind the existing walls, using real bend approach/exit
# stations and the recovery opening. Leave both the opening and the escape lane free.
func place(owner) -> void:
	var track = owner.track
	build_labels()
	var options: Array[Vector3] = []
	if track.boundaries!=null and track.boundaries.access_s>=0:
		var access: float = track.boundaries.access_s
		var side: float = track.boundaries.access_side
		# Folded gates lie flush with the two ends of the rear shield.
		for offset: float in [-4.2,8.2]:
			var s := access+offset
			var gate: Transform3D = owner.frame(s,side*(track.wall_at(s,side)+4.06))
			for z: float in [-1.48,1.48]:
				owner.put(gate,Vector3(0,1.26,z),Vector3(0.11,2.52,0.11),STEEL,true)
			for y: float in [0.19,1.22,2.36]:
				owner.put(gate,Vector3(0,y,0),Vector3(0.08,0.09,3.0),IVORY)
			label(owner,gate,Vector3(-0.08,1.23,0),Vector2(1.4,0.34),0)
			gates += 1
		options.append(Vector3(access-25,side,2))
		options.append(Vector3(access+31,side,2))
	for bend: Vector2 in track.bends:
		var outside: float = track.outside_of(bend)
		var braking: float = track.target_speed(bend.x-130)-track.target_speed(bend.x+10)
		options.append(Vector3(bend.x-34,outside,braking))
		options.append(Vector3(bend.y+16,-outside,braking*0.45))
	options.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.z>b.z)
	for role in ["crane","medical","tow","power","photo","power","photo","terrace","shelter"]:
		var found := false
		for candidate in options:
			if reserve(owner,candidate.x,candidate.y,role):
				found = true
				break
		if not found:
			for candidate in options:
				if reserve(owner,candidate.x+52,-candidate.y,role): break

func reserve(owner,s: float,side: float,role: String) -> bool:
	var track = owner.track
	var half := Vector2(1.8,4.0) if role in ["crane","medical","tow"] else Vector2(1.35,2.2)
	if role=="terrace": half = Vector2(2.2,4.2)
	for site in sites:
		if absf(wrapf(s-site.s,-track.length_m*0.5,track.length_m*0.5))<74: return false
	var lane: float = side*(track.wall_at(s,side)+half.x+2.6)
	var frame: Transform3D = owner.frame(s,lane)
	if not owner.allowed(s,lane,frame,half): return false
	if track.has_method("in_building") and track.in_building(Vector2(frame.origin.x,frame.origin.z),half.length()): return false
	var along := frame.basis.z
	var up := Vector3.UP
	for end: float in [-half.y,half.y]:
		var at: float = s-end*side
		if track.tunnel_cover(at)>0 or absf(lane)-half.x<track.wall_at(at,side)+0.6: return false
		if track.boundaries!=null and track.boundaries.at(at,side).protected_exit: return false
		for x: float in [-half.x,half.x]:
			var corner := frame*Vector3(x,0,end)
			if not track.on_dry_ground(corner) or not track.clear_of_road(corner,track.half_width+1.1): return false
			if absf(owner.ground(at,lane+x*side).y-frame.origin.y)>0.48: return false
	var slope: Vector3 = owner.ground(s+2,lane)-owner.ground(s-2,lane)
	if slope.dot(along)<0: slope = -slope
	up = slope.cross(frame.basis.x).normalized()
	if up.y<0.98: return false
	frame.basis = Basis(frame.basis.x,up,frame.basis.x.cross(up)).orthonormalized()
	owner.claim(frame,half)
	sites.append({"s":s,"lane":lane,"role":role,"position":frame.origin})
	owner.put(frame,Vector3(0,-0.19,0),Vector3(half.x*2,0.44,half.y*2),Color("#787974"),true)
	match role:
		"power": power(owner,frame)
		"photo": photo(owner,frame)
		"terrace": hospitality(owner,frame)
		"shelter": shelter(owner,frame)
		_: vehicle(owner,frame,role)
	return true

func vehicle(owner,p: Transform3D,role: String) -> void:
	var medical := role=="medical"
	var body := IVORY if medical else Color("#e4a422")
	owner.put(p,Vector3(0,0.66,0),Vector3(2.38,0.56,6.3),body)
	owner.put(p,Vector3(0,1.42,-2.06),Vector3(2.32,1.16,1.96),body)
	owner.put(p,Vector3(0,1.97,-2.06),Vector3(2.34,0.76,1.98),GLASS)
	owner.put(p,Vector3(0,2.41,-2.06),Vector3(2.36,0.14,2.03),body)
	owner.put(p,Vector3(0,2.56,-2.1),Vector3(1.42,0.17,0.26),Color("#2372bb") if medical else SAFETY)
	for side: float in [-1,1]:
		for z: float in [-2.1,1.5,2.43]:
			var axle := p*Transform3D(Basis(Vector3.BACK,PI/2),Vector3(side*1.07,0.48,z))
			owner.track.scenery.add(wheel,axle,owner.paint,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,DARK,0,180)
			owner.put(p,Vector3(side*1.28,0.48,z),Vector3(0.045,0.43,0.42),STEEL)
	if medical:
		owner.put(p,Vector3(0,1.79,1.03),Vector3(2.34,1.87,4.12),IVORY)
		owner.put(p,Vector3(0,1.26,1.03),Vector3(2.38,0.28,4.13),Color("#559953"))
		label(owner,p,Vector3(-1.18,2.05,1.0),Vector2(0.85,0.85),2)
	elif role=="crane":
		owner.put(p,Vector3(0,1.38,1.75),Vector3(2.55,1.0,2.23),DARK)
		var boom := p*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(72)),Vector3(0,6.93,0.05))
		owner.put(boom,Vector3(0,0,2.34),Vector3(0.76,0.78,6.78),body)
		owner.put(boom,Vector3(0,0,-3.12),Vector3(0.48,0.52,5.24),STEEL)
		owner.put(boom,Vector3(0,0,-1.0),Vector3(0.83,0.85,0.29),DARK)
		owner.put(boom,Vector3(0,0,-5.54),Vector3(0.72,0.86,0.72),body)
		owner.put(boom,Vector3(-0.43,0.32,1.61),Vector3(0.15,0.16,4.8),DARK)
		label(owner,boom,Vector3(-0.39,0,2.74),Vector2(1.46,0.33),1)
		label(owner,p,Vector3(-1.29,1.36,1.75),Vector2(1.79,0.45),0)
		owner.put(p,Vector3(0,10.88,-1.72),Vector3(0.055,3.4,0.055),DARK)
		owner.put(p,Vector3(0,9.14,-1.72),Vector3(0.38,0.48,0.31),SAFETY)
	else:
		owner.put(p,Vector3(0,1.06,1.04),Vector3(2.50,0.20,4.16),STEEL)
		for x: float in [-0.82,0.82]:
			owner.put(p,Vector3(x,1.82,-0.88),Vector3(0.14,1.56,0.16),body)
			owner.put(p,Vector3(x,1.19,1.55),Vector3(0.41,0.09,2.65),DARK)

func power(owner,p: Transform3D) -> void:
	owner.put(p,Vector3(0,0.72,0.6),Vector3(1.26,1.35,2.1),Color("#727e66"))
	owner.put(p,Vector3(0,0.91,-1.35),Vector3(0.8,1.77,0.85),IVORY)
	for i in 6:
		owner.put(p,Vector3(-0.65,0.44+i*0.13,0.63),Vector3(0.05,0.057,1.42),DARK)
	label(owner,p,Vector3(-0.42,1.20,-1.35),Vector2(0.58,0.41),3)
	owner.put(p,Vector3(-0.84,0.085,0),Vector3(0.14,0.09,3.6),DARK)
	owner.put(p,Vector3(0,1.72,1.44),Vector3(0.12,0.8,0.12),STEEL)
	for z: float in [-1.9,0,1.9]:
		owner.put(p,Vector3(1.06,0.83,z),Vector3(0.07,1.66,0.07),STEEL)
	for y: float in [0.28,0.97,1.64]:
		owner.put(p,Vector3(1.06,y,0),Vector3(0.06,0.06,3.86),STEEL)

func photo(owner,p: Transform3D) -> void:
	for x: float in [-0.93,0.93]:
		for z: float in [-1.75,1.75]:
			owner.put(p,Vector3(x,1.16,z),Vector3(0.09,2.3,0.09),STEEL)
		owner.put(p,Vector3(x,2.23,0),Vector3(0.07,0.07,3.55),STEEL)
		var brace := p*Transform3D(Basis(Vector3.RIGHT,0.34),Vector3(x,0.71,0))
		owner.put(brace,Vector3.ZERO,Vector3(0.07,0.07,3.72),STEEL)
	owner.put(p,Vector3(0,1.32,0),Vector3(2.08,0.13,3.78),DARK)
	for z: float in [-1.1,0.58]:
		owner.track.scenery.add(owner.person,p*Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(-0.45,1.4,z)),owner.people,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,IVORY,0.0,240.0)
		owner.put(p,Vector3(-0.95,2.91,z),Vector3(0.80,0.17,0.17),DARK)
		owner.put(p,Vector3(-1.05,2.91,z),Vector3(0.36,0.19,0.19),IVORY)

# Temporary hospitality deck on a level site behind the barrier.
func hospitality(owner,p: Transform3D) -> void:
	owner.put(p,Vector3(0,0.34,0),Vector3(4.25,0.6,8.2),DARK)
	owner.put(p,Vector3(0,0.66,0),Vector3(4.3,0.10,8.3),IVORY)
	for z: float in [-3.95,0,3.95]:
		for x: float in [-1.94,1.94]:
			owner.put(p,Vector3(x,2.03,z),Vector3(0.12,2.72,0.12),STEEL)
	for x: float in [-1.04,1.04]:
		var roof := p*Transform3D(Basis(Vector3.BACK,-signf(x)*0.30),Vector3(x,3.66,0))
		owner.put(roof,Vector3.ZERO,Vector3(2.21,0.12,8.26),IVORY)
	owner.put(p,Vector3(-2.02,3.27,0),Vector3(0.12,0.31,8.25),accent)
	owner.put(p,Vector3(1.99,1.98,0),Vector3(0.09,2.6,7.96),GLASS)
	for h: float in [1.12,1.67]:
		owner.put(p,Vector3(-1.96,h,0),Vector3(0.06,0.06,8.0),STEEL)
	for i in 9:
		var at := Vector3(-1.23+0.47*(i%3),0.72,(i-4)*0.83)
		owner.track.scenery.add(owner.person,p*Transform3D(Basis(Vector3.UP,PI*0.5),at),owner.people,
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,IVORY if i%3==0 else accent,0.0,240.0)

# Street circuits get a passenger shelter and bollards. Rural sites get
# a canvas field shelter with a bench and high-visibility end posts.
func shelter(owner,p: Transform3D) -> void:
	owner.put(p,Vector3(0.8,1.22,0),Vector3(0.08,2.42,3.94),GLASS if urban else accent.darkened(0.32))
	owner.put(p,Vector3(0,2.5,0),Vector3(2.2,0.16,4.18),STEEL if urban else IVORY)
	owner.put(p,Vector3(-1.07,2.4,0),Vector3(0.09,0.22,4.15),accent)
	owner.put(p,Vector3(0.35,0.54,0),Vector3(0.48,0.11,3.45),STEEL)
	for z: float in [-1.89,1.89]:
		for x: float in [-0.9,0.82]:
			owner.put(p,Vector3(x,1.23,z),Vector3(0.09,2.48,0.09),STEEL)
		owner.put(p,Vector3(0.34,0.26,z*0.8),Vector3(0.28,0.5,0.12),DARK)
		owner.put(p,Vector3(-1.20,0.46,z),Vector3(0.15,0.9,0.15),DARK if urban else SAFETY)
		owner.put(p,Vector3(-1.20,0.82,z),Vector3(0.16,0.09,0.16),IVORY)
