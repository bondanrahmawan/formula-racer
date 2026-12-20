extends RefCounted

# The street level of the Las Vegas Strip Circuit: the resorts' roadside signs, LED screens on the
# fronts that face the road, and palms along the pavements behind the walls. The signs and screens
# share one mesh and one unshaded texture, so together they are one draw call.
# Each resort is on its mapped side of the road at about its mapped place; the signs' shapes, the
# pictures on the screens and the rows of palms are simplified, not surveyed.
const Signs := preload("res://src/tracks/vegas_signs.gd")
const Woodland := preload("res://src/tracks/woodland.gd")

# Letters the roof signs do not need.
const MORE_LETTERS := {"-":[0,0,0,14,0,0,0],"F":[31,16,16,30,16,16,16],"H":[17,17,17,31,17,17,17],"Q":[14,17,17,17,21,18,13],"U":[17,17,17,17,17,17,14]}

# Roadside signs as [station in lap metres, side, lines of the name, colour].
const PYLONS := [
	[2790.0,1.0,["WYNN"],Color("#a9742c")],
	[3210.0,1.0,["TREASURE","ISLAND"],Color("#8d2f6b")],
	[3500.0,-1.0,["VENETIAN"],Color("#8a5a1c")],
	[3660.0,-1.0,["CASINO","ROYALE"],Color("#a3202c")],
	[3800.0,-1.0,["HARRAHS"],Color("#6a2f8f")],
	[3960.0,-1.0,["LINQ"],Color("#1f6fa8")],
	[4000.0,1.0,["CAESARS","PALACE"],Color("#8c6a1e")],
	[4250.0,-1.0,["FLAMINGO"],Color("#d1317c")],
	[4480.0,1.0,["BELLAGIO"],Color("#2d5c9c")],
	[4800.0,-1.0,["PARIS"],Color("#2846a0")],
	[4880.0,-1.0,["PLANET","HOLLYWOOD"],Color("#9c2459")],
	[4860.0,1.0,["COSMO-","POLITAN"],Color("#4a2a8c")]
]
const PYLON_WIDTH := 7.0
const PYLON_BOARD := 11.0
const PYLON_FOOT := 9.0
const SIGN_CLEAR := 12.0
# Screens as [station, side, width, height], on the nearest building front on that side.
const SCREENS := [
	[2700.0,-1.0,26.0,7.0],[3330.0,1.0,30.0,7.5],[3735.0,-1.0,24.0,7.5],[3880.0,-1.0,28.0,9.0],
	[3905.0,1.0,24.0,7.0],[4210.0,-1.0,30.0,8.0],[4865.0,-1.0,34.0,10.0],[4960.0,-1.0,40.0,13.0],
	[5030.0,-1.0,34.0,13.0],[5440.0,1.0,24.0,8.0]
]
# The furthest a screen's building may stand from the centreline.
const SCREEN_REACH := 75.0
# Rows of palms as [from, to, side, spacing] in lap metres. The palms mapped on the Strip's median
# stand where the race's road is, so the rows follow the pavements instead. Bellagio's two rows
# and the ones at Caesars Palace are mapped; the others are like them.
const PALMS := [
	[620.0,1430.0,-1.0,30.0],[620.0,1430.0,1.0,30.0],
	[2250.0,2570.0,1.0,20.0],[2700.0,2860.0,1.0,18.0],
	[3160.0,5060.0,-1.0,16.0],[3160.0,5060.0,1.0,16.0],
	[5250.0,5800.0,1.0,24.0],[5560.0,5680.0,-1.0,24.0]
]
const PALM_LANE := 15.4
# A palm row keeps this far along the road from a grandstand, whose view it would block.
const STAND_CLEAR := 18.0

# The texture is a grid of pictures, CELL pixels each. Their backgrounds are painted at a quarter
# of the size and smoothed up, which keeps the loading short.
const CELL := Vector2i(128,192)
const ROUGH := Vector2i(32,48)
const GRID := Vector2i(6,4)

var track
var panels := SurfaceTool.new()
var atlas := Image.create(CELL.x*GRID.x,CELL.y*GRID.y,false,Image.FORMAT_RGB8)
var picture := 0
var screens := 0

func _init(owner) -> void:
	track = owner
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	atlas.fill(Color("#10121c"))

# dressing knows what ground is taken; each sign claims its own.
func build(dressing) -> void:
	for item: Array in PYLONS: pylon(dressing,item)
	for item: Array in SCREENS: screen(item)
	plant_palms(dressing)
	finish()

func corner() -> Vector2i:
	var at := Vector2i(picture%GRID.x,picture/GRID.x)*CELL
	picture += 1
	return at

func lay(rough: Image) -> Vector2i:
	var at := corner()
	rough.resize(CELL.x,CELL.y,Image.INTERPOLATE_BILINEAR)
	atlas.blit_rect(rough,Rect2i(Vector2i.ZERO,CELL),at)
	return at

# A name in lines across the top of the picture, over bands of light, inside a row of bulbs.
func paint_sign(lines: Array, colour: Color) -> Vector2i:
	var rough := Image.create(ROUGH.x,ROUGH.y,false,Image.FORMAT_RGB8)
	for y in ROUGH.y:
		for x in ROUGH.x:
			rough.set_pixel(x,y,colour.darkened(0.3) if y<23 else colour.lerp(Color("#ffe9b8"),0.5+0.5*sin(x*0.26+y*0.42)*cos(y*0.18)))
	var at := lay(rough)
	atlas.fill_rect(Rect2i(at.x,at.y+90,CELL.x,4),Color("#ffe9a8"))
	for k in range(0,CELL.x,8):
		for y in [0,CELL.y-4]: atlas.fill_rect(Rect2i(at.x+k,at.y+y,4,4),Color("#ffe9a8"))
	for k in range(0,CELL.y,8):
		for x in [0,CELL.x-4]: atlas.fill_rect(Rect2i(at.x+x,at.y+k,4,4),Color("#ffe9a8"))
	# The letters are as large as the longest line allows.
	var longest := 0
	for title: String in lines: longest = maxi(longest,title.length())
	var size := mini(118/(longest*6-1),5)
	var step := 7*size+10
	var top := 47-(step*lines.size()-10)/2
	for k in lines.size():
		var title: String = lines[k]
		var left := (CELL.x-(title.length()*6-1)*size)/2
		for i in title.length():
			var glyph: Array = Signs.LETTERS.get(title[i],MORE_LETTERS.get(title[i],[0,0,0,0,0,0,0]))
			for y in 7:
				for x in 5:
					if glyph[y] & (16>>x): atlas.fill_rect(Rect2i(at.x+left+(i*6+x)*size,at.y+top+k*step+y*size,size,size),Color("#fffbe8"))
	return at

# An abstract moving-picture still: broad sweeps of two colours.
const HUES := [[0.92,0.62],[0.55,0.83],[0.08,0.95],[0.47,0.66],[0.78,0.12]]

func paint_screen(number: int) -> Vector2i:
	var hues: Array = HUES[number%HUES.size()]
	var rough := Image.create(ROUGH.x,ROUGH.y,false,Image.FORMAT_RGB8)
	for y in ROUGH.y:
		for x in ROUGH.x:
			var wave := sin(x*0.18+number+2.2*sin(y*0.09+number*1.7))
			var tint := Color.from_hsv(hues[1],0.85,0.4).lerp(Color.from_hsv(hues[0],0.8,0.95),smoothstep(-0.8,0.8,wave))
			rough.set_pixel(x,y,tint.lerp(Color.WHITE,0.6*(1.0-smoothstep(0.0,0.35,absf(wave-0.35)))))
	return lay(rough)

# One picture on a panel: middle of the panel, its half width along the board and its height.
func add_panel(middle: Vector3, half: Vector3, height: float, at: Vector2i) -> void:
	var sheet := Vector2(atlas.get_size())
	for c: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		# Half a pixel in from the picture's edge keeps its neighbours out.
		var inside := Vector2(0.5+c.x*0.5,0.5-c.y*0.5)*(Vector2(CELL)-Vector2.ONE)+Vector2(0.5,0.5)
		panels.set_uv((Vector2(at)+inside)/sheet)
		panels.add_vertex(middle+half*c.x+Vector3.UP*height*0.5*c.y)

# Whether a hospitality deck stands on this side at lap metre s.
func by_deck(s: float, side: float) -> bool:
	for deck: Array in track.DECKS:
		if deck[2]==side and s>deck[0]-6.0 and s<deck[1]+6.0: return true
	return false

func by_stand(s: float, side: float) -> bool:
	for stand: Array in track.STANDS:
		var half: float = stand[4]*0.5+STAND_CLEAR
		if stand[3]==side and s>stand[1]-half and s<stand[2]+half: return true
	return false

# A two-sided board on a post, square to the road, at the free spot nearest its station.
func pylon(dressing, item: Array) -> void:
	for step in 25:
		var shift := (step+1)/2*6.0*(1.0 if step%2==0 else -1.0)
		var lap: float = item[0]+shift
		if by_deck(lap,item[1]) or by_stand(lap,item[1]): continue
		var s: float = track.LINE+lap
		for lane: float in [19.0,22.0,26.0,30.0]:
			var foot: Vector3 = track.forest_floor(track.road(s,item[1]*lane))
			if not track.clear_of_road(foot,lane-1.5) or track.in_building(track.flat(foot),PYLON_WIDTH*0.5+0.5): continue
			var place: Transform3D = dressing.frame(s,item[1]*lane)
			if not dressing.room_for(foot,Vector2(PYLON_WIDTH*0.5,1.0),place.basis): continue
			var out: Vector3 = track.across(s)
			out.y = 0.0
			out = out.normalized()
			var ahead: Vector3 = out.cross(Vector3.UP)
			var turn := Basis(out,Vector3.UP,ahead)
			var tall := PYLON_FOOT+PYLON_BOARD
			var dark := Color("#2b2f3a")
			var paint: StandardMaterial3D = track.material(Color.WHITE)
			var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			track.scenery.add_box(Vector3(1.6,PYLON_FOOT+0.6,1.0),Transform3D(turn,foot+Vector3.UP*(PYLON_FOOT*0.5-0.3)),paint,shade,true,dark)
			track.scenery.add_box(Vector3(PYLON_WIDTH+0.5,PYLON_BOARD+0.5,0.8),Transform3D(turn,foot+Vector3.UP*(tall-PYLON_BOARD*0.5)),paint,shade,false,dark)
			var at := paint_sign(item[2],item[3])
			if track.illumination!=null: track.illumination.signs.append(Vector3(s,item[1]*lane,item[3].h))
			var middle := foot+Vector3.UP*(tall-PYLON_BOARD*0.5)
			# The face seen by the approaching cars reads left to right across the road.
			var forward: Vector3 = track.direction(s)
			forward.y = 0.0
			forward = forward.normalized()
			add_panel(middle-forward*0.45,out*PYLON_WIDTH*0.5,PYLON_BOARD,at)
			add_panel(middle+forward*0.45,-out*PYLON_WIDTH*0.5,PYLON_BOARD,at)
			# No palm stands just in front of it.
			dressing.claim(place,Vector2(PYLON_WIDTH*0.5,SIGN_CLEAR))
			return

# The lane where a building front starts beside station s, or INF within SCREEN_REACH.
func front(s: float, side: float) -> float:
	var lane := 16.0
	while lane<SCREEN_REACH:
		if track.in_building(track.flat(track.road(s,side*lane)),0.0): return lane
		lane += 0.5
	return INF

func screen(item: Array) -> void:
	var s: float = track.LINE+item[0]
	var side: float = item[1]
	var nearest := INF
	for k in 9: nearest = minf(nearest,front(s+(k/8.0-0.5)*item[2],side))
	if nearest==INF: return
	var middle: Vector3 = track.forest_floor(track.road(s,side*(nearest-0.8)))
	var along: Vector3 = track.direction(s)
	along.y = 0.0
	along = along.normalized()
	var out: Vector3 = track.across(s)*side
	out.y = 0.0
	out = out.normalized()
	middle.y += 4.0+item[3]*0.5
	var turn := Basis(out,Vector3.UP,out.cross(Vector3.UP))
	track.scenery.add_box(Vector3(0.5,item[3]+0.8,item[2]+0.8),Transform3D(turn,middle+out*0.3),track.material(Color.WHITE),
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,false,Color("#1c2029"))
	if track.illumination!=null: track.illumination.signs.append(Vector3(s,side*nearest,HUES[screens%HUES.size()][0]))
	add_panel(middle-out*0.05,along*side*item[2]*0.5,item[3],paint_screen(screens))
	screens += 1

func plant_palms(dressing) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 702
	var palm: Mesh = Woodland.new(track,random,track.tree_material).models["palm"]
	for row: Array in PALMS:
		var lap: float = row[0]
		while lap<row[1]:
			var s: float = track.LINE+lap+random.randf_range(-1.0,1.0)
			var height := random.randf_range(8.5,12.5)
			var turn := random.randf_range(0,TAU)
			var here := lap
			lap += row[3]
			if by_deck(here,row[2]) or by_stand(here,row[2]) or track.runoff_at(s)!=0.0: continue
			var at: Vector3 = track.verge_floor(s,row[2]*PALM_LANE)
			if not track.clear_of_road(at,PALM_LANE-1.4) or track.in_pits(at,4.0) or track.in_building(track.flat(at),1.0): continue
			if not dressing.room_for(at,Vector2(0.8,0.8),Basis.IDENTITY): continue
			track.scenery.add(palm,Transform3D(Basis(Vector3.UP,turn).scaled(Vector3(height*0.5,height,height*0.5)),at+Vector3.DOWN*0.25),
				track.tree_material,GeometryInstance3D.SHADOW_CASTING_SETTING_ON,Color.WHITE,0.0,0.0,false,320.0)
			dressing.claim(Transform3D(Basis.IDENTITY,at),Vector2(0.8,0.8))

func finish() -> void:
	atlas.generate_mipmaps()
	var look := StandardMaterial3D.new()
	look.albedo_texture = ImageTexture.create_from_image(atlas)
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	var item := MeshInstance3D.new()
	item.name = "StreetSigns"
	item.mesh = panels.commit()
	item.material_override = look
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.scenery.add_child(item)
