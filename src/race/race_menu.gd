extends CanvasLayer

signal requested(action: String)
signal settings_changed

const Profile := preload("res://src/data/driver_profile.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const CREAM := Color("#fff2d2")
const GOLD := Color("#ffcb64")
var profile: Profile
var backdrop := ColorRect.new()
var column := VBoxContainer.new()
var page := ""
var return_page := "home"
var mode := ""
var notice := ""
var capture := ""
var device_group := "keys"
# The results: the summary line, and the report drawn below it, where lines holding tabs
# form aligned tables.
var details: VBoxContainer
var summary_row: Label
var pane := PanelContainer.new()
var heading: Label
var first_button: Button
var summary := ""
var report := ""
var focus_after := ""
# Set by the race: a championship round is in progress, and the circuit of the next round.
var championship := false
var season_next := ""
# Set by the race while a championship round waits for cars still racing: the results then
# offer no way out, so every exit scores the same finished classification.
var awaiting := ""
var awaiting_row: Label
# Set by the race for the driving school: each challenge's title, brief, target and best time,
# and whether a challenge follows the one just driven.
var school_list: Array = []
var school_next := false
# Menu sounds, quiet while a page is being built so that only the player's moves sound.
var ui_voice := AudioStreamPlayer.new()
var ui_sounds := {}
var building := false
# Headings and the logo use the interface font made heavier.
var heavy := FontVariation.new()

# The title on the main menu: three slanted bars, as on the icon, and the game's name.
class Logo extends Control:
	var font: Font

	func _draw() -> void:
		var colours := [Color("#ffcb64"),Color("#e86643"),Color("#fff2d2")]
		for k in range(3):
			var y := 10.0+k*15.0
			var x := 2.0+k*9.0
			draw_colored_polygon(PackedVector2Array([Vector2(x+12,y),Vector2(x+74,y),Vector2(x+68,y+10),Vector2(x+6,y+10)]),colours[k])
		draw_string(font,Vector2(102,40),"FORMULA RACER",HORIZONTAL_ALIGNMENT_LEFT,-1,36,Color("#fff2d2"))
		draw_string(font,Vector2(104,60),"SEVEN CIRCUITS  ·  ONE SEASON",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#ffcb64"))

# Set by the race: each circuit's outline as map points, for the circuit picker.
var outlines := {}

# A circuit's shape, drawn to fit the control.
class CourseOutline extends Control:
	var points := PackedVector2Array()
	var selected := false

	func _draw() -> void:
		if points.size()<2: return
		var bounds := Rect2(points[0],Vector2.ZERO)
		for point in points: bounds = bounds.expand(point)
		var fit := minf((size.x-8.0)/maxf(bounds.size.x,1.0),(size.y-8.0)/maxf(bounds.size.y,1.0))
		var middle := size*0.5
		var shape := PackedVector2Array()
		for point in points: shape.append(middle+(point-bounds.get_center())*fit)
		shape.append(shape[0])
		draw_polyline(shape,Color("#ffcb64") if selected else Color("#a5c1b4"),2.5,true)
		draw_circle(shape[0],3.5,Color("#fff2d2"))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 4
	heavy.base_font = load("res://assets/ui_font.tres")
	heavy.variation_embolden = 0.55
	ui_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_voice)
	for kind in ["move","confirm","back"]: ui_sounds[kind] = Sound.ui_sample(kind)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#10282e80")
	backdrop.add_child(pane)
	pane.anchor_bottom = 1
	pane.offset_right = 554
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#142e32f5")
	skin.content_margin_left = 44
	skin.content_margin_right = 40
	skin.content_margin_top = 35
	skin.content_margin_bottom = 30
	pane.add_theme_stylebox_override("panel",skin)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane.add_child(scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",9)
	scroll.add_child(column)

func text_row(value: String, size: int, color: Color) -> Label:
	var item := Label.new()
	item.text = value
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	column.add_child(item)
	return item

func button(caption: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y = 42
	item.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#285055") if state=="normal" else Color("#396467")
		style.content_margin_left = 15
		if state=="focus":
			style.draw_center = false
			style.set_border_width_all(2)
			style.border_color = GOLD
		item.add_theme_stylebox_override(state,style)
	item.focus_entered.connect(play_ui.bind("move"))
	item.pressed.connect(play_ui.bind("confirm"))
	item.pressed.connect(callback)
	column.add_child(item)
	if not is_instance_valid(first_button):
		first_button = item
	if not focus_after.is_empty() and caption.begins_with(focus_after):
		item.grab_focus()
	return item

func command(caption: String, action: String) -> void:
	button(caption,func(): requested.emit(action))

func show_page(which: String) -> void:
	page = which
	capture = ""
	visible = true
	# Results tables need more room than the menu column.
	pane.offset_right = 760 if which=="results" else 554
	first_button = null
	building = true
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	if page=="home":
		var logo := Logo.new()
		logo.font = heavy
		logo.custom_minimum_size = Vector2(440,70)
		column.add_child(logo)
	else:
		text_row("FORMULA RACER",16,GOLD)
	var titles := {"home":"Race weekend","pause":"Paused","settings":"Settings","controls":"Controls","results":"Results","credits":"Credits","school":"Driving school","driver":"Driver","circuits":"Circuit","teams":"Team car"}
	heading = text_row(titles.get(page,"Formula Racer"),39,CREAM)
	heading.add_theme_font_override("font",heavy)
	match page:
		"home":
			return_page = "home"
			# The first button starts driving: the championship in progress, or a Quick Race.
			var laps := int(profile.options.laps)
			if profile.season_round>0:
				command("Championship   ·   Round %d of %d   ·   %s" % [profile.season_round,Profile.SEASON.size(),Profile.CIRCUITS[Profile.SEASON[profile.season_round-1]]],"championship")
			command("Quick Race   ·   %d %s%s" % [laps,"lap" if laps==1 else "laps","   ·   qualifying first" if profile.options.qualifying else ""],"race")
			button("Circuit    "+str(Profile.CIRCUITS[profile.circuit])+"   ›",func():
				focus_after = str(Profile.CIRCUITS[profile.circuit])
				show_page("circuits")
			)
			if profile.season_round==0:
				command("Championship   ·   %d rounds" % Profile.SEASON.size(),"championship")
			option("grid_size","Cars including you",range(2,Profile.Teams.NAMES.size()+1))
			command("Race laps    %d   ›" % laps,"change_laps")
			command("Qualifying    %s   ›" % ("On" if profile.options.qualifying else "Off"),"toggle_qualifying")
			command("Weather    %s   ›" % Profile.WEATHER_NAMES[int(profile.options.weather)],"change_weather")
			command("Time Trial   ·   Solo laps","trial")
			command("Opening-sector sprint","sprint")
			command("Driving school   ·   3 challenges","school_menu")
			button("Team car    "+Profile.Teams.NAMES[profile.options.team]+"   ›",show_page.bind("teams"))
			button("Driver    "+profile.shown_name()+"   ›",show_page.bind("driver"))
			button("Settings",show_page.bind("settings"))
			button("Credits",show_page.bind("credits"))
			command("Quit","quit")
			text_row("Time Trial best    "+Profile.clock_time(profile.best),17,GOLD)
			if profile.last_race!="":
				text_row(profile.last_race,16,CREAM)
			if profile.season_round>0:
				text_row("Championship points    %d after round %d" % [profile.season_points[0],profile.season_round-1],16,CREAM)
			if profile.last_season!="":
				text_row(profile.last_season,16,CREAM)
		"pause":
			return_page = "pause"
			command("Resume","resume")
			if mode!="school": command("Return car to track","recover")
			if not (championship and mode=="race"): command("Restart session","restart")
			if mode=="trial": command("Finish Time Trial","end_trial")
			if mode=="qualify": command("Finish qualifying","end_qualifying")
			button("Settings",show_page.bind("settings"))
			command("Retire   ·   no points this round" if championship and mode=="race" else "Main menu","home")
		"settings":
			option("sensitivity","Steering response",[0.5,0.75,1.0,1.25,1.5])
			option("dead_zone","Stick dead zone",[0.05,0.12,0.20,0.30])
			option("engine","Engine volume",[0.0,0.2,0.4,0.6,0.8,1.0])
			option("effects","Effects volume",[0.0,0.2,0.4,0.6,0.8,1.0])
			option("detail","Graphics",[0,1])
			option("fullscreen","Fullscreen",[false,true])
			option("frame_limit","Frame limit",[0,1,2,3])
			option("fps_counter","Frame counter",[false,true])
			option("rival_skill","Rival skill",[0,1,2,3])
			option("steering_aid","Steering aid",[true,false])
			option("traction_aid","Traction control",[true,false])
			option("abs","Anti-lock brakes",[true,false])
			option("stability_aid","Stability aid",[true,false])
			option("vibration","Controller vibration",[true,false])
			option("racing_line","Racing line",[0,1,2])
			option("camera_shake","Camera shake",[true,false])
			option("name_tags","Rival name tags",[true,false])
			option("music","Menu music",[0.0,0.2,0.4,0.6,0.8,1.0])
			button("Remap driving controls",show_page.bind("controls"))
			button("Back",back)
		"controls":
			var device_name := "Keyboard" if device_group=="keys" else "Controller"
			button("Device    "+device_name,swap_device)
			for action: String in Profile.TITLES:
				button(Profile.TITLES[action]+"    "+profile.binding_name(device_group,action),arm.bind(action))
			button("Restore defaults",restore_controls)
			button("Back",back)
			text_row("Arrow keys also drive. Escape or controller Start opens pause during a circuit session.",15,CREAM)
		"circuits":
			text_row("Quick Race, Time Trial, the sprint and the driving school use this circuit.",16,CREAM)
			for id: String in Profile.CIRCUITS:
				var best: float = profile.best_laps.get(id,0.0)
				var item := button("%s
%s" % [Profile.CIRCUITS[id],"Best lap    "+Profile.clock_time(best) if best>0 else "No lap set"],func():
					focus_after = "Circuit"
					requested.emit("circuit_"+id)
				)
				item.custom_minimum_size.y = 66
				var shape := CourseOutline.new()
				shape.points = outlines.get(id,PackedVector2Array())
				shape.selected = id==profile.circuit
				shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
				shape.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
				shape.offset_left = -104
				shape.offset_right = -12
				shape.offset_top = 5
				shape.offset_bottom = -5
				item.add_child(shape)
			button("Back",back)
		"school":
			text_row("Short challenges on "+str(Profile.CIRCUITS[profile.circuit])+". Beat the target time without leaving the track. Driven in the dry.",16,CREAM)
			for k in range(school_list.size()):
				var item: Dictionary = school_list[k]
				var best: float = item.best
				var target: float = item.target
				var mark := ""
				if best>0: mark = "   ·   Passed" if best<=target else "   ·   Best "+Profile.clock_time(best)
				command("%d   %s   ·   target %s%s" % [k+1,item.title,Profile.clock_time(target),mark],"school_%d" % k)
				text_row(str(item.brief),15,CREAM)
			button("Back",back)
		"teams":
			for team in range(Profile.Teams.NAMES.size()):
				var item := button(Profile.Teams.NAMES[team],func():
					profile.options.team = team
					settings_changed.emit()
					profile.save_driver()
					focus_after = "Team car"
					show_page("home")
				)
				if team==profile.options.team: item.grab_focus()
			button("Back",back)
		"driver":
			text_row("Name in results and standings",16,GOLD)
			var entry := LineEdit.new()
			entry.max_length = Profile.NAME_LENGTH
			entry.text = profile.driver_name
			entry.placeholder_text = "You"
			entry.custom_minimum_size.y = 42
			entry.add_theme_font_size_override("font_size",19)
			# The name is saved when the page is left, not on every keystroke.
			entry.text_changed.connect(func(value: String) -> void:
				profile.driver_name = Profile.clean_name(value)
			)
			entry.text_submitted.connect(func(_value: String) -> void: profile.save_driver())
			column.add_child(entry)
			button("Back",back)
		"results":
			summary_row = text_row(summary,22,GOLD)
			details = VBoxContainer.new()
			details.add_theme_constant_override("separation",4)
			column.add_child(details)
			refresh_report()
			if mode=="school":
				command("Try again","restart")
				if school_next: command("Next challenge","school_next")
				command("Driving school","school_menu")
			elif mode=="qualify":
				command("Start race","start_race")
				command("Qualify again","restart")
			elif championship and mode=="race" and awaiting!="":
				awaiting_row = text_row(awaiting,17,GOLD)
			elif championship:
				if season_next!="": command("Next round   ·   "+season_next,"championship")
			else:
				command("Race again" if mode!="trial" else "Drive again","restart")
			if not (championship and mode=="race" and awaiting!=""): command("Main menu","home")
		"credits":
			text_row("Cima, car models, scenery and audio created for Formula Racer. Monza, Spa, Suzuka, Imola, Interlagos and Silverstone layouts adapted from Tomislav Bacinger’s f1-circuits maps. Spa elevations follow the circuit operator’s published altitude markers. Imola elevations come from EU-DEM, produced using Copernicus data and information funded by the European Union. Interlagos elevations come from NASA SRTM data. Both were sampled through OpenTopoData.",18,CREAM)
			button("Back",back)
			var licenses := TextEdit.new()
			licenses.custom_minimum_size.y = 355
			licenses.editable = false
			licenses.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			var notices := PackedStringArray([preload("res://src/tracks/mapped_track.gd").MAP_LICENSE, Engine.get_license_text()])
			for entry: Dictionary in Engine.get_copyright_info():
				notices.append(str(entry.get("name","")))
				for part: Dictionary in entry.get("parts",[]):
					notices.append("\n".join(part.get("copyright",[]))+"\n"+str(part.get("license","")))
			var license_texts := Engine.get_license_info()
			for license_name: String in license_texts:
				notices.append(license_name+"\n"+str(license_texts[license_name]))
			licenses.text = "\n\n".join(notices)
			column.add_child(licenses)
	if notice!="":
		text_row(notice,16,GOLD)
	if profile.save_error:
		text_row("Local save failed. Check available disk space and folder permissions.",16,GOLD)
	if column.get_viewport().gui_get_focus_owner()==null and is_instance_valid(first_button):
		first_button.grab_focus()
	focus_after = ""
	building = false

func play_ui(kind: String) -> void:
	if building or not visible or DisplayServer.get_name()=="headless": return
	ui_voice.stream = ui_sounds[kind]
	ui_voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.6,0.00001))
	ui_voice.play()

# Draws the report: runs of lines with tabs become a table whose number columns are aligned
# right, and other lines are plain text.
func refresh_report() -> void:
	if not is_instance_valid(details): return
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var lines := report.split("
")
	var k := 0
	while k<lines.size():
		if not lines[k].contains("	"):
			var item := Label.new()
			item.text = lines[k]
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item.add_theme_font_size_override("font_size",17 if lines[k]!="" else 6)
			item.add_theme_color_override("font_color",CREAM)
			details.add_child(item)
			k += 1
			continue
		var rows: Array[PackedStringArray] = []
		var columns := 0
		while k<lines.size() and lines[k].contains("	"):
			rows.append(lines[k].split("	"))
			columns = maxi(columns,rows[rows.size()-1].size())
			k += 1
		var header := rows[0][0]=="Pos" or rows[0][0]=="Sector"
		var numeric: Array[bool] = []
		for c in range(columns):
			var all_numbers := c>0
			for r in range(1 if header else 0,rows.size()):
				var cell := rows[r][c] if c<rows[r].size() else ""
				if cell!="" and not (cell[0] in "0123456789+-—" or cell in ["On course","Did not finish","No time"]): all_numbers = false
			numeric.append(all_numbers)
		var grid := GridContainer.new()
		grid.columns = columns
		grid.add_theme_constant_override("h_separation",18)
		grid.add_theme_constant_override("v_separation",3)
		for r in range(rows.size()):
			for c in range(columns):
				var cell := Label.new()
				cell.text = rows[r][c] if c<rows[r].size() else ""
				var heading_cell := header and r==0
				cell.add_theme_font_size_override("font_size",14 if heading_cell else 17)
				cell.add_theme_color_override("font_color",GOLD if heading_cell else CREAM)
				if numeric[c]: cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				grid.add_child(cell)
		details.add_child(grid)

func option(key: String, title: String, values: Array) -> void:
	var val: Variant = profile.options[key]
	var shown := str(val)
	match key:
		"detail": shown = "Standard" if val else "Low"
		"rival_skill": shown = str(Profile.SKILL_NAMES[int(val)])
		"fullscreen","steering_aid","traction_aid","abs","stability_aid","vibration","camera_shake","name_tags","fps_counter": shown = "On" if val else "Off"
		"frame_limit": shown = str(Profile.FRAME_NAMES[int(val)])
		"effects","engine","dead_zone","music": shown = "%d%%" % roundi(float(val)*100)
		"racing_line": shown = str(Profile.LINE_NAMES[int(val)])
		"sensitivity": shown = "%.2f×" % val
	button(title+"    "+shown,func():
		profile.options[key] = values[(values.find(val)+1)%values.size()]
		settings_changed.emit()
		profile.save_driver()
		focus_after = title
		show_page(page)
	)

func back() -> void:
	play_ui("back")
	notice = ""
	match page:
		"settings": show_page(return_page)
		"controls": show_page("settings")
		"credits","school","driver","teams":
			if page=="driver": profile.save_driver()
			show_page("home")
		"circuits":
			focus_after = "Circuit"
			show_page("home")
		"pause": requested.emit("resume")
		"results":
			if not (championship and mode=="race" and awaiting!=""): requested.emit("home")

func swap_device() -> void:
	device_group = "pads" if device_group=="keys" else "keys"
	show_page("controls")

func restore_controls() -> void:
	if device_group=="keys": profile.keys = Profile.KEYS.duplicate()
	else: profile.pads = Profile.PADS.duplicate()
	profile.bind_controls()
	profile.save_driver()
	show_page("controls")

func arm(action: String) -> void:
	capture = action
	heading.text = "Assign "+str(Profile.TITLES[action]).to_lower()
	notice = ""
	var instruction := "Press a key" if device_group=="keys" else "Press a button or move a stick or trigger"
	text_row(instruction+" · Escape or controller Start cancels.",17,GOLD)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.echo:
		return
	if capture!="":
		var code := -1
		if event is InputEventKey and event.pressed:
			if event.physical_keycode==KEY_ESCAPE:
				show_page("controls")
			elif device_group=="keys":
				code = event.physical_keycode
		elif event is InputEventJoypadButton and event.pressed:
			if event.button_index==JOY_BUTTON_START: show_page("controls")
			elif device_group=="pads": code = event.button_index
		elif device_group=="pads" and event is InputEventJoypadMotion and absf(event.axis_value)>0.70:
			code = 100+2*event.axis+int(event.axis_value>0)
		if code>=0:
			var bindings := profile.keys if device_group=="keys" else profile.pads
			var owner: Variant = bindings.find_key(code)
			if not profile.allowed(device_group,code):
				notice = "That control is reserved."
			elif owner!=null and str(owner)!=capture:
				notice = "That control already operates "+str(Profile.TITLES[owner]).to_lower()+"."
			else:
				bindings[capture] = code
				profile.bind_controls()
				profile.save_driver()
				notice = ""
			focus_after = Profile.TITLES[capture]
			show_page("controls")
		get_viewport().set_input_as_handled()
	elif page=="results" and (event.is_action_pressed("key_restart") or event.is_action_pressed("pad_restart")):
		requested.emit("restart")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START and page=="pause"):
		back()
		get_viewport().set_input_as_handled()
