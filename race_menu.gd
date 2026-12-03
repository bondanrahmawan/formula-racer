extends CanvasLayer

signal requested(action: String)
signal settings_changed

const Profile := preload("res://driver_profile.gd")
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
var details: Label
var heading: Label
var first_button: Button
var summary := ""
var report := ""
var focus_after := ""
# Set by the race: a championship round is in progress, and the circuit of the next round.
var championship := false
var season_next := ""
# Set by the race for the driving school: each challenge's title, brief, target and best time,
# and whether a challenge follows the one just driven.
var school_list: Array = []
var school_next := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 4
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#10282e80")
	var pane := PanelContainer.new()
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
	first_button = null
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	text_row("FORMULA RACER",16,GOLD)
	var titles := {"home":"Race weekend","pause":"Paused","settings":"Settings","controls":"Controls","results":"Results","credits":"Credits","school":"Driving school","driver":"Driver"}
	heading = text_row(titles.get(page,"Formula Racer"),39,CREAM)
	match page:
		"home":
			return_page = "home"
			button("Circuit    "+str(Profile.CIRCUITS[profile.circuit])+"   ›",func():
				focus_after = "Circuit"
				requested.emit("change_circuit")
			)
			var laps := int(profile.options.laps)
			command("Quick Race   ·   %d %s%s" % [laps,"lap" if laps==1 else "laps","   ·   qualifying first" if profile.options.qualifying else ""],"race")
			if profile.season_round>0:
				command("Championship   ·   Round %d of %d   ·   %s" % [profile.season_round,Profile.SEASON.size(),Profile.CIRCUITS[Profile.SEASON[profile.season_round-1]]],"championship")
			else:
				command("Championship   ·   %d rounds" % Profile.SEASON.size(),"championship")
			command("Race laps    %d   ›" % laps,"change_laps")
			command("Qualifying    %s   ›" % ("On" if profile.options.qualifying else "Off"),"toggle_qualifying")
			command("Weather    %s   ›" % Profile.WEATHER_NAMES[int(profile.options.weather)],"change_weather")
			command("Time Trial   ·   Solo laps","trial")
			command("Opening-sector sprint","sprint")
			command("Driving school   ·   3 challenges","school_menu")
			button("Driver    %s   ·   %s   ›" % [profile.shown_name(),Profile.PAINT_NAMES[int(profile.options.paint)]],show_page.bind("driver"))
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
			command("Main menu","home")
		"settings":
			option("sensitivity","Steering response",[0.5,0.75,1.0,1.25,1.5])
			option("dead_zone","Stick dead zone",[0.05,0.12,0.20,0.30])
			option("engine","Engine volume",[0.0,0.2,0.4,0.6,0.8,1.0])
			option("effects","Effects volume",[0.0,0.2,0.4,0.6,0.8,1.0])
			option("detail","Graphics",[0,1])
			option("fullscreen","Fullscreen",[false,true])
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
		"driver":
			text_row("Name in results and standings",16,GOLD)
			var entry := LineEdit.new()
			entry.max_length = Profile.NAME_LENGTH
			entry.text = profile.driver_name
			entry.placeholder_text = "You"
			entry.custom_minimum_size.y = 42
			entry.add_theme_font_size_override("font_size",19)
			entry.text_changed.connect(func(value: String) -> void:
				profile.driver_name = Profile.clean_name(value)
				profile.save_driver()
			)
			column.add_child(entry)
			option("paint","Car colour",range(Profile.PAINTS.size()))
			button("Back",back)
		"results":
			text_row(summary,22,GOLD)
			details = text_row(report,17,CREAM)
			if mode=="school":
				command("Try again","restart")
				if school_next: command("Next challenge","school_next")
				command("Driving school","school_menu")
			elif mode=="qualify":
				command("Start race","start_race")
				command("Qualify again","restart")
			elif championship:
				if season_next!="": command("Next round   ·   "+season_next,"championship")
			else:
				command("Race again" if mode!="trial" else "Drive again","restart")
			command("Main menu","home")
		"credits":
			text_row("Cima, car models, scenery and audio created for Formula Racer. Monza, Spa, Suzuka, Imola, Interlagos and Silverstone layouts adapted from Tomislav Bacinger’s f1-circuits maps. Spa elevations follow the circuit operator’s published altitude markers. Imola elevations come from EU-DEM, produced using Copernicus data and information funded by the European Union. Interlagos elevations come from NASA SRTM data. Both were sampled through OpenTopoData.",18,CREAM)
			button("Back",back)
			var licenses := TextEdit.new()
			licenses.custom_minimum_size.y = 355
			licenses.editable = false
			licenses.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			var notices := PackedStringArray([preload("res://mapped_track.gd").MAP_LICENSE, Engine.get_license_text()])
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

func option(key: String, title: String, values: Array) -> void:
	var val: Variant = profile.options[key]
	var shown := str(val)
	match key:
		"detail": shown = "Standard" if val else "Low"
		"rival_skill": shown = str(Profile.SKILL_NAMES[int(val)])
		"fullscreen","steering_aid","traction_aid","abs","stability_aid","vibration","camera_shake","name_tags": shown = "On" if val else "Off"
		"effects","engine","dead_zone","music": shown = "%d%%" % roundi(float(val)*100)
		"racing_line": shown = str(Profile.LINE_NAMES[int(val)])
		"paint": shown = str(Profile.PAINT_NAMES[int(val)])
		"sensitivity": shown = "%.2f×" % val
	button(title+"    "+shown,func():
		profile.options[key] = values[(values.find(val)+1)%values.size()]
		settings_changed.emit()
		profile.save_driver()
		focus_after = title
		show_page(page)
	)

func back() -> void:
	notice = ""
	match page:
		"settings": show_page(return_page)
		"controls": show_page("settings")
		"credits","school","driver": show_page("home")
		"pause": requested.emit("resume")
		"results": requested.emit("home")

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
	elif page=="results" and (event.is_action_pressed("key_restart") or event.is_action_pressed("pad_restart") or (mode=="sprint" and event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START)):
		requested.emit("restart")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START and page=="pause"):
		back()
		get_viewport().set_input_as_handled()
