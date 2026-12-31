extends CanvasLayer

const Teams := preload("res://src/data/team_grid.gd")
const CREAM := Color("#fff2d2")
const INK := Color("#10151ced")
# The game's shared palette: carbon cards with a faint light edge, the logo's racing orange as
# the accent and a cool grey for secondary text.
const EDGE := Color("#ffffff1f")
const ACCENT := Color("#e86643")
const MUTED := Color("#9aa5b1")
const COLD_BLUE := Color("#7cc4ff")
const GOLD := Color("#ffcb64")
var speed_label := Label.new()
var gear_label := Label.new()
var message_panel: Control
# The top left card: the circuit over the place and lap before the start, the place in large type
# beside the lap in a race, and the session over the lap otherwise.
enum Heading { CIRCUIT, PLACE, SESSION }
var heading := -1
var show_circuit := true
var position_label := Label.new()
var field_label := Label.new()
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
const LIGHT_FLASH_MS := 67
const LIGHT_COLORS: Array[Color] = [Color("#38d16a"),Color("#38d16a"),Color("#38d16a"),Color("#38d16a"),Color("#ff4a3d"),Color("#ff4a3d"),Color("#ff4a3d"),Color("#4f8dff"),Color("#4f8dff"),Color("#4f8dff")]
const LIGHT_OFF := Color("#2a3c3f")
var lights: Array[ColorRect] = []
var lit_count := 0
# The weather, tyres, fuel, pit stop and damage, with warnings in colour.
var condition_label := RichTextLabel.new()
var condition_text := ""
var condition_panel: Control
# Start lights: five red lamps light one by one and all go out at the start.
var start_panel := Panel.new()
# The flag or race control's order to the player, on a card in the flag's colour.
var flag_panel := Panel.new()
var flag_label := Label.new()
var flag_style := make_card_style(YELLOW)
const YELLOW := Color("#ffd23f")
const RED := Color("#d8261c")
const GREEN := Color("#38d16a")
# The player's unserved penalty, under the position.
var penalty_panel := Panel.new()
var penalty_label := Label.new()
var penalty_seconds := 0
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
# The seconds of the gaps ahead and behind, at the right of their rows.
var gap_values: Array[Label] = [Label.new(),Label.new()]
var gap_value_colors: Array[Color] = [CREAM,CREAM]
# The gap text's colour last set, null before the first time; a colour override reshapes the label.
var gap_color: Variant = null
var gap_panel: Control
var inputs_panel: Control
# Frame counter: frames per second, average and slowest frame time over the last 2 seconds.
var fps_enabled := false
var fps_label := Label.new()
var fps_panel: Control
# The card at the top left, with the place and lap.
var heading_panel: Control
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
	# Each car's team: the main colour in the middle and the second colour as a ring around it.
	var marker_colors := PackedColorArray()
	var ring_colors := PackedColorArray()
	const RADIUS := 4.4
	const CORE := 0.68
	# The highlighted car is larger, with a gold ring outside a dark gap.
	const MARKED_SCALE := 1.3
	const GOLD_RADIUS := 7.9
	const OUTLINE := Color("#05070a")
	# The highlighted car's marker, -1 while that car is hidden.
	var marked := -1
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
		ring_colors.clear()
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

	static var _team_base_colors := PackedColorArray()
	static var _team_ring_colors := PackedColorArray()

	static func _ensure_team_colors() -> void:
		if not _team_base_colors.is_empty(): return
		_team_base_colors.resize(Teams.BASE.size())
		_team_ring_colors.resize(Teams.BASE.size())
		for t in range(Teams.BASE.size()):
			var base := Color(Teams.BASE[t])
			var accent := Color(Teams.ACCENT[t])
			_team_base_colors[t] = base
			_team_ring_colors[t] = accent if accent.get_luminance()>0.15 else base

	func update_markers(cars: Array, highlight: int) -> void:
		_ensure_team_colors()
		markers.resize(cars.size())
		marker_colors.resize(cars.size())
		ring_colors.resize(cars.size())
		var count := 0
		marked = -1
		for i in range(cars.size()):
			var car = cars[i]
			if not car.visible: continue
			markers[count] = project_point(car.position)
			if i==highlight: marked = count
			marker_colors[count] = _team_base_colors[car.team]
			ring_colors[count] = _team_ring_colors[car.team]
			count += 1
		markers.resize(count)
		marker_colors.resize(count)
		ring_colors.resize(count)
		dots.queue_redraw()

	# A second colour as dark as the dot's outline would not show, so that team's dot is all its
	# main colour.
	static func ring_color(team: int) -> Color:
		var accent := Color(Teams.ACCENT[team])
		return accent if accent.get_luminance()>0.15 else Color(Teams.BASE[team])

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
			if i!=marked: draw_marker(i,RADIUS)
		# The highlighted car last, over the others.
		if marked<0: return
		dots.draw_circle(markers[marked],GOLD_RADIUS+1.4,OUTLINE)
		dots.draw_arc(markers[marked],GOLD_RADIUS,0.0,TAU,24,GOLD,1.5,true)
		draw_marker(marked,RADIUS*MARKED_SCALE)

	func draw_marker(i: int, r: float) -> void:
		dots.draw_circle(markers[i],r+1.0,OUTLINE)
		dots.draw_circle(markers[i],r,ring_colors[i],true,-1.0,true)
		if ring_colors[i]!=marker_colors[i]: dots.draw_circle(markers[i],r*CORE,marker_colors[i],true,-1.0,true)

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

# The highlighted car, ringed in gold on the map: the player's, or the one watched.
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
	panel(Vector2(24,22),Vector2(331,64),INK)
	heading_panel = get_child(get_child_count()-1)
	place_label(circuit_label,Vector2(40,29),15,CREAM)
	# Offsets that put the three type sizes on one baseline.
	place_label(position_label,Vector2(40,22),26,CREAM)
	place_label(field_label,Vector2(40,26),14,MUTED)
	place_label(race_label,Vector2(40,54),16,CREAM)
	for item in [position_label,field_label]:
		item.size.y = 40
		item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	race_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	condition_label.bbcode_enabled = true
	condition_label.scroll_active = false
	condition_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	condition_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	condition_label.add_theme_font_size_override("normal_font_size",16)
	condition_label.add_theme_color_override("default_color",CREAM)
	add_child(condition_label)
	panel(Vector2(988,104),Vector2(268,58),INK)
	gap_panel = get_child(get_child_count()-1)
	place_label(gap_label,Vector2(1004,110),16,CREAM)
	gap_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for k in range(2):
		place_label(gap_values[k],Vector2(1180,110+k*26),16,CREAM)
		gap_values[k].size.x = 60
		gap_values[k].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
	panel(Vector2(24,92),Vector2(178,22),INK)
	fps_panel = get_child(get_child_count()-1)
	place_label(fps_label,Vector2(34,94),12,CREAM)
	fps_panel.visible = false
	fps_label.visible = false
	panel(Vector2(875,650),Vector2(381,46),INK)
	inputs_panel = get_child(get_child_count()-1)
	place_label(inputs_label,Vector2(891,661),16,CREAM)
	add_card(penalty_panel,penalty_label,make_card_style(RED),16)
	penalty_panel.position = Vector2(24,92)
	penalty_panel.size = Vector2(150,30)
	penalty_label.add_theme_color_override("font_color",Color.WHITE)
	add_card(flag_panel,flag_label,flag_style,20)
	flag_label.add_theme_color_override("font_color",Color("#10151c"))
	flag_panel.position.y = 22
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
	var text := "%d FPS    SLOWEST %.1f MS" % [roundi(1.0/maxf(average,0.0001)),slowest*1000.0]
	if fps_label.text!=text: fps_label.text = text

func _on_controller_change(_device: int,_connected: bool) -> void:
	has_controller = not Input.get_connected_joypads().is_empty()
	if not has_controller: using_pad = false

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed: using_pad = true
	elif event is InputEventJoypadMotion and absf(event.axis_value)>0.5: using_pad = true
	elif event is InputEventKey and event.pressed and not event.echo: using_pad = false

# The control hints sit at the bottom right; the panel grows to the left to fit them.
func show_hints(text: String, shown := true) -> void:
	inputs_panel.visible = shown and text!=""
	inputs_label.visible = inputs_panel.visible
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

# A hidden card filled by one centred line of text.
func add_card(card: Panel, item: Label, style: StyleBoxFlat, pixels: int) -> void:
	card.add_theme_stylebox_override("panel",style)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	add_child(card)
	item.set_anchors_preset(Control.PRESET_FULL_RECT)
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size",pixels)
	card.add_child(item)

# The flag's colour: red, green once the player may pass, orange to give a place back, otherwise yellow.
static func flag_color(text: String) -> Color:
	if text.begins_with("RED FLAG"): return RED
	if text.begins_with("GREEN FLAG") or text.contains("MAY OVERTAKE"): return GREEN
	return ACCENT if text.begins_with("GIVE POSITION BACK") else YELLOW

func show_flag(text: String) -> void:
	flag_panel.visible = text!=""
	if text=="" or flag_label.text==text: return
	flag_label.text = text
	var color := flag_color(text)
	if flag_style.bg_color!=color:
		flag_style.bg_color = color
		flag_label.add_theme_color_override("font_color",Color.WHITE if color==RED else Color("#10151c"))
	# Steps of 20 px, so a changing distance or time does not make the card shake.
	flag_panel.size = Vector2(ceilf((flag_label.get_minimum_size().x+48.0)/20.0)*20.0,46)
	flag_panel.position.x = 671.0-flag_panel.size.x*0.5

func show_penalty(seconds: int) -> void:
	if seconds==penalty_seconds: return
	penalty_seconds = seconds
	penalty_panel.visible = seconds>0
	penalty_label.text = "PENALTY +%d S" % seconds
	stack_cards()

# The penalty and the frame counter sit under the position card, whatever its height.
func stack_cards() -> void:
	penalty_panel.position.y = heading_panel.position.y+heading_panel.size.y+6.0
	fps_panel.position.y = penalty_panel.position.y+(36.0 if penalty_seconds>0 else 0.0)
	fps_label.position.y = fps_panel.position.y+2.0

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
	var lit := clampi(ceili((rpm-LIGHT_START_RPM)/(UPSHIFT_RPM-LIGHT_START_RPM)*lights.size()),0,lights.size())
	# On and off for the same time each at any frame rate.
	if rpm>=UPSHIFT_RPM-60 and Time.get_ticks_msec()%(2*LIGHT_FLASH_MS)>=LIGHT_FLASH_MS: lit = 0
	if lit==lit_count: return
	for k in range(mini(lit,lit_count),maxi(lit,lit_count)):
		lights[k].color = LIGHT_COLORS[k] if k<lit else LIGHT_OFF
	lit_count = lit

var lens_wake := -1.0
var lens_airflow := -1.0
# Edge vignette from speed (0..1), rain haze at the edges and raindrops on the nose camera.
# The rect is hidden when it has nothing to draw, so it costs nothing at low speed in the dry.
func show_lens(rush: float, mist: float, drops: float, wake := 0.0, airflow := -1.0) -> void:
	var values := Vector3(snappedf(rush,0.02),snappedf(mist,0.02),snappedf(drops,0.02))
	var show := values!=Vector3.ZERO
	if lens.visible!=show: lens.visible = show
	if not show: return
	var mat: ShaderMaterial = lens.material
	var q_wake := snappedf(wake,0.02)
	if q_wake!=lens_wake:
		lens_wake = q_wake
		mat.set_shader_parameter("wake",q_wake)
	if airflow>=0.0:
		var q_air := snappedf(airflow,0.02)
		if q_air!=lens_airflow:
			lens_airflow = q_air
			mat.set_shader_parameter("airflow",q_air)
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
func show_gaps(text: String, color := CREAM, width := 248.0, clear_values := true) -> void:
	if gap_color==null or gap_color!=color:
		gap_color = color
		gap_label.add_theme_color_override("font_color",color)
	if clear_values: show_gap_values([])
	if gap_label.size.x!=width: gap_label.size.x = width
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

# The gaps ahead and behind, as rows of [text, seconds, colour]; a row without a gap has "" for it.
func show_gap_rows(rows: Array) -> void:
	var text := ""
	for k in range(rows.size()):
		if k>0: text += "\n"
		text += str(rows[k][0])
	show_gaps(text,CREAM,184.0,false)
	show_gap_values(rows)

func show_gap_values(rows: Array) -> void:
	for k in range(gap_values.size()):
		var item := gap_values[k]
		item.visible = k<rows.size()
		if not item.visible: continue
		if item.text!=rows[k][1]: item.text = rows[k][1]
		if gap_value_colors[k]!=rows[k][2]:
			gap_value_colors[k] = rows[k][2]
			item.add_theme_color_override("font_color",rows[k][2])

func show_position(position_text: String, lap: String) -> void:
	var placed := position_text.begins_with("P") and position_text.substr(1,1).is_valid_int()
	var wanted := Heading.CIRCUIT if show_circuit else (Heading.PLACE if placed else Heading.SESSION)
	if heading!=wanted:
		heading = wanted
		circuit_label.visible = wanted==Heading.CIRCUIT
		position_label.visible = wanted==Heading.PLACE
		field_label.visible = wanted==Heading.PLACE
		position_label.text = ""
		# Emptied first: a label does not shrink below the text it holds.
		race_label.text = ""
		var placing := wanted==Heading.PLACE
		heading_panel.size = Vector2(222 if placing else 331,64 if wanted==Heading.CIRCUIT else 40)
		race_label.position = Vector2(130 if placing else 40,54 if wanted==Heading.CIRCUIT else (28 if placing else 22))
		race_label.size = Vector2(100 if placing else 299,24 if wanted==Heading.CIRCUIT else (34 if placing else 40))
		stack_cards()
		race_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if wanted==Heading.PLACE else HORIZONTAL_ALIGNMENT_LEFT
	var race_text := lap if wanted==Heading.PLACE else position_text+"     "+lap
	if race_label.text!=race_text: race_label.text = race_text
	if wanted!=Heading.PLACE: return
	var place := position_text.get_slice(" / ",0)
	if position_label.text!=place:
		position_label.text = place
		field_label.position.x = 46.0+position_label.get_minimum_size().x
	var field := "/ "+position_text.get_slice(" / ",1) if position_text.contains(" / ") else ""
	if field_label.text!=field: field_label.text = field

var _has_condition := false
var _last_condition_raw := ""
var _last_condition_warnings := {}

# The condition text, with the parts named in warnings (text to colour) in their colour.
func show_condition(text: String, warnings: Dictionary) -> void:
	condition_label.visible = text!=""
	condition_panel.visible = text!=""
	if _has_condition and text==_last_condition_raw and warnings==_last_condition_warnings: return
	_has_condition = true
	_last_condition_raw = text
	_last_condition_warnings = warnings.duplicate()
	var marked := text.replace("[","[lb]")
	for part: String in warnings:
		marked = marked.replace(part,"[color=#%s]%s[/color]" % [warnings[part].to_html(false),part])
	if condition_text==marked: return
	condition_text = marked
	condition_label.text = marked
	if text.is_empty(): return
	var font := condition_label.get_theme_font("normal_font")
	var width := minf(574.0,ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)+1.0)
	var height := ceilf(font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,width,16).y)
	condition_label.size = Vector2(width,height)
	condition_panel.size = Vector2(width+28.0,height+16.0)
	condition_panel.position.y = 696.0-condition_panel.size.y
	condition_label.position = condition_panel.position+Vector2(14,8)

# The readings that change on every frame.
func show_instruments(time: String, speed: float, gear: int, rpm: float) -> void:
	show_lights(rpm)
	if clock_label.text!=time: clock_label.text = time
	var speed_text := str(roundi(speed*3.6))
	if speed_label.text!=speed_text: speed_label.text = speed_text
	var gear_text := str(gear)
	if gear_label.text!=gear_text: gear_label.text = gear_text

func show_race(position_text: String,lap: String,time: String,record: String,banner: String,speed: float,gear: int,rpm := 0.0,condition := "",warnings := {}) -> void:
	show_instruments(time,speed,gear,rpm)
	show_condition(condition,warnings)
	show_position(position_text,lap)
	if record_label.text!=record: record_label.text = record
	message_panel.visible = not banner.is_empty()
	# Under the start lights, and under a flag.
	message_panel.position.y = 92 if start_panel.visible else (74 if flag_panel.visible else 22)
	if signal_label.text!=banner:
		signal_label.text = banner
		# A long message (a joining player's name, a pit report) wraps; the card grows to hold it.
		signal_label.size = Vector2(596,0)
		message_panel.size.y = maxf(46.0,signal_label.get_minimum_size().y+8.0)
		signal_label.size.y = message_panel.size.y-4.0
	signal_label.position.y = message_panel.position.y+2
