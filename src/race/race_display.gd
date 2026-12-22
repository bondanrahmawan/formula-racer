extends CanvasLayer

const CREAM := Color("#fff2d2")
const INK := Color("#10151ced")
# The game's shared palette: carbon cards with a faint light edge, the logo's racing orange as
# the accent and a cool grey for secondary text.
const EDGE := Color("#ffffff1f")
const ACCENT := Color("#e86643")
const MUTED := Color("#9aa5b1")
const GOLD := Color("#ffcb64")
var speed_label := Label.new()
var gear_label := Label.new()
var message_panel: Control
var race_label := Label.new()
var circuit_label := Label.new()
var signal_label := Label.new()
var inputs_label := Label.new()
var has_controller := false
# True after the player last touched a controller, false after a key: the hints follow it.
var using_pad := false

var clock_label := Label.new()
var record_label := Label.new()
# Shift lights: green, then red, then blue as the engine nears the upshift point; all flash at the limiter.
const LIGHT_START_RPM := 6800.0
const UPSHIFT_RPM := 9300.0
const LIGHT_COLORS: Array[Color] = [Color("#38d16a"),Color("#38d16a"),Color("#38d16a"),Color("#38d16a"),Color("#ff4a3d"),Color("#ff4a3d"),Color("#ff4a3d"),Color("#4f8dff"),Color("#4f8dff"),Color("#4f8dff")]
const LIGHT_OFF := Color("#2a3c3f")
var lights: Array[ColorRect] = []
var flash := 0
var lit_count := 0
# Tyres, fuel and penalties during a race.
var condition_label := Label.new()
var condition_panel: Control
# Start lights: five red lamps light one by one and all go out at the start.
var start_panel := Panel.new()
# What a held control does, with a bar that fills while it is held.
var hold_panel := Panel.new()
var hold_label := Label.new()
var hold_bar := ColorRect.new()
var start_lamps: Array[Panel] = []
var lamp_on := StyleBoxFlat.new()
var lamp_off := StyleBoxFlat.new()
var card_style: StyleBoxFlat
# Lamps lit when the styles were last set; -1 before the first time. Setting a style override
# makes the panel redraw, so it is set only when the count changes.
var lamps_shown := -1
# Gaps to the cars ahead and behind in a race, or the delta to the best lap when timing laps.
var gap_label := Label.new()
# The gap text's colour last set, null before the first time; a colour override reshapes the label.
var gap_color: Variant = null
var gap_panel: Control
var inputs_panel: Control
# Frame counter: frames per second, average and slowest frame time over the last 2 seconds.
var fps_enabled := false
var fps_label := Label.new()
var fps_panel: Control
const FPS_RING_SIZE := 512
var fps_ring := PackedFloat32Array()
var fps_head := 0
var fps_tail := 0
var fps_count := 0
var fps_sum := 0.0
var fps_clock := 0.0
# Screen-edge vignette, rain haze and lens drops (screen_lens.gdshader), and the values last set.
var lens := ColorRect.new()
var lens_values := Vector3.ZERO
const AHEAD_GREEN := Color("#7ee08f")
const BEHIND_RED := Color("#ff8a7a")

class CourseMap extends Control:
	var outline := PackedVector2Array()
	var markers := PackedVector2Array()
	var marker_colors := PackedColorArray()
	var origin := Vector2.ZERO
	var scale_factor := 1.0
	var bg_style: StyleBoxFlat
	# The track outline stays drawn while the cars move on a separate layer.
	var dots := Node2D.new()

	func _init() -> void:
		dots.draw.connect(_draw_markers)
		add_child(dots)

	func set_course(points: PackedVector3Array) -> void:
		markers.clear()
		marker_colors.clear()
		dots.queue_redraw()
		outline.clear()
		var bounds := Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
		for point in points:
			bounds = bounds.expand(Vector2(point.x,point.z))
		scale_factor = minf(150/maxf(bounds.size.x,1),138/maxf(bounds.size.y,1))
		origin = Vector2(87,81)-bounds.get_center()*scale_factor
		for i in range(0,points.size(),4):
			outline.append(project_point(points[i]))
		outline.append(outline[0])
		queue_redraw()

	func project_point(point: Vector3) -> Vector2:
		return origin+Vector2(point.x,point.z)*scale_factor

	func update_markers(cars: Array, highlight: int) -> void:
		markers.resize(cars.size())
		marker_colors.resize(cars.size())
		var count := 0
		for i in range(cars.size()):
			var car = cars[i]
			if not car.visible: continue
			markers[count] = project_point(car.position)
			marker_colors[count] = GOLD if i==highlight else car.paint_material.albedo_color.lightened(0.22)
			count += 1
		markers.resize(count)
		marker_colors.resize(count)
		dots.queue_redraw()

	func _draw() -> void:
		if outline.size()<2: return
		if bg_style!=null: draw_style_box(bg_style,Rect2(Vector2.ZERO,size))
		else: draw_rect(Rect2(Vector2.ZERO,size),Color("#10151cdc"))
		draw_polyline(outline,Color("#05070ad0"),5.5,true)
		draw_polyline(outline,Color("#c3cbd4"),2.8,true)
		# Crisp start/finish tick mark perpendicular to the first segment.
		var tangent := (outline[1]-outline[0]).normalized()
		var across := Vector2(-tangent.y,tangent.x)*5.5
		draw_line(outline[0]-across,outline[0]+across,Color("#ffcb64"),2.2,true)

	func _draw_markers() -> void:
		if outline.size()<2: return
		for i in range(markers.size()-1,-1,-1):
			var r := 4.8 if i==0 else 3.2
			dots.draw_circle(markers[i],r+1.3,Color("#05070ae0"))
			dots.draw_circle(markers[i],r,marker_colors[i])
			if i==0: dots.draw_arc(markers[i],r+1.6,0.0,TAU,16,GOLD,1.3,true)

var map := CourseMap.new()
var map_time := -1.0

# A car alongside: a bar with an arrow pointing out at the screen edge on that side.
class SideMarker extends Control:
	var facing := -1.0

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO,size),Color("#10151cc8"))
		var edge := 6.0 if facing<0 else w-6.0
		draw_rect(Rect2(Vector2(minf(edge,edge-6.0*facing),8),Vector2(6,h-16)),Color("#ffcb64"))
		var tip := Vector2(w*0.5+facing*13.0,h*0.5)
		var back := w*0.5-facing*9.0
		draw_colored_polygon(PackedVector2Array([tip,Vector2(back,h*0.5-22),Vector2(back,h*0.5+22)]),Color("#ffcb64"))

var side_left := SideMarker.new()
var side_right := SideMarker.new()

# The 2026 hybrid's energy, above the speed: the mode and the store's charge, a bar for the
# store with the MGU-K's flow under it (deploying to the right, harvesting to the left of the
# middle), and lamps for Straight Mode, Manual Override and Boost. It redraws only when what it
# shows changes, at the resolution it shows.
class EnergyPanel extends Control:
	const MODE_NAMES := ["HARVEST","BALANCED","PUSH","QUALIFYING"]
	const MODE_COLORS := [Color("#7ee08f"),Color("#fff2d2"),Color("#e86643"),Color("#ffcb64")]
	const BAR := Rect2(12,28,179,12)
	const LOW := 0.15
	var bg_style: StyleBoxFlat
	# Charge in half percent, flow in 5 kW steps.
	var shown_charge := -1
	var shown_flow := 0
	var charge := 0.0
	var flow := 0.0
	var mode := 1
	var lamps := 0
	var override_key := ""

	func show_energy(new_mode: int, new_charge: float, kw: float, new_lamps: int, key: String) -> void:
		var charge_step := roundi(new_charge*200.0)
		var flow_step := roundi(kw/5.0)
		if new_mode==mode and charge_step==shown_charge and flow_step==shown_flow and lamps==new_lamps and key==override_key: return
		shown_charge = charge_step
		shown_flow = flow_step
		mode = new_mode
		charge = clampf(new_charge,0.0,1.0)
		flow = kw
		lamps = new_lamps
		override_key = key
		queue_redraw()

	func _draw() -> void:
		draw_style_box(bg_style,Rect2(Vector2.ZERO,size))
		var font := get_theme_default_font()
		draw_string(font,Vector2(12,21),"ENERGY",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#9aa5b1"))
		draw_string(font,Vector2(64,21),MODE_NAMES[mode],HORIZONTAL_ALIGNMENT_LEFT,-1,14,MODE_COLORS[mode])
		draw_string(font,Vector2(12,21),"%d%%" % roundi(charge*100.0),HORIZONTAL_ALIGNMENT_RIGHT,179,14,Color("#fff2d2"))
		draw_rect(BAR,Color("#05070ad0"))
		var fill := Color("#ff8a7a") if charge<LOW else Color("#58c7f3")
		if charge>0.0: draw_rect(Rect2(BAR.position,Vector2(BAR.size.x*charge,BAR.size.y)),fill)
		for k in range(1,4): draw_line(BAR.position+Vector2(BAR.size.x*k*0.25,0),BAR.position+Vector2(BAR.size.x*k*0.25,BAR.size.y),Color("#10151c"),1.0)
		# The flow: from the middle, gold for deployment, green for harvest, full width at the MGU-K's power.
		var middle := BAR.position.x+BAR.size.x*0.5
		draw_rect(Rect2(BAR.position.x,43,BAR.size.x,3),Color("#05070a90"))
		var reach := clampf(flow/165.0,-1.0,1.0)*BAR.size.x*0.5
		if absf(reach)>=1.0: draw_rect(Rect2(minf(middle,middle+reach),43,absf(reach),3),Color("#ffcb64") if reach>0.0 else Color("#7ee08f"))
		draw_line(Vector2(middle,41),Vector2(middle,48),Color("#9aa5b1"),1.0)
		var x := 12.0
		x = lamp(font,x,"AERO",lamps&2!=0,lamps&1!=0,Color("#58c7f3"))
		var ovr := "OVERRIDE" if lamps&8!=0 or override_key.is_empty() else "OVERRIDE  "+override_key
		x = lamp(font,x,ovr,lamps&8!=0,lamps&4!=0,Color("#ffcb64"))
		lamp(font,x,"BOOST",lamps&16!=0,false,Color("#e86643"))

	# A lamp at x: lit (filled), offered (outlined) or dark. Returns where the next one starts.
	func lamp(font: Font, x: float, text: String, lit: bool, offered: bool, color: Color) -> float:
		var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+10.0
		var box := Rect2(x,51,width,13)
		if lit: draw_rect(box,color)
		elif offered: draw_rect(box,color,false,1.5)
		else: draw_rect(box,Color("#ffffff14"))
		var ink := Color("#10151c") if lit else (color if offered else Color("#5b6570"))
		draw_string(font,Vector2(x+5,61),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,ink)
		return x+width+5.0

var energy := EnergyPanel.new()

func set_course(points: PackedVector3Array,title: String) -> void:
	map_time = -1.0
	map.set_course(points)
	circuit_label.text = title.to_upper()

# The highlighted car, gold on the map: the player's, or the one watched.
func update_map(cars: Array,time: float,highlight := 0) -> void:
	if time>=map_time and time-map_time<0.10: return
	map_time = time
	map.update_markers(cars,highlight)

func _ready() -> void:
	card_style = make_card_style(INK)
	map.bg_style = make_card_style(Color("#10151cdc"))
	# The screen-edge effects sit under every card.
	lens.size = Vector2(1280,720)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.material = ShaderMaterial.new()
	lens.material.shader = preload("res://src/race/screen_lens.gdshader")
	lens.visible = false
	add_child(lens)
	for marker: SideMarker in [side_left,side_right]:
		marker.size = Vector2(46,132)
		marker.position = Vector2(18 if marker==side_left else 1216,292)
		marker.facing = -1.0 if marker==side_left else 1.0
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.visible = false
		add_child(marker)
	energy.bg_style = make_card_style(INK)
	energy.position = Vector2(24,528)
	energy.size = Vector2(203,70)
	energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy.visible = false
	add_child(energy)
	map.position = Vector2(1082,473)
	map.size = Vector2(174,162)
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(map)
	panel(Vector2(24,22),Vector2(331,76),INK)
	place_label(circuit_label,Vector2(40,31),15,CREAM)
	place_label(race_label,Vector2(40,53),23,CREAM)
	panel(Vector2(988,22),Vector2(268,76),INK)
	place_label(clock_label,Vector2(1004,29),25,CREAM)
	place_label(record_label,Vector2(1004,64),15,CREAM)
	panel(Vector2(24,604),Vector2(203,92),INK)
	for k in range(LIGHT_COLORS.size()):
		var lamp := ColorRect.new()
		lamp.position = Vector2(39+k*17,614)
		lamp.size = Vector2(14,7)
		lamp.color = LIGHT_OFF
		lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lamp)
		lights.append(lamp)
	label("KM/H",Vector2(40,625),14,CREAM)
	label("GEAR",Vector2(161,625),14,CREAM)
	place_label(speed_label,Vector2(38,638),42,CREAM)
	place_label(gear_label,Vector2(168,638),42,GOLD)
	panel(Vector2(238,660),Vector2(200,36),INK)
	condition_panel = get_child(get_child_count()-1)
	place_label(condition_label,Vector2(254,628),16,CREAM)
	condition_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	condition_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel(Vector2(988,104),Vector2(268,58),INK)
	gap_panel = get_child(get_child_count()-1)
	place_label(gap_label,Vector2(1004,110),16,CREAM)
	start_panel.position = Vector2(500,24)
	start_panel.size = Vector2(280,64)
	start_panel.add_theme_stylebox_override("panel",card_style)
	start_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(start_panel)
	for style in [lamp_on,lamp_off]:
		style.set_corner_radius_all(20)
		style.set_border_width_all(3)
		style.border_color = Color("#07090c")
	lamp_on.bg_color = Color("#ff3b2f")
	lamp_off.bg_color = Color("#3a2422")
	for k in range(5):
		var lamp := Panel.new()
		lamp.position = Vector2(14+k*53,12)
		lamp.size = Vector2(40,40)
		lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lamp.add_theme_stylebox_override("panel",lamp_off)
		start_panel.add_child(lamp)
		start_lamps.append(lamp)
	start_panel.visible = false
	hold_panel.position = Vector2(480,560)
	hold_panel.size = Vector2(320,50)
	hold_panel.add_theme_stylebox_override("panel",card_style)
	hold_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_panel.visible = false
	add_child(hold_panel)
	hold_label.position = Vector2(8,6)
	hold_label.size = Vector2(304,26)
	hold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hold_label.add_theme_font_size_override("font_size",17)
	hold_label.add_theme_color_override("font_color",CREAM)
	hold_panel.add_child(hold_label)
	hold_bar.position = Vector2(16,37)
	hold_bar.size = Vector2(0,5)
	hold_bar.color = ACCENT
	hold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_panel.add_child(hold_bar)
	panel(Vector2(24,104),Vector2(331,30),INK)
	fps_panel = get_child(get_child_count()-1)
	place_label(fps_label,Vector2(40,109),15,CREAM)
	fps_panel.visible = false
	fps_label.visible = false
	panel(Vector2(875,650),Vector2(381,46),INK)
	inputs_panel = get_child(get_child_count()-1)
	place_label(inputs_label,Vector2(891,661),16,CREAM)
	signal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel(Vector2(366,22),Vector2(610,46),INK)
	message_panel = get_child(get_child_count()-1)
	place_label(signal_label,Vector2(373,24),20,CREAM)
	signal_label.size = Vector2(596,42)
	signal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	signal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	signal_label.add_theme_constant_override("outline_size",1)
	signal_label.add_theme_color_override("font_outline_color",INK)
	Input.joy_connection_changed.connect(_on_controller_change)
	_on_controller_change(0,false)
	using_pad = has_controller
	# Device changes are noticed in menus too, so the hints are right on the first frame back.
	process_mode = Node.PROCESS_MODE_ALWAYS

func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_controller_change):
		Input.joy_connection_changed.disconnect(_on_controller_change)

func _process(delta: float) -> void:
	var shown := fps_enabled and visible
	fps_panel.visible = shown
	fps_label.visible = shown
	if not shown:
		fps_head = 0
		fps_tail = 0
		fps_count = 0
		fps_sum = 0.0
		return
	if fps_ring.is_empty():
		fps_ring.resize(FPS_RING_SIZE)
	if fps_count==FPS_RING_SIZE:
		fps_sum -= fps_ring[fps_tail]
		fps_tail = (fps_tail+1)%FPS_RING_SIZE
		fps_count -= 1
	fps_ring[fps_head] = delta
	fps_head = (fps_head+1)%FPS_RING_SIZE
	fps_count += 1
	fps_sum += delta
	while fps_count>1 and fps_sum-fps_ring[fps_tail]>=2.0:
		fps_sum -= fps_ring[fps_tail]
		fps_tail = (fps_tail+1)%FPS_RING_SIZE
		fps_count -= 1
	fps_clock += delta
	if fps_clock<0.25: return
	fps_clock = 0.0
	var slowest := 0.0
	var idx := fps_tail
	for _k in range(fps_count):
		var t := fps_ring[idx]
		if t>slowest: slowest = t
		idx = (idx+1)%FPS_RING_SIZE
	var average := fps_sum/maxf(fps_count,1)
	var text := "%d FPS     %.1f MS AVERAGE     %.1f MS SLOWEST" % [roundi(1.0/maxf(average,0.0001)),average*1000.0,slowest*1000.0]
	if fps_label.text!=text: fps_label.text = text

func _on_controller_change(_device: int,_connected: bool) -> void:
	has_controller = not Input.get_connected_joypads().is_empty()
	if not has_controller: using_pad = false

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed: using_pad = true
	elif event is InputEventJoypadMotion and absf(event.axis_value)>0.5: using_pad = true
	elif event is InputEventKey and event.pressed and not event.echo: using_pad = false

# The control hints sit at the bottom right; the panel grows to the left to fit them.
func show_hints(text: String) -> void:
	if inputs_label.text==text: return
	inputs_label.text = text
	var font := inputs_label.get_theme_font("font")
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,inputs_label.get_theme_font_size("font_size")).x+32.0
	inputs_panel.size.x = clampf(width,200.0,400.0)
	inputs_panel.position.x = 1256.0-inputs_panel.size.x
	inputs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inputs_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inputs_label.size = Vector2(inputs_panel.size.x-32.0,0)
	inputs_label.size.y = inputs_label.get_minimum_size().y
	inputs_panel.size.y = inputs_label.size.y+12.0
	inputs_panel.position.y = 696.0-inputs_panel.size.y
	inputs_label.position = inputs_panel.position+Vector2(16,6)

static func make_card_style(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(8)
	s.border_width_left = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_width_top = 2
	s.border_color = EDGE
	s.shadow_color = Color(0,0,0,0.34)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0,2)
	return s

func panel(pos: Vector2, dimensions: Vector2, color: Color) -> void:
	var box := Panel.new()
	box.position = pos
	box.size = dimensions
	box.add_theme_stylebox_override("panel",card_style if color==INK else make_card_style(color))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

func place_label(item: Label, pos: Vector2, pixels: int, color: Color) -> void:
	item.position = pos
	item.add_theme_font_size_override("font_size",pixels)
	item.add_theme_color_override("font_color",color)
	add_child(item)

func label(caption: String, pos: Vector2, pixels: int, color: Color) -> void:
	var item := Label.new()
	item.text = caption
	place_label(item,pos,pixels,color)

func show_lights(rpm: float) -> void:
	flash = (flash+1)%8
	var lit := clampi(ceili((rpm-LIGHT_START_RPM)/(UPSHIFT_RPM-LIGHT_START_RPM)*lights.size()),0,lights.size())
	if rpm>=UPSHIFT_RPM-60 and flash>=4: lit = 0
	if lit==lit_count: return
	for k in range(mini(lit,lit_count),maxi(lit,lit_count)):
		lights[k].color = LIGHT_COLORS[k] if k<lit else LIGHT_OFF
	lit_count = lit

# Edge vignette from speed (0..1), rain haze at the edges and raindrops on the nose camera.
# The rect is hidden when it has nothing to draw, so it costs nothing at low speed in the dry.
func show_lens(rush: float, mist: float, drops: float) -> void:
	var values := Vector3(snappedf(rush,0.02),snappedf(mist,0.02),snappedf(drops,0.02))
	lens.visible = values!=Vector3.ZERO
	if values==lens_values: return
	lens_values = values
	var look: ShaderMaterial = lens.material
	look.set_shader_parameter("speed",values.x)
	look.set_shader_parameter("mist",values.y)
	look.set_shader_parameter("drops",values.z)

func show_start_lights(count: int, shown: bool) -> void:
	start_panel.visible = shown
	if count==lamps_shown: return
	lamps_shown = count
	for k in range(start_lamps.size()):
		start_lamps[k].add_theme_stylebox_override("panel",lamp_on if k<count else lamp_off)

# The bar fills as progress goes from 0 to 1; no text hides the panel.
func show_hold(text: String, progress: float) -> void:
	hold_panel.visible = text!=""
	if text=="": return
	if hold_label.text!=text: hold_label.text = text
	hold_bar.size.x = 288.0*clampf(progress,0.0,1.0)

# The hybrid's energy panel: hidden when car is null or has no power unit. override_key names the
# Override control, shown while Override is offered.
func show_energy(car: Node, override_offered := false, override_key := "") -> void:
	var unit = car.power_unit if car!=null else null
	energy.visible = unit!=null
	if unit==null: return
	var lamps := 0
	if car.active_aero and car.aero_zone: lamps |= 1
	if car.flap>0.5: lamps |= 2
	if override_offered: lamps |= 4
	if unit.override_armed: lamps |= 8
	if unit.boost and unit.stored>0.0: lamps |= 16
	energy.show_energy(int(unit.mode),unit.charge(),car.ers_power/1000.0,lamps,override_key if override_offered else "")

func show_side(left: bool, right: bool) -> void:
	side_left.visible = left
	side_right.visible = right

var gap_pixels := 16
var gap_lines := 0
func show_gaps(text: String, color := CREAM) -> void:
	if gap_color==null or gap_color!=color:
		gap_color = color
		gap_label.add_theme_color_override("font_color",color)
	if gap_lines!=0 and gap_label.text==text: return
	gap_label.text = text
	gap_label.visible = text!=""
	gap_panel.visible = text!=""
	# Two lines fit the panel; a longer list (the running order while watching) stretches it, in
	# smaller type for a full field so it ends above the map.
	var lines := text.count("\n")+1
	if lines==gap_lines: return
	gap_lines = lines
	var pixels := 16 if lines<=16 else 12
	if gap_pixels!=pixels:
		gap_pixels = pixels
		gap_label.add_theme_font_size_override("font_size",pixels)
	gap_panel.size.y = maxf(58.0,12.0+(21.0 if pixels==16 else 16.0)*lines)

func show_race(position_text: String,lap: String,time: String,record: String,banner: String,speed: float,gear: int,rpm := 0.0,condition := "") -> void:
	show_lights(rpm)
	if condition_label.text!=condition:
		condition_label.text = condition
		if not condition.is_empty():
			var font := condition_label.get_theme_font("font")
			var pixels := condition_label.get_theme_font_size("font_size")
			var width := minf(574.0,ceilf(font.get_string_size(condition,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x)+1.0)
			condition_label.size = Vector2(width,0)
			var height := condition_label.get_minimum_size().y
			condition_label.size.y = height
			condition_panel.size = Vector2(width+28.0,height+16.0)
			condition_panel.position.y = 696.0-condition_panel.size.y
			condition_label.position = condition_panel.position+Vector2(14,8)
	condition_label.visible = condition!=""
	condition_panel.visible = condition!=""
	var race_text := position_text+"     "+lap
	if race_label.text!=race_text: race_label.text = race_text
	if clock_label.text!=time: clock_label.text = time
	if record_label.text!=record: record_label.text = record
	var speed_text := str(roundi(speed*3.6))
	if speed_label.text!=speed_text: speed_label.text = speed_text
	var gear_text := str(gear)
	if gear_label.text!=gear_text: gear_label.text = gear_text
	message_panel.visible = not banner.is_empty()
	message_panel.position.y = 92 if start_panel.visible else 22
	if signal_label.text!=banner:
		signal_label.text = banner
		# A long message (a joining player's name, a pit report) wraps; the card grows to hold it.
		signal_label.size = Vector2(596,0)
		message_panel.size.y = maxf(46.0,signal_label.get_minimum_size().y+8.0)
		signal_label.size.y = message_panel.size.y-4.0
	signal_label.position.y = message_panel.position.y+2
