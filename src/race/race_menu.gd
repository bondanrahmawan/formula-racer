extends CanvasLayer

signal requested(action: String)
signal team_previewed(team: int)
signal team_selected
signal settings_changed
signal setup_changed

const Profile := preload("res://src/data/driver_profile.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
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
# Telemetry for the results page (race.gd telemetry_graph()); empty draws no graph.
var graph := {}
var focus_after := ""
# Set by the race: a championship round is in progress, and the circuit of the next round.
var championship := false
var season_next := ""
var history_return := "home"
var history_index := 0
# Whether the selected circuit is a night race, for the Time of day row.
var night_circuit := false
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
		draw_string(font,Vector2(104,60),"SIXTEEN CIRCUITS  ·  ONE SEASON",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#ffcb64"))

# Set by the race: the selected circuit's usual setup, and what the driver's setup gives.
var usual_setup := func() -> Dictionary: return CarSetup.base()
var setup_report := func() -> String: return ""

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

# Car data along a lap: speed in km/h in the upper panel, throttle and brake below, against
# distance from the line in km. data holds "length" (m), "best" and "reference" (telemetry.gd
# laps; reference may be empty) and "planned" (m/s at the same spacing; may be empty).
class TelemetryGraph extends Control:
	const BIN := 2.0
	const LEFT := 40.0
	const BOTTOM := 18.0
	const SPLIT := 0.68
	var data := {}

	func _draw() -> void:
		var best: Dictionary = data.get("best",{})
		var speeds: PackedFloat32Array = best.get("speed",PackedFloat32Array())
		if speeds.size()<2: return
		var font := get_theme_default_font()
		var length := float(data.get("length",speeds.size()*BIN))
		var plot := Rect2(LEFT,4.0,size.x-LEFT-4.0,size.y-BOTTOM-4.0)
		var gaps: PackedFloat32Array = data.get("delta",PackedFloat32Array())
		# Shares of the height: speed, then time against the personal best when there is one,
		# then the pedals.
		var shares := Vector3(SPLIT,0.0,1.0-SPLIT) if gaps.size()<2 else Vector3(0.50,0.24,0.26)
		var upper := Rect2(plot.position,Vector2(plot.size.x,plot.size.y*shares.x-6.0))
		var middle := Rect2(plot.position+Vector2(0,plot.size.y*shares.x),Vector2(plot.size.x,plot.size.y*shares.y-6.0))
		var lower := Rect2(plot.position+Vector2(0,plot.size.y*(shares.x+shares.y)),Vector2(plot.size.x,plot.size.y*shares.z))
		var faint := Color("#fff2d2")
		draw_rect(upper,Color("#0d2226"))
		draw_rect(lower,Color("#0d2226"))
		if gaps.size()>=2: draw_gaps(gaps,float(data.get("delta_bin",10.0)),middle,length,font,faint)
		var top := 0.0
		for value in speeds: top = maxf(top,value)
		var reference: Dictionary = data.get("reference",{})
		for value in reference.get("speed",PackedFloat32Array()): top = maxf(top,value)
		var ceiling := ceilf(top*3.6/50.0)*50.0
		# Speed lines every 50 km/h and distance marks every kilometre.
		for kmh in range(50,int(ceiling)+1,50):
			var y := upper.end.y-upper.size.y*kmh/ceiling
			draw_line(Vector2(upper.position.x,y),Vector2(upper.end.x,y),Color(faint,0.10),1.0)
			draw_string(font,Vector2(2,y+5),str(kmh),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(faint,0.7))
		for km in range(1,int(length/1000.0)+1):
			var x := plot.position.x+plot.size.x*km*1000.0/length
			draw_line(Vector2(x,plot.position.y),Vector2(x,plot.end.y),Color(faint,0.10),1.0)
			draw_string(font,Vector2(x-12,size.y-3),"%d km" % km,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(faint,0.7))
		var scale_speed := func(value: float) -> float: return upper.end.y-upper.size.y*clampf(value*3.6/ceiling,0.0,1.0)
		var planned: PackedFloat32Array = data.get("planned",PackedFloat32Array())
		draw_trace(planned,upper,length,scale_speed,Color(faint,0.35),1.5)
		draw_trace(reference.get("speed",PackedFloat32Array()),upper,length,scale_speed,Color("#6fb6d9"),1.5)
		draw_trace(speeds,upper,length,scale_speed,Color("#ffcb64"),2.0)
		var scale_pedal := func(value: float) -> float: return lower.end.y-2.0-(lower.size.y-4.0)*clampf(value,0.0,1.0)
		draw_trace(best.get("throttle",PackedFloat32Array()),lower,length,scale_pedal,Color("#6fcf7f"),1.5)
		draw_trace(best.get("brake",PackedFloat32Array()),lower,length,scale_pedal,Color("#e86643"),1.5)

	func draw_trace(values: PackedFloat32Array, area: Rect2, length: float, place: Callable, colour: Color, width: float, spacing := BIN) -> void:
		if values.size()<2: return
		# One point per screen pixel is enough; a long lap has thousands of samples.
		var step := maxi(1,floori(values.size()/maxf(area.size.x,1.0)))
		var points := PackedVector2Array()
		for k in range(0,values.size(),step):
			if not is_finite(values[k]): continue
			points.append(Vector2(area.position.x+area.size.x*minf(k*spacing/length,1.0),place.call(values[k])))
		if points.size()>=2: draw_polyline(points,colour,width,true)

	# Seconds behind (above the middle line) or ahead of the personal best along the lap, on a
	# scale that fits the largest gap, in steps of a tenth of a second.
	func draw_gaps(gaps: PackedFloat32Array, spacing: float, area: Rect2, length: float, font: Font, faint: Color) -> void:
		draw_rect(area,Color("#0d2226"))
		var widest := 0.1
		for value in gaps:
			if is_finite(value): widest = maxf(widest,absf(value))
		widest = ceilf(widest*10.0)/10.0
		var middle := area.position.y+area.size.y*0.5
		draw_line(Vector2(area.position.x,middle),Vector2(area.end.x,middle),Color(faint,0.35),1.0)
		draw_string(font,Vector2(2,area.position.y+12),"+%.1f" % widest,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(faint,0.7))
		draw_string(font,Vector2(2,area.end.y-2),"-%.1f" % widest,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(faint,0.7))
		var scale_gap := func(value: float) -> float: return middle-(area.size.y*0.5-2.0)*clampf(value/widest,-1.0,1.0)
		draw_trace(gaps,area,length,scale_gap,Color("#ffcb64"),2.0,spacing)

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
	if page=="teams" and which!=page:
		team_previewed.emit(profile.options.team)
	page = which
	capture = ""
	visible = true
	# Results tables need more room than the menu column.
	pane.offset_right = 900 if which=="history" else (760 if which=="results" else 554)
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
	var titles := {"home":"Race weekend","history":"Championship history","pause":"Paused","settings":"Settings","controls":"Controls","results":"Results","credits":"Credits","school":"Driving school","driver":"Driver","circuits":"Circuit","teams":"Team car","pit_tyres":"Choose pit tyres","setup":"Car setup"}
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
			option("start_tyre","Starting tyres",[Profile.Tyres.SOFT,Profile.Tyres.HARD,Profile.Tyres.INTER,Profile.Tyres.WET])
			command("Race laps    %d   ›" % laps,"change_laps")
			command("Qualifying    %s   ›" % ("On" if profile.options.qualifying else "Off"),"toggle_qualifying")
			command("Weather    %s   ›" % Profile.WEATHER_NAMES[int(profile.options.weather)],"change_weather")
			var time := int(profile.options.time_of_day)
			var shown_time: String = Profile.TIME_NAMES[time]
			if time==0: shown_time += " (night)" if night_circuit else " (day)"
			command("Time of day    %s   ›" % shown_time,"change_time")
			command("Time Trial   ·   Solo laps","trial")
			command("Opening-sector sprint","sprint")
			command("Driving school   ·   3 challenges","school_menu")
			button("Car setup    %s   ›" % CarSetup.describe(own_setup()),show_page.bind("setup"))
			button("Team car    "+Profile.Teams.NAMES[profile.options.team]+"   ›",show_page.bind("teams"))
			button("Driver    "+profile.shown_name()+"   ›",show_page.bind("driver"))
			button("Settings",show_page.bind("settings"))
			button("Credits",show_page.bind("credits"))
			command("Quit","quit")
			text_row("Time Trial best    "+Profile.clock_time(profile.best),17,GOLD)
			if profile.last_race!="":
				text_row(profile.last_race,16,CREAM)
			if not profile.championship_history.is_empty(): button("Championship history",open_history)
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
			option("radio_volume","Engineer voice",[0.0,0.2,0.4,0.6,0.8,1.0])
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
				var item := button("%s\n%s" % [Profile.CIRCUITS[id],"Best lap    "+Profile.clock_time(best) if best>0 else "No lap set"],func():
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
		"setup":
			var own := own_setup()
			text_row(str(Profile.CIRCUITS[profile.circuit]),20,GOLD)
			setup_option("Wing level","wing",range(1,CarSetup.WINGS+1),own)
			setup_option("Gearing","gearing",[CarSetup.STANDARD,CarSetup.LONG],own)
			setup_option("Brake balance","brake",CarSetup.BALANCES,own)
			button("Use the circuit's usual setup",func():
				profile.setups.erase(profile.circuit)
				setup_saved("Use the circuit's usual setup")
			)
			text_row(setup_report.call(),16,CREAM)
			text_row("Wing: less is faster on the straights, more grips harder in the bends. Long gears run on to a higher speed in a slipstream or thin air but pull a little less out of corners. Brakes stop soonest at 52 to 56% front; further back the rears lock first, which can spin the car without ABS.",14,CREAM)
			text_row("Rivals run the usual setup here: "+CarSetup.describe(usual_setup.call()),14,GOLD)
		"pit_tyres":
			command(Profile.Tyres.description(Profile.Tyres.SOFT),"box_soft")
			command(Profile.Tyres.description(Profile.Tyres.HARD),"box_hard")
			command(Profile.Tyres.description(Profile.Tyres.INTER),"box_inter")
			command(Profile.Tyres.description(Profile.Tyres.WET),"box_wet")
			command("Stay out","resume")
		"teams":
			text_row("Hover or move through the teams to preview. Select a team to drive its car.",16,CREAM)
			for team in range(Profile.Teams.NAMES.size()):
				var item := button(Profile.Teams.NAMES[team],select_team.bind(team))
				item.focus_entered.connect(team_previewed.emit.bind(team))
				item.mouse_entered.connect(item.grab_focus)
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
			if not graph.is_empty():
				var key := "Speed along your best lap:  gold this session  ·  blue personal best" if not (graph.reference as Dictionary).is_empty() else "Speed along your best lap:  gold this session"
				var gaps: PackedFloat32Array = graph.get("delta",PackedFloat32Array())
				var middle := "  Then seconds behind the personal best (up) or ahead of it (down)." if gaps.size()>=2 else ""
				text_row(key+"  ·  faint the planned speed."+middle+"  Below: throttle green, brake red.",15,CREAM)
				var drawing := TelemetryGraph.new()
				drawing.data = graph
				drawing.custom_minimum_size = Vector2(0,310 if gaps.size()>=2 else 250)
				column.add_child(drawing)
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
				if not profile.championship_history.is_empty(): button("Championship history",open_history)
			else:
				command("Race again" if mode!="trial" else "Drive again","restart")
			if not (championship and mode=="race" and awaiting!=""): command("Main menu","home")
		"history": draw_history()
		"credits":
			text_row("Car models, scenery and audio created for Formula Racer. Monza, Spa, Suzuka, Imola, Interlagos, Silverstone, Monaco, Zandvoort, Mexico City, Bahrain, Jeddah, Red Bull Ring, Circuit of the Americas, Hungaroring, Barcelona-Catalunya and Montreal layouts adapted from Tomislav Bacinger’s f1-circuits maps. Spa elevations follow the circuit operator’s published altitude markers. Imola elevations and the altitudes of Monza and Silverstone come from EU-DEM, produced using Copernicus data and information funded by the European Union. Zandvoort elevations come from AHN, the Dutch national height model (Rijkswaterstaat and the water boards, CC0), read through PDOK. Interlagos, Mexico City and Bahrain elevations and Suzuka's altitude come from NASA SRTM data. Red Bull Ring elevations come from the Austrian digital terrain model, © offene Daten Österreichs – Digitales Geländemodell (DGM) Österreich, CC BY 4.0, read through the Mapzen terrain tiles. Circuit of the Americas elevations come from USGS 3DEP. Hungaroring elevations come from EU-DEM. Barcelona-Catalunya elevations come from the Spanish national terrain model MDT05, © Instituto Geográfico Nacional, CC BY 4.0. Montreal's height comes from the Canadian Digital Elevation Model (Natural Resources Canada, Open Government Licence – Canada), and its shoreline, lakes and buildings from OpenStreetMap, © OpenStreetMap contributors, ODbL. EU-DEM, SRTM and 3DEP were sampled through OpenTopoData.",18,CREAM)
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

func open_history() -> void:
	history_return = page
	history_index = profile.championship_history.size()-1
	show_page("history")

func browse_history(index: int) -> void:
	history_index = index
	show_page("history")

func draw_history() -> void:
	var rounds: Array = profile.championship_history[history_index]
	if rounds.is_empty():
		text_row("Season %d   ·   No rounds recorded yet" % (history_index+1),20,CREAM)
	else:
		var last: Dictionary = rounds[-1]
		text_row("Season %d   ·   %s   ·   %d points" % [history_index+1,Profile.Teams.NAMES[last.team],last.total],22,GOLD)
		if rounds[0].round>1: text_row("Results recorded from round %d." % rounds[0].round,16,CREAM)
		details = VBoxContainer.new()
		column.add_child(details)
		var lines := PackedStringArray(["Round\tCircuit\tGrid\tFinish\tStops\tPenalty\tPoints\tTotal\tLeader"])
		for row: Dictionary in rounds:
			lines.append("%d\t%s\t%s\t%s\t%s\t%s\t+%d\t%d\t%s" % [
				row.round,Profile.CIRCUITS[row.circuit],"P%d"%row.start if row.start>0 else "—",
				"P%d"%row.finish if row.finish>0 else "DNF",str(row.stops) if row.stops>=0 else "—",
				"%.0f s"%row.penalty if row.penalty>=0 else "—",row.points,row.total,Profile.Teams.NAMES[row.leader]])
		draw_report("\n".join(lines))
		for row: Dictionary in rounds:
			if row.previous>=0 and row.previous!=row.leader:
				text_row("Round %d   ·   %s took the lead from %s." % [row.round,Profile.Teams.NAMES[row.leader],Profile.Teams.NAMES[row.previous]],16,CREAM)
	if history_index>0: button("Previous season",browse_history.bind(history_index-1))
	if history_index+1<profile.championship_history.size(): button("Next season",browse_history.bind(history_index+1))
	button("Back",back)

func refresh_report() -> void:
	draw_report(report)

# Draws the report: runs of lines with tabs become a table whose number columns are aligned
# right, and other lines are plain text.
func draw_report(content: String) -> void:
	if not is_instance_valid(details): return
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var lines := content.split("\n")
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
		var header := rows[0][0]=="Pos" or rows[0][0]=="Sector" or rows[0][0]=="Round"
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
		"start_tyre": shown = Profile.Tyres.description(int(val))
		"detail": shown = "Standard" if val else "Low"
		"rival_skill": shown = str(Profile.SKILL_NAMES[int(val)])
		"fullscreen","steering_aid","traction_aid","abs","stability_aid","vibration","camera_shake","name_tags","fps_counter": shown = "On" if val else "Off"
		"frame_limit": shown = str(Profile.FRAME_NAMES[int(val)])
		"radio_volume","effects","engine","dead_zone","music": shown = "%d%%" % roundi(float(val)*100)
		"racing_line": shown = str(Profile.LINE_NAMES[int(val)])
		"sensitivity": shown = "%.2f×" % val
	button(title+"    "+shown,func():
		profile.options[key] = values[(values.find(val)+1)%values.size()]
		settings_changed.emit()
		profile.save_driver()
		focus_after = title
		show_page(page)
	)

# The driver's setup for the selected circuit.
func own_setup() -> Dictionary:
	return CarSetup.checked(profile.setups.get(profile.circuit),usual_setup.call())

func setup_option(title: String, key: String, values: Array, own: Dictionary) -> void:
	var val: Variant = own[key]
	var shown := str(val)
	match key:
		"wing": shown = "%d of %d" % [int(val),CarSetup.WINGS]
		"gearing": shown = str(CarSetup.GEARING_NAMES[int(val)])
		"brake": shown = "%d%% front" % roundi(float(val)*100.0)
	button(title+"    "+shown,func():
		var changed := own.duplicate()
		changed[key] = values[(values.find(val)+1)%values.size()]
		if changed==usual_setup.call(): profile.setups.erase(profile.circuit)
		else: profile.setups[profile.circuit] = changed
		setup_saved(title)
	)

func setup_saved(title: String) -> void:
	setup_changed.emit()
	profile.save_driver()
	focus_after = title
	show_page(page)

func select_team(team: int) -> void:
	if profile.options.team!=team:
		profile.options.team = team
		team_selected.emit()
		profile.save_driver()
	focus_after = "Team car"
	show_page("home")

func back() -> void:
	play_ui("back")
	notice = ""
	match page:
		"settings": show_page(return_page)
		"history":
			focus_after = "Championship history"
			show_page(history_return)
		"controls": show_page("settings")
		"teams":
			focus_after = "Team car"
			show_page("home")
		"credits","school","driver":
			if page=="driver": profile.save_driver()
			show_page("home")
		"circuits":
			focus_after = "Circuit"
			show_page("home")
		"setup":
			focus_after = "Car setup"
			show_page("home")
		"pause","pit_tyres": requested.emit("resume")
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
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START and page in ["pause","pit_tyres"]):
		back()
		get_viewport().set_input_as_handled()
