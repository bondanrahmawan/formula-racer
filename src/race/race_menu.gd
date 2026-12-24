extends CanvasLayer

signal requested(action: String)
signal team_previewed(team: int)
signal team_selected
signal option_changed(key: String)
signal setup_changed(circuit: String)

const Profile := preload("res://src/data/driver_profile.gd")
const RaceStats := preload("res://src/data/player_race_stats.gd")
const FrameStats := preload("res://src/race/frame_stats.gd")
const Timing := preload("res://src/race/lap_timing.gd")
const Sound := preload("res://src/car/motor_sound.gd")
const CarSetup := preload("res://src/car/car_setup.gd")
# The race display's card look (rounded corners, light top edge, soft shadow) is shared here.
const Display := preload("res://src/race/race_display.gd")
const ROW := Color("#ffffff0b")
const ROW_LIT := Color("#ffffff17")
const ACCENT := Display.ACCENT
const MUTED := Display.MUTED
const INK := Display.INK
const OWN_ROW := Color("#ffe3a0")
const CREAM := Color("#fff2d2")
const GOLD := Color("#ffcb64")
const WIDTH := 600
# The pause list is short: a narrower panel keeps more of the race in view.
const PAUSE_WIDTH := 480
# The standings table needs more room than the menu column.
const STANDINGS_WIDTH := 760
# The results pane; the podium still behind the results is framed to the right of it.
const RESULTS_WIDTH := 640
const DOTD_BADGE := "DOTD"
const CIRCUIT_RESULTS_PER_PAGE := 6
const PERFORMANCE_ROWS_PER_PAGE := 8
const FRAME_ROWS_PER_PAGE := 7
const PERFORMANCE_VIEWS := ["Recent form","Difficulty","Team","Power unit","Conditions"]
const PERFORMANCE_GROUPS := ["","difficulty","team","power_unit","conditions"]
const CONFIRMATIONS := {
	"retire_confirm":["Retire from round?","Keep racing","keep_racing","Retire from round"],
	"restart_confirm":["Restart race?","Keep racing","keep_racing","Restart"],
	"leave_confirm":["Leave race?","Keep racing","keep_racing","Main menu"],
	"recover_confirm":["Return to track?","Keep driving","keep_driving","Return to track"],
	"replace_season_confirm":["Replace this season?","Keep season","keep_season","Replace season"],
	"delete_season_confirm":["Delete this season?","Keep season","keep_season","Delete season"],
	"end_shared_race_confirm":["End shared race?","Keep race open","keep_race_live","End race for everyone"],
}
# Breaks a report's table cell into lines, as a line break would end the table row.
const CELL_BREAK := " "
const TITLES := {"home":"Race weekend","history":"Championship history","standings":"Championship standings","pause":"Paused","settings":"Settings","remap":"Remap driving controls","calibrate":"Calibrate pedals","restore_controls":"Restore default controls","results":"Results","season_final":"Championship","credits":"Credits","school":"Driving school","driver":"Driver & records","circuits":"Circuit","circuit_stats":"Circuit stats","recent_performance":"Recent performance","frame_rates":"Recorded frame rates","frame_corners":"Frame rates by corner","lap_records":"All circuit records","circuit_records":"Championship lap records","lap_details":"Lap details","teams":"Team car","pit_tyres":"Choose pit tyres","setup":"Car setup","round_setup":"Round setup","race_options":"Race options","new_season":"Championship","championship_details":"Championship details","season_calendar":"Season calendar","more":"More ways to drive","garage":"Garage"}
# Each saved option's row title and the help shown while it has focus.
const OPTIONS := {
	"grid_size":["Cars including you","Cars in a Quick Race, sprint or new championship, yours included: 11, one from each team, or 22, two from each team. A championship in progress keeps the field and team it started with; continuing it after a change offers a new one."],
	"start_tyre":["Starting tyres","The tyres for the start of a race or championship round. Hards start with 4% less grip and wear at half the soft rate."],
	"laps":["Race laps","Laps in a Quick Race and in each championship round."],
	"formation":["Formation lap","Offline race. Warm the tyres and brakes before lining up. Recover skips the lap."],
	"manual_launch":["Manual clutch","Offline race. Hold the brake as a clutch and rev. Release at lights out. Ease off the throttle to limit wheelspin."],
	"cooldown_lap":["Cooldown lap","Offline race. Drive back to pit entry after the flag. Recover skips the return."],
	"qualifying":["Qualifying","Qualify first to set the grid for a Quick Race or championship round."],
	"weather":["Weather","Random brings rain to about one session in three. Changing can start or stop the rain during a race. The driving school is always dry."],
	"time_of_day":["Time of day","Circuit follows the circuit's usual time. Day and Night apply to every circuit. Night changes no grip."],
	"rival_skill":["Rival skill","How fast the rivals plan their laps. Rivals always drive with every aid."],
	"steering_aid":["Steering aid","Limits steering to what the front tyres can grip at the current speed."],
	"traction_aid":["Traction control","Trims power when the rear wheels spin."],
	"abs":["Anti-lock brakes","Stops the wheels from locking under braking."],
	"stability_aid":["Stability aid","Counter-steers and brakes one front wheel when the car starts to spin."],
	"aero_aid":["Active aero assist","With the 2026 hybrid, opens the wing flaps by itself in the active aero zones. Off, press Straight Mode in a zone to open them."],
	"hybrid":["Power unit","2026 hybrid: every car runs the MGU-K electric motor, an energy store and active aero, and manages its energy. Engine only: the car without them. Applies from the next session."],
	"racing_line":["Racing line","Full shows the whole line, Braking only its red and yellow parts."],
	"sensitivity":["Steering response","How strongly the car answers your steering."],
	"dead_zone":["Stick dead zone","How far the stick moves before the car starts to steer."],
	"vibration":["Controller vibration","Slides, curbs and grass shake the controller."],
	"engine":["Engine volume","The sound of your engine and the rivals'."],
	"radio_volume":["Engineer voice","Your race engineer on the radio."],
	"radio_frequency":["Radio frequency","Essential keeps core calls. Balanced adds race updates. Detailed adds more frequent advice."],
	"effects":["Effects volume","Tyres, impacts, rain, the crowd and menu sounds."],
	"music":["Menu music","The music on the menus."],
	"detail":["Graphics","Low lowers the 3D resolution and turns off shadows. Standard casts real shadows. High adds anti-aliasing, filmic tone mapping and light glow. Ultra adds detailed cars, shadows and detailed trees farther out, and stronger anti-aliasing, for faster graphics cards."],
	"fullscreen":["Fullscreen","Fill the screen, or play in a window."],
	"frame_limit":["Frame limit","VSync waits for the display. 30 and 60 FPS cap the frame rate; Unlimited does not."],
	"fps_counter":["Frame counter","Average frames per second and the slowest frame, over the last two seconds."],
	"wall_clock":["Clock","The time of day on this computer, in the top-right corner in races and menus."],
	"camera":["Driving view","Cycle views while driving with the Change camera control."],
	"field_of_view":["Field of view","Vertical angle in degrees. Lower values enlarge distant details. Applies to all driving views."],
	"camera_shake":["Camera shake","Feel bumps, impacts and tyre vibration. The cockpit view also moves with braking and cornering."],
	"name_tags":["Rival name tags","Rival names float over the cars near you in a race."],
	"ghost":["Time Trial ghost","A see-through car drives the lap you are chasing: your personal best, or the session's best lap until you have one."],
}
const SETTINGS_CATEGORIES := {
	"driving_aids": {
		"title":"Driving aids",
		"hint":"Steering, traction, braking, stability, active aero and the racing line.",
		"options":["steering_aid","traction_aid","abs","stability_aid","aero_aid","racing_line"],
	},
	"controls": {
		"title":"Controls",
		"hint":"Steering response, stick dead zone, vibration and driving bindings.",
		"options":["sensitivity","dead_zone","vibration"],
	},
	"audio": {
		"title":"Audio",
		"hint":"Adjust the engines, race engineer, effects and menu music.",
		"options":["engine","radio_volume","radio_frequency","effects","music"],
	},
	"graphics": {
		"title":"Graphics",
		"hint":"Graphics quality, fullscreen, frame limit, camera shake and recorded frame rates.",
		"options":["detail","fullscreen","frame_limit","camera","field_of_view","camera_shake"],
	},
	"hud": {
		"title":"HUD",
		"hint":"Frame counter, clock, rival name tags and the Time Trial ghost.",
		"options":["fps_counter","wall_clock","name_tags","ghost"],
	},
}
# The row on the parent page that a page is reached from, for Back when no page opened it.
const PARENT_ROW := {"settings":"settings","remap":"remap","calibrate":"calibrate","restore_controls":"restore","circuits":"circuit","teams":"team","setup":"setup","round_setup":"round_setup","driver":"driver","lap_records":"lap_records","frame_rates":"frame_rates","race_options":"race_options","credits":"credits","school":"school","history":"history","standings":"standings","new_season":"championship","championship_details":"championship_details","season_calendar":"season_calendar","more":"more","garage":"garage"}
const CREDITS := "Car models, scenery and audio created for Formula Racer. Monza, Spa, Suzuka, Imola, Interlagos, Silverstone, Monaco, Zandvoort, Mexico City, Bahrain, Jeddah, Red Bull Ring, Circuit of the Americas, Hungaroring, Barcelona-Catalunya, Montreal, Albert Park, Las Vegas, Baku, Singapore, Abu Dhabi, Shanghai, Portimão, Sepang and Miami layouts adapted from Tomislav Bacinger’s f1-circuits maps. Spa elevations follow the circuit operator’s published altitude markers. Imola and Portimão elevations and the altitudes of Monza and Silverstone come from EU-DEM, produced using Copernicus data and information funded by the European Union. Zandvoort elevations come from AHN, the Dutch national height model (Rijkswaterstaat and the water boards, CC0), read through PDOK. Interlagos, Mexico City, Bahrain, Albert Park, Baku and Sepang elevations and Suzuka's altitude come from NASA SRTM data. Red Bull Ring elevations come from the Austrian digital terrain model, © offene Daten Österreichs – Digitales Geländemodell (DGM) Österreich, CC BY 4.0, read through the Mapzen terrain tiles. Circuit of the Americas, Las Vegas and Miami elevations come from USGS 3DEP. Hungaroring elevations come from EU-DEM. Barcelona-Catalunya elevations come from the Spanish national terrain model MDT05, © Instituto Geográfico Nacional, CC BY 4.0. Montreal's height comes from the Canadian Digital Elevation Model (Natural Resources Canada, Open Government Licence – Canada), and its shoreline, lakes and buildings from OpenStreetMap, © OpenStreetMap contributors, ODbL. The outline of Albert Park Lake, the buildings of Las Vegas, Baku's coastline and the outlines of its Old City, Maiden Tower and Government House, the buildings and water of Singapore, the buildings, water and pontoons around Yas Marina, the buildings and lakes around the Shanghai International Circuit, the buildings of the Algarve circuit, the buildings, grandstand and start line at Sepang, and the buildings, stadium outlines and motorway ramps around Miami also come from OpenStreetMap. EU-DEM, SRTM and 3DEP were sampled through OpenTopoData."
var profile: Profile
var save_notice := HBoxContainer.new()
var save_notice_text := Label.new()
var retry_save_button := Button.new()
var save_notice_state := -1
var setup_status_row: Label
var backdrop := ColorRect.new()
var column := VBoxContainer.new()
var scroll := ScrollContainer.new()
var report_header := VBoxContainer.new()
var report_actions := VBoxContainer.new()
var report_stick := 0
var home_utility := HBoxContainer.new()
var page := ""
var return_page := "home"
var pause_settings_category := ""
var mode := ""
var notice := ""
var confirmation_message := ""
var live_status: Label
var session_exit_row: Button
var capture := ""
var capture_notice := ""
var device_group := "keys"
# The Calibrate pedals page: the controller's pedals (the race's, which the car drives with), and the
# step it has reached: "" not started, "rest" both triggers released, "gas" and "brake" each pressed
# fully and let go, "done" readings ready to save.
const Pedals := preload("res://src/race/pedals.gd")
const CALIBRATION_STILL := 0.05
const CALIBRATION_REST_TIME := 1.0
var pedals := Pedals.new()
var calibration_step := ""
var calibration_time := 0.0
var calibration_low := {}
var calibration_high := {}
var calibration_peak := {}
var calibration_readings := {}
var calibration_saved := false
var calibration_status: Label
var pedal_meters: Array[Control] = []
# The results: the summary line, and the report drawn below it, where lines holding tabs
# form aligned tables.
var details: VBoxContainer
# The report text last drawn and the container it was drawn into, so an unchanged report
# is not torn down and built again.
var drawn_report := ""
var drawn_details := 0
# The first classification table stays attached while places and times change.
var classification_details: VBoxContainer
var classification_card: PanelContainer
var classification_grid: GridContainer
var summary_row: Label
var pane := PanelContainer.new()
var heading: Label
var first_button: Button
var summary := ""
var report := ""
# Telemetry for the results page (race.gd telemetry_graph()); empty draws no graph.
var graph := {}
# Back: the pages opened on the way here, each with the row that opened it and its scroll.
var trail: Array[Dictionary] = []
# The row to focus when the page is next built, and the row a page focuses first.
var focus_key := ""
var default_focus := ""
# While set, new rows go side by side into this line.
var strip: Container
# The focused circuit's outline, name and best lap beside the circuit list.
var circuit_card: PanelContainer
var circuit_actions := HBoxContainer.new()
var card_stats: Button
var focused_circuit := ""
var stats_circuit := ""
var circuit_results_page := 0
var performance_circuit := ""
var performance_view := 0
var performance_page := 0
var final_player_result := {}
# Set by the race: the championship lap records the finished session set (Profile.commit_lap_records).
var new_records := []
# Which lap records the records pages show; -1 follows Race options until one is chosen.
var records_skill := -1
var records_hybrid := -1
var records_wet := false
var driver_of_the_day := {}
var lap_detail_result := {}
var card_outline: CourseOutline
var card_name: Label
var card_best: Label
var help := Label.new()
var credits_text: TextEdit
# Under the help line: the keys that choose and go back.
var key_hints := Label.new()
var shade: Shade
# Set by the race: a championship round is in progress, and the circuit of the next round.
var championship := false
# Whether there is a replay of the last seconds to offer, on the pause and results pages.
var replay_ready := func() -> bool: return false
var crash_ready := func() -> bool: return false
var pit_summary := func() -> String: return ""
# Set while the pit_tyres page chooses tyres for the restart after a red flag, not for a stop.
var restart_note := ""
var season_next := ""
# Set by the race after a podium: the championship finale can follow (last round), a clean
# picture of the podium can be saved, and where the last one went. season_report is the
# championship table after the finale.
var finale_ready := false
var picture_ready := false
var picture_note := ""
# Two see-through round buttons in the top right corner, over the podium beside the table,
# each named only while the pointer is on it: a camera saves the podium alone (F12 or
# controller Y), and a table saves the results with the podium beside them (Shift+F12 or
# controller RB). The file name shows under them for a few seconds.
var picture_button := Button.new()
var results_button := Button.new()
var picture_label := Label.new()
const PICTURE_TITLE := "Save podium picture"
const RESULTS_TITLE := "Save results picture"
# Space from the top of one corner button to the next.
const CORNER_STEP := 56
var carding := false
const PICTURE_MARGIN := 24
const PICTURE_PAGES := ["results","season_final"]
const SCROLLABLE_REPORTS := ["results","season_final","history","standings","lap_details","recent_performance","circuit_stats","lap_records","circuit_records","frame_rates","frame_corners"]
var season_report := ""
var history_return := "home"
var history_index := 0
# Whether the race lets a season be deleted: never the one in progress, nor during a session.
var season_deletable := func(_index: int) -> bool: return false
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
var school_passed := false
# Menu sounds, quiet while a page is being built so that only the player's moves sound.
var ui_voice := AudioStreamPlayer.new()
var ui_sounds := {}
var building := false
var builds := 0
# Headings and the logo use the interface font made heavier.
var heavy := FontVariation.new()
# Titles lean forward like the logo's bars; small capitals over sections are spaced out.
var italic := FontVariation.new()
var spaced := FontVariation.new()

# The title on the main menu: three slanted bars, as on the icon, and the game's name.
class Logo extends Control:
	var font: Font
	var small: Font

	func _draw() -> void:
		var colours := [Color("#ffcb64"),Color("#e86643"),Color("#fff2d2")]
		for k in range(3):
			var y := 10.0+k*15.0
			var x := 2.0+k*9.0
			draw_colored_polygon(PackedVector2Array([Vector2(x+12,y),Vector2(x+74,y),Vector2(x+68,y+10),Vector2(x+6,y+10)]),colours[k])
		draw_string(font,Vector2(100,42),"FORMULA RACER",HORIZONTAL_ALIGNMENT_LEFT,-1,40,Color("#fff2d2"))
		draw_string(small,Vector2(104,63),"TWENTY-FIVE CIRCUITS  ·  ONE SEASON",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#9aa5b1"))

# The dark side panel behind the menu: carbon over the scene, fading out past its right edge,
# with a racing-orange stripe down the left.
class Shade extends Control:
	const FADE := 150.0
	var body := 600.0

	func _draw() -> void:
		var ink := Color("#0b0f15",0.97)
		var clear := Color(ink,0.0)
		draw_rect(Rect2(0,0,body,size.y),ink)
		draw_polygon(PackedVector2Array([Vector2(body,0),Vector2(body+FADE,0),Vector2(body+FADE,size.y),Vector2(body,size.y)]),PackedColorArray([ink,clear,clear,ink]))
		draw_rect(Rect2(0,0,5,size.y),Color("#e86643"))
		draw_rect(Rect2(5,0,2,size.y),Color("#ffcb64",0.55))

# Pages built elsewhere (the online lobby's), by name, with their titles; rows added to the home
# page after the ways to drive; and whether this computer is a player in someone else's lobby,
# whose races only the host restarts.
var extra_pages := {}
var extra_titles := {}
var home_rows := Callable()
var hosted_start_caption := func() -> String: return ""
var guest := false
# Spectating a race the AI drives: there is no car of the player's to return to the track.
var spectating := false
# Whether the race goes on behind the menu (online): replays would take over its cars.
var live := func() -> bool: return false
var watching := func() -> bool: return false
var session_exit := func() -> String: return "home"
# The race supplies an estimate when the circuit being edited is already loaded.
var setup_report := func(_circuit: String) -> String: return ""

# Set by the race: each circuit's outline as map points, for the circuit picker.
var outlines := {}

# A circuit's shape, drawn to fit the control.
class CourseOutline extends Control:
	var points := PackedVector2Array()
	var selected := false
	var width := 2.5

	func _draw() -> void:
		if points.size()<2: return
		var bounds := Rect2(points[0],Vector2.ZERO)
		for point in points: bounds = bounds.expand(point)
		var fit := minf((size.x-8.0)/maxf(bounds.size.x,1.0),(size.y-8.0)/maxf(bounds.size.y,1.0))
		var middle := size*0.5
		var shape := PackedVector2Array()
		for point in points: shape.append(middle+(point-bounds.get_center())*fit)
		shape.append(shape[0])
		if width>3.0: draw_polyline(shape,Color("#05070ad0"),width+3.0,true)
		draw_polyline(shape,Color("#ffcb64") if selected else Color("#c3cbd4"),width,true)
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
		draw_rect(upper,Color("#0b0f15"))
		draw_rect(lower,Color("#0b0f15"))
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
		draw_rect(area,Color("#0b0f15"))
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
	if profile!=null:
		profile.save_completed.connect(func(_generation: int, kind: String, _ok: bool):
			if kind=="driver": update_setup_save_status()
		)
	heavy.base_font = load("res://assets/ui_font.tres")
	heavy.variation_embolden = 0.55
	italic.base_font = (heavy.base_font as FontVariation).base_font
	italic.variation_embolden = 0.6
	italic.opentype_features = (heavy.base_font as FontVariation).opentype_features
	italic.variation_transform = Transform2D(Vector2(1,0.2),Vector2(0,1),Vector2.ZERO)
	spaced.base_font = heavy
	spaced.spacing_glyph = 2
	ui_voice.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_voice)
	for kind in ["move","confirm","back"]: ui_sounds[kind] = Sound.ui_sample(kind)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color("#0a0d1280")
	shade = Shade.new()
	shade.anchor_bottom = 1
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(shade)
	backdrop.add_child(pane)
	build_picture_button()
	pane.anchor_bottom = 1
	set_pane_width(WIDTH)
	# The pane itself is clear: the shade behind it draws the panel.
	var skin := StyleBoxEmpty.new()
	skin.content_margin_left = 44
	skin.content_margin_right = 40
	skin.content_margin_top = 28
	skin.content_margin_bottom = 20
	pane.add_theme_stylebox_override("panel",skin)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation",10)
	pane.add_child(frame)
	# Keep this outside the rebuilt page so save completions never replace a focused text field.
	frame.add_child(save_notice)
	save_notice.visible = false
	save_notice_text.text = "Save failed. Check disk space and folder permissions."
	save_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_notice_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_notice_text.add_theme_font_size_override("font_size",16)
	save_notice_text.add_theme_color_override("font_color",GOLD)
	save_notice.add_child(save_notice_text)
	retry_save_button.text = "Retry save"
	retry_save_button.pressed.connect(func():
		profile.retry_failed_io()
		update_setup_save_status()
	)
	save_notice.add_child(retry_save_button)
	live_status = text_row("",16,GOLD,frame)
	live_status.hide()
	report_header.add_theme_constant_override("separation",6)
	report_header.hide()
	frame.add_child(report_header)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",6)
	scroll.add_child(column)
	report_actions.add_theme_constant_override("separation",6)
	report_actions.hide()
	frame.add_child(report_actions)
	home_utility.add_theme_constant_override("separation",6)
	home_utility.hide()
	frame.add_child(home_utility)
	circuit_actions.add_theme_constant_override("separation",6)
	circuit_actions.hide()
	frame.add_child(circuit_actions)
	# The help line under the list explains the row that has focus; a hairline sets it apart.
	var rule := ColorRect.new()
	rule.color = Display.EDGE
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(rule)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size.y = 40
	help.add_theme_font_size_override("font_size",15)
	help.add_theme_color_override("font_color",Color(CREAM,0.8))
	frame.add_child(help)
	key_hints.text = "ENTER / A   SELECT        ESC / B   BACK"
	key_hints.add_theme_font_override("font",spaced)
	key_hints.add_theme_font_size_override("font_size",11)
	key_hints.add_theme_color_override("font_color",MUTED)
	frame.add_child(key_hints)
	get_viewport().gui_focus_changed.connect(show_help)
	add_pad_menu_buttons()

func _process(dt: float) -> void:
	if profile==null: return
	if page=="calibrate" and visible: update_calibration(dt)
	profile.poll_io()
	var pending: bool = profile.driver_save_pending or profile.telemetry_save_pending
	var state := (1 if profile.save_error else 0)+(2 if pending else 0)
	if state==save_notice_state: return
	save_notice_state = state
	if retry_save_button.has_focus() and (pending or not profile.save_error) and is_instance_valid(first_button):
		first_button.grab_focus()
	save_notice.visible = profile.save_error or pending
	save_notice_text.text = "Saving progress…" if pending else "Save failed. Check disk space and folder permissions."
	retry_save_button.visible = profile.save_error
	retry_save_button.disabled = pending
	update_retry_focus()

func update_retry_focus() -> void:
	if not is_instance_valid(first_button): return
	var available := retry_save_button.visible and not retry_save_button.disabled
	first_button.focus_neighbor_top = first_button.get_path_to(retry_save_button) if available else NodePath()
	retry_save_button.focus_neighbor_bottom = retry_save_button.get_path_to(first_button) if available else NodePath()

# Godot's built-in ui_accept and ui_cancel carry no controller buttons, so a controller could
# move through the menu but not choose or go back: A chooses, B goes back.
func add_pad_menu_buttons() -> void:
	for pair in [["ui_accept",JOY_BUTTON_A],["ui_cancel",JOY_BUTTON_B],["ui_text_submit",JOY_BUTTON_A]]:
		var event := InputEventJoypadButton.new()
		event.device = -1
		event.button_index = pair[1]
		if not InputMap.action_has_event(pair[0],event): InputMap.action_add_event(pair[0],event)

# Text that may change while the page is open: a Callable is read again by refresh().
func read(value: Variant) -> String:
	return str(value.call()) if value is Callable else str(value)

func text_row(value: Variant, size: int, color: Color, into: Container = null) -> Label:
	var item := Label.new()
	item.text = read(value)
	if value is Callable: item.set_meta("caption",value)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size",size)
	item.add_theme_color_override("font_color",color)
	(into if into!=null else column).add_child(item)
	return item

# A small spaced title in racing orange over a group of rows.
func section(title: String) -> void:
	var item := text_row(title,13,ACCENT)
	item.add_theme_font_override("font",spaced)
	item.custom_minimum_size.y = 28
	item.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

# A row the player can press. key names the row for focus and Back; hint (text or a Callable)
# fills the help line while the row has focus.
func button(caption: Variant, callback: Callable, key := "", hint: Variant = "", into: Container = null) -> Button:
	var item := Button.new()
	item.text = read(caption)
	item.set_meta("caption",caption)
	item.set_meta("key",key)
	item.set_meta("hint",hint)
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.custom_minimum_size.y = 38
	item.add_theme_font_size_override("font_size",19)
	item.add_theme_color_override("font_color",Color(CREAM,0.86))
	for colour in ["font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]: item.add_theme_color_override(colour,Color.WHITE)
	for state in ["normal","hover","pressed","focus"]:
		item.add_theme_stylebox_override(state,row_style(state))
	item.focus_entered.connect(play_ui.bind("move"))
	item.pressed.connect(play_ui.bind("confirm"))
	item.pressed.connect(callback)
	(into if into!=null else (strip if is_instance_valid(strip) else column)).add_child(item)
	if is_instance_valid(strip): item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_instance_valid(first_button):
		first_button = item
	if key!="" and key==focus_key:
		item.grab_focus()
	return item

func command(caption: Variant, action: String, key := "", hint: Variant = "", into: Container = null) -> Button:
	return button(caption,func(): requested.emit(action),key if key!="" else action,hint,into)

# A row that opens another page; Back returns to this row.
func link(caption: Variant, which: String, key: String, hint: Variant = "") -> Button:
	return button(caption,open.bind(which,key),key,hint)

func register_text_entry(entry: LineEdit, key: String, hint: String) -> void:
	entry.set_meta("key",key)
	entry.set_meta("hint",hint)
	entry.editing_toggled.connect(func(_editing: bool):
		if entry.has_focus(): show_help(entry)
	)
	column.add_child(entry)
	default_focus = key
	if focus_key==key: entry.grab_focus()

# A row holding a choice: its title on the left and ‹ value › on the right. Enter, a click or
# Right steps to the next choice; Left, a right-click or a click on ‹ steps back.
func choice(title: String, value: Callable, step: Callable, key: String, hint: Variant = "") -> Button:
	var item := button(title,step.bind(1),key,hint)
	item.set_meta("value",value)
	item.set_meta("step",step)
	var side := Label.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.offset_right = -14
	side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	side.add_theme_font_size_override("font_size",18)
	side.add_theme_color_override("font_color",GOLD)
	item.add_child(side)
	item.set_meta("side",side)
	item.gui_input.connect(choice_click.bind(item))
	show_value(item)
	return item

func show_value(item: Button) -> void:
	(item.get_meta("side") as Label).text = "‹   %s   ›" % read(item.get_meta("value"))

func choice_click(event: InputEvent, item: Button) -> void:
	if not (event is InputEventMouseButton and event.pressed): return
	var side: Label = item.get_meta("side")
	var width := side.get_theme_font("font").get_string_size(side.text,HORIZONTAL_ALIGNMENT_LEFT,-1,side.get_theme_font_size("font_size")).x
	# Where ‹ sits: the start of the right-aligned value.
	var arrow := side.position.x+side.size.x-width
	if event.button_index==MOUSE_BUTTON_RIGHT or (event.button_index==MOUSE_BUTTON_LEFT and absf(event.position.x-arrow-6.0)<18.0):
		item.grab_focus()
		step_row(item,-1)
		item.accept_event()

func step_row(item: Button, direction: int) -> void:
	play_ui("confirm")
	item.get_meta("step").call(direction)

# The page's rows, those side by side included.
func rows() -> Array[Button]:
	var found: Array[Button] = []
	for child in column.get_children():
		if child is Button: found.append(child)
		elif child is HBoxContainer or child is GridContainer:
			for inner in child.get_children(): if inner is Button: found.append(inner)
	if page in ["circuit_stats","recent_performance","frame_rates"] and is_instance_valid(details) and column.is_ancestor_of(details):
		for action in details.find_children("*","Button",true,false): found.append(action)
	if page in PICTURE_PAGES:
		for item in report_actions.find_children("*","Button",true,false): found.append(item)
	if page=="home":
		for item in home_utility.get_children(): found.append(item as Button)
	if page=="circuits":
		if is_instance_valid(card_stats): found.append(card_stats)
		for item in circuit_actions.get_children(): found.append(item as Button)
	return found

# What a row shows, its value included: "Frame limit    60 FPS".
func row_text(item: Button) -> String:
	if item.has_meta("home_value"):
		var value: Label = item.get_meta("home_value")
		return item.text+"    "+value.text
	return item.text+("    "+read(item.get_meta("value")) if item.has_meta("value") else "")

func captions() -> PackedStringArray:
	return PackedStringArray(rows().map(row_text))

func find_row(key: String) -> Button:
	for item in rows():
		if item.get_meta("key","")==key: return item
	return null

# Rewrites the open page's changing text in place, so a change keeps focus and scroll.
func refresh() -> void:
	if is_instance_valid(session_exit_row) and session_exit_row.get_meta("key","")!=session_exit.call():
		show_page(page)
		return
	update_live_status()
	for item in column.get_children():
		if item is Label and item.has_meta("caption"): item.text = read(item.get_meta("caption"))
	for item in rows():
		if item.get_meta("caption") is Callable: item.text = read(item.get_meta("caption"))
		if item.has_meta("value"): show_value(item)
		if item.has_meta("home_value"):
			var value: Label = item.get_meta("home_value")
			value.text = read(value.get_meta("caption"))
	show_help(column.get_viewport().gui_get_focus_owner())

func owns_focus(focused: Control) -> bool:
	return focused!=null and (column.is_ancestor_of(focused) or (page=="home" and home_utility.is_ancestor_of(focused))
		or (page in PICTURE_PAGES and report_actions.is_ancestor_of(focused))
		or (page=="circuits" and (focused==card_stats or circuit_actions.is_ancestor_of(focused))))

func show_help(focused: Control) -> void:
	key_hints.text = "ENTER / A   SELECT        ESC / B   BACK"
	if capture!="":
		var action := str(Profile.TITLES[capture]).to_lower()
		var instruction := "Press a key" if device_group=="keys" else "Press a button or move a stick or trigger"
		help.text = instruction+" to assign "+action+"."
		if capture_notice!="": help.text = capture_notice+" "+help.text
		help.visible = true
		key_hints.text = "ESC / START   CANCELS"
		return
	if page=="home":
		key_hints.text = "ENTER / A   SELECT"
		if owns_focus(focused):
			var action := read(focused.get_meta("accept_hint","Select"))
			key_hints.text = "ENTER / A   "+action.to_upper()
	if page in PICTURE_PAGES and not is_instance_valid(session_exit_row):
		key_hints.text = "ENTER / A   SELECT" if is_instance_valid(first_button) else ""
	if page in SCROLLABLE_REPORTS:
		key_hints.text += ("\n" if key_hints.text!="" else "")+"PAGE UP / DOWN  ·  RIGHT STICK UP / DOWN   SCROLL"
	if page in PICTURE_PAGES: help.visible = true
	if not owns_focus(focused): return
	help.text = read(focused.get_meta("hint",""))
	help.visible = help.text!="" or page in ["remap","home"] or page in PICTURE_PAGES
	if focused is LineEdit and focused.has_meta("key"):
		key_hints.text = "ENTER   SUBMIT        ESC / B   FINISH EDITING" if focused.is_editing() else "ENTER / A   EDIT        ESC / B   BACK"

# Opens a page from this one; Back returns to the row it was opened from.
func open(which: String, return_key := "") -> void:
	var focused := column.get_viewport().gui_get_focus_owner()
	if return_key=="" and owns_focus(focused):
		return_key = focused.get_meta("key","")
	trail.append({"page":page,"key":return_key,"scroll":scroll.scroll_vertical})
	build(which)

# Shows a page of its own (the race opens home, pause, results and the like): Back then
# leads to the page's usual parent. Showing the open page again redraws it in place.
func show_page(which: String, restore_scroll := -1) -> void:
	if which!=page or not visible: trail.clear()
	build(which,restore_scroll)

# The small game name and the page's title over a page, or over the results picture.
func page_header(into: Container = null) -> Label:
	text_row("FORMULA RACER",12,MUTED,into).add_theme_font_override("font",spaced)
	var caption: String = TITLES.get(page,extra_titles.get(page,"Formula Racer"))
	if SETTINGS_CATEGORIES.has(page): caption = SETTINGS_CATEGORIES[page].title
	if page=="circuit_jump": caption = "Jump by name"
	if page=="pit_tyres" and not restart_note.is_empty(): caption = "Choose restart tyres"
	if page=="season_final": caption = "Championship standings"
	if page=="licenses": caption = "Licenses"
	if round_options_open(): caption = "Round options"
	if CONFIRMATIONS.has(page): caption = CONFIRMATIONS[page][0]
	if page=="restart_confirm" and mode=="qualify": caption = "Restart qualifying?"
	if page=="leave_confirm" and mode=="qualify": caption = "Leave qualifying?"
	if page=="pause" and live.call(): caption = "Race live"
	var title := text_row(caption,40,CREAM,into)
	title.add_theme_font_override("font",italic)
	title.uppercase = true
	title.add_theme_constant_override("line_spacing",-6)
	return title

# Back to the page this one was opened from, on the row that opened it.
func close_page() -> void:
	if trail.is_empty():
		focus_key = page if SETTINGS_CATEGORIES.has(page) or page in ["online","online_join","licenses"] else PARENT_ROW.get(page,"")
		build(parent_page())
		return
	var last: Dictionary = trail.pop_back()
	focus_key = last.key
	build(last.page,last.scroll)

func parent_page() -> String:
	if SETTINGS_CATEGORIES.has(page): return "settings"
	match page:
		"online_join": return "online"
		"licenses": return "credits"
		"remap","calibrate": return "controls"
		"frame_rates": return "graphics"
		"frame_corners": return "frame_rates"
		"restore_controls": return "remap"
		"circuit_stats","circuit_jump": return "circuits"
		"lap_records": return "driver"
		"circuit_records": return "circuit_stats"
		"recent_performance": return "driver" if performance_circuit.is_empty() else "circuit_stats"
		"lap_details": return "results"
		"settings": return return_page
		"history": return history_return
		"school": return "more"
		"setup","teams": return "garage"
		"season_calendar","standings","round_setup": return "championship_details"
	return "home"

func is_pause_overlay() -> bool:
	if page=="pause": return true
	for previous in trail:
		if previous.page=="pause": return true
	return false

func live_status_text() -> String:
	return "The broadcast continues." if watching.call() else "Your car brakes while this menu is open."

func update_live_status() -> void:
	live_status.visible = page!="pause" and is_pause_overlay() and live.call()
	if live_status.visible: live_status.text = "Race live · "+live_status_text()

func build(which: String, restore_scroll := -1) -> void:
	if page=="teams" and which!=page:
		team_previewed.emit(profile.options.team)
	var new_page := which!=page or not visible
	# Focus moves while building do not scroll the list; settle_scroll() places it after.
	scroll.follow_focus = false
	if new_page: scroll.scroll_vertical = 0
	if which!="calibrate":
		calibration_step = ""
		calibration_saved = false
	page = which
	capture = ""
	capture_notice = ""
	visible = true
	update_live_status()
	update_picture_button()
	if is_instance_valid(circuit_card): circuit_card.visible = which=="circuits"
	circuit_actions.visible = which=="circuits"
	var compact := which in ["pause","pit_tyres"] or CONFIRMATIONS.has(which)
	# Results tables need more room than the menu column.
	set_pane_width(900 if which in ["history","circuit_stats","circuit_jump","lap_records","circuit_records","frame_rates","frame_corners"] else (RESULTS_WIDTH if which=="results" else (STANDINGS_WIDTH if which in ["standings","season_final","lap_details","recent_performance"] else (PAUSE_WIDTH if compact else WIDTH))))
	# The short pause list sits in the middle of the screen's height.
	column.alignment = BoxContainer.ALIGNMENT_CENTER if compact else BoxContainer.ALIGNMENT_BEGIN
	column.custom_minimum_size.y = scroll.size.y if compact else 0.0
	if not new_page:
		var focused := column.get_viewport().gui_get_focus_owner()
		if focus_key=="" and owns_focus(focused): focus_key = focused.get_meta("key","")
		if restore_scroll<0 and page in PICTURE_PAGES: restore_scroll = scroll.scroll_vertical
	else:
		report_stick = 0
	first_button = null
	session_exit_row = null
	summary_row = null
	awaiting_row = null
	setup_status_row = null
	default_focus = ""
	strip = null
	building = true
	for container in [column,report_header,report_actions]:
		for child in container.get_children():
			if is_instance_valid(classification_details) and child==classification_details:
				if which=="results" and report.begins_with("Pos\tDriver\t"): continue
				classification_details = null
			container.remove_child(child)
			child.queue_free()
	report_header.visible = page in PICTURE_PAGES
	report_actions.visible = report_header.visible
	for child in home_utility.get_children():
		home_utility.remove_child(child)
		child.queue_free()
	home_utility.visible = page=="home"
	heading = null
	if page=="home":
		var logo := Logo.new()
		logo.font = italic
		logo.small = spaced
		logo.custom_minimum_size = Vector2(440,78)
		column.add_child(logo)
	else:
		heading = page_header(report_header if report_header.visible else column)
	if notice!="":
		text_row(notice,16,GOLD,report_header if report_header.visible else column)
	match page:
		"home": build_home()
		"championship_details": build_championship_details()
		"season_calendar": build_season_calendar()
		"more": build_more()
		"garage": build_garage()
		"race_options": build_race_options()
		"pause": build_pause()
		"retire_confirm","restart_confirm","leave_confirm","recover_confirm","replace_season_confirm","delete_season_confirm","end_shared_race_confirm":
			var confirmation: Array = CONFIRMATIONS[page]
			text_row(confirmation_message,17,CREAM)
			var from_results: bool = not trail.is_empty() and trail.back().page=="results"
			button("Keep this result" if page in ["restart_confirm","leave_confirm"] and from_results else confirmation[1],back,confirmation[2])
			command(confirmation[3],page)
		"settings": build_settings()
		"driving_aids","controls","audio","graphics","hud": build_settings_category()
		"remap":
			# One line per action: its keyboard key, then its controller button.
			control_line("",["KEYBOARD","CONTROLLER"])
			for action: String in Profile.TITLES:
				control_line(Profile.TITLES[action],[])
				button(profile.binding_name("keys",action),arm.bind("keys",action),"keys:"+action,"Keyboard "+str(Profile.TITLES[action]).to_lower()+": press, then press the new key.")
				button(profile.binding_name("pads",action),arm.bind("pads",action),"pads:"+action,"Controller "+str(Profile.TITLES[action]).to_lower()+": press, then press a button or move a stick or trigger.")
				strip = null
			button("Restore defaults   ›",open.bind("restore_controls","restore"),"restore","Review resetting the keyboard and controller bindings.")
			button("Back",back,"back")
			text_row("Arrow keys also drive. Escape or controller Start opens pause during a circuit session. In menus, controller A chooses and B goes back.",15,CREAM)
		"calibrate": build_calibration()
		"restore_controls":
			text_row("Restore the default keyboard and controller bindings? This replaces all custom bindings on both devices.",17,CREAM)
			default_focus = "keep_controls"
			button("Keep bindings",back,"keep_controls")
			button("Restore both devices",restore_controls,"confirm_restore")
		"circuits": build_circuit_picker()
		"circuit_jump": build_circuit_jump()
		"circuit_stats": draw_circuit_stats()
		"recent_performance": draw_recent_performance()
		"lap_records": draw_lap_records()
		"frame_rates": draw_frame_rates()
		"frame_corners": draw_frame_corners()
		"circuit_records": draw_circuit_records()
		"lap_details": draw_lap_details()
		"school":
			text_row("Short challenges on "+str(Profile.CIRCUITS[profile.circuit])+". Beat the target time without leaving the track. Driven in the dry.",16,CREAM)
			for k in range(school_list.size()):
				var item: Dictionary = school_list[k]
				var best: float = item.best
				var target: float = item.target
				var mark := ""
				if best>0: mark = "   ·   Passed" if best<=target else "   ·   Best "+Profile.clock_time(best)
				command("%d   %s   ·   target %s%s" % [k+1,item.title,Profile.clock_time(target),mark],"school_%d" % k,"",str(item.brief))
			button("Back",back,"back")
		"setup","round_setup": build_setup()
		"new_season": build_new_season()
		"pit_tyres": build_pit_tyres()
		"teams":
			text_row("Hover or move through the teams to preview. Select a team to drive its car.",16,CREAM)
			default_focus = "team_%d" % profile.options.team
			for team in range(Profile.Teams.NAMES.size()):
				var item := button(Profile.Teams.NAMES[team],select_team.bind(team),"team_%d" % team)
				item.focus_entered.connect(team_previewed.emit.bind(team))
				item.mouse_entered.connect(item.grab_focus)
			button("Back",back,"back")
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
			register_text_entry(entry,"driver_name","Use a keyboard to type your name. Tab moves to how it is said.")
			text_row("Name as race engineers say it online",16,GOLD)
			var said := LineEdit.new()
			said.max_length = Profile.SPOKEN_LENGTH
			said.text = profile.spoken_name
			said.placeholder_text = "As written"
			said.custom_minimum_size.y = 42
			said.add_theme_font_size_override("font_size",19)
			said.text_changed.connect(func(value: String) -> void:
				profile.spoken_name = Profile.clean_name(value,Profile.SPOKEN_LENGTH)
			)
			said.text_submitted.connect(func(_value: String) -> void: profile.save_driver())
			register_text_entry(said,"spoken_name","Spell your name the way it sounds, such as Oh con for Ocon, so other players' engineers say it right. Leave empty to have it read as written. Tab moves to Recent performance.")
			default_focus = "driver_name"
			draw_race_totals(profile.player_race_totals)
			draw_difficulty_totals()
			button("Recent performance   ›",open_recent_performance.bind(""),"recent_performance",
				"Review your last %d races or compare teams, difficulty, power units and conditions." % Profile.PLAYER_RACE_HISTORY_LIMIT)
			button("Circuit records   ›",open_selected_circuit_records,"circuit_records",func(): return "Time Trial best, championship lap records and race results for %s." % Profile.CIRCUITS[profile.circuit])
			button("All circuit records   ›",open_lap_records,"lap_records","Your best laps and the track records at every circuit.")
			if not profile.championship_history.is_empty():
				button("Championship history   ›",open_history,"history","Review each season's points and round results.")
			button("Back",back,"back")
		"results": build_results()
		"season_final": build_season_final()
		"history": draw_history()
		"standings": draw_standings()
		"credits":
			link("Licenses   ›","licenses","licenses","Map, engine and third-party license notices.")
			button("Back",back,"back")
			section("GAME AND CIRCUIT SOURCES")
			credit_reader(CREDITS)
		"licenses":
			button("Back to credits",back,"back")
			var notices := PackedStringArray([preload("res://src/tracks/mapped_track.gd").MAP_LICENSE, Engine.get_license_text()])
			for entry: Dictionary in Engine.get_copyright_info():
				notices.append(str(entry.get("name","")))
				for part: Dictionary in entry.get("parts",[]):
					notices.append("\n".join(part.get("copyright",[]))+"\n"+str(part.get("license","")))
			var license_texts := Engine.get_license_info()
			for license_name: String in license_texts:
				notices.append(license_name+"\n"+str(license_texts[license_name]))
			credit_reader("\n\n".join(notices))
		_:
			if extra_pages.has(page): extra_pages[page].call()
	strip = null
	update_retry_focus()
	# Focus: the row asked for, else the page's own choice, else its first row.
	var focused := column.get_viewport().gui_get_focus_owner()
	if not owns_focus(focused):
		var target: Control = find_row(default_focus) if default_focus!="" else null
		if target==null and default_focus!="":
			for child in column.get_children():
				if child is LineEdit and child.get_meta("key","")==default_focus:
					target = child
					break
		if target==null: target = first_button
		if is_instance_valid(target): target.grab_focus()
	focus_key = ""
	building = false
	help.text = ""
	help.visible = false
	show_help(column.get_viewport().gui_get_focus_owner())
	builds += 1
	settle_scroll(builds,new_page,restore_scroll)

# Once the rebuilt page is laid out (wrapped text takes a frame), focus follows the list again:
# a page returned to by Back is put back where it was, and a newly opened page scrolls to its
# focused row if that is below the fold.
func settle_scroll(build_number: int, new_page: bool, restore_scroll: int) -> void:
	await get_tree().process_frame
	if build_number!=builds: return
	if restore_scroll>=0: scroll.scroll_vertical = restore_scroll
	scroll.follow_focus = true
	var focused := column.get_viewport().gui_get_focus_owner()
	if (new_page or restore_scroll>=0) and focused!=null and column.is_ancestor_of(focused):
		scroll.ensure_control_visible(focused)

func credit_reader(content: String) -> void:
	var reader := TextEdit.new()
	credits_text = reader
	reader.custom_minimum_size.y = 330
	reader.editable = false
	reader.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	reader.text = content
	reader.add_theme_font_size_override("font_size",16)
	column.add_child(reader)
	text_row("Page Up / Down or controller LB / RB to scroll",15,MUTED)

func build_home() -> void:
	return_page = "home"
	# The ways to drive keep their places; a championship in progress takes first focus.
	var quick_race := command(quick_race_caption,"race","race",quick_race_hint)
	quick_race.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quick_race.set_meta("accept_hint",quick_race_action)
	text_row(quick_race_summary,16,CREAM).set_meta("key","quick_summary")
	side_by_side()
	var circuit := link("Change circuit   ›","circuits","circuit","The free-play circuit for Quick Race, Time Trial, Sprint, School and Watch.")
	var options := link("Race options   ›","race_options","race_options","Laps, qualifying and weather also apply to championship rounds. An active season keeps its field and team.")
	strip = null
	var season := command(championship_caption,"championship","championship",championship_hint)
	season.set_meta("accept_hint",championship_action)
	var round_label := add_home_value(season,season_round_caption,236)
	round_label.set_meta("key","season_summary")
	round_label.add_theme_font_size_override("font_size",15)
	if profile.season_round>0: default_focus = "championship"
	var season_details := link("Championship details   ›","championship_details","championship_details","See the calendar, scoring and championship records.")
	add_home_value(season_details,championship_status,236)
	var trial := command("Time Trial","trial","trial",func(): return "Solo laps on %s with %s." % [Profile.CIRCUITS[profile.circuit],shown_value("hybrid")])
	trial.set_meta("accept_hint","Drive Time Trial")
	add_home_value(trial,trial_summary,128)
	var more := link("More ways to drive   ›","more","more","Try a short school challenge, race to the sprint finish or watch the AI race.")
	add_home_value(more,func(): return "Driving school · Sprint · Watch",220)
	if home_rows.is_valid(): home_rows.call()
	var garage := link("Garage   ›","garage","garage","Choose a team or adjust wing, gearing and brake balance for the selected circuit.")
	add_home_value(garage,func(): return "%s · %s setup" % [Profile.Teams.NAMES[profile.options.team],Profile.CIRCUITS[profile.circuit]],124)
	var driver := link("Driver & records   ›","driver","driver","Edit your name or see your race and circuit records.")
	add_home_value(driver,profile.shown_name,192)
	strip = home_utility
	var settings := link("Settings   ›","settings","settings","Driving aids, controls, audio, graphics and HUD.")
	var credits := link("Credits   ›","credits","credits","Map, terrain and engine sources and licences.")
	var quit := command("Quit","quit","quit","Close Formula Racer.")
	strip = null
	connect_home_strip([circuit,options],quick_race,season)
	connect_home_strip([settings,credits,quit],driver,null)

func add_home_value(item: Button, caption: Callable, inset: int) -> Label:
	var value := Label.new()
	value.text = read(caption)
	value.set_meta("caption",caption)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	value.offset_left = inset
	value.offset_right = -15
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.add_theme_font_size_override("font_size",16)
	value.add_theme_color_override("font_color",CREAM)
	item.add_child(value)
	item.set_meta("home_value",value)
	return value

func connect_home_strip(items: Array[Button], above: Button, below: Button) -> void:
	above.focus_neighbor_bottom = above.get_path_to(items[0])
	if below!=null: below.focus_neighbor_top = below.get_path_to(items[0])
	for i in range(items.size()):
		var item := items[i]
		item.focus_neighbor_top = item.get_path_to(above)
		item.focus_neighbor_bottom = item.get_path_to(below if below!=null else item)
		item.focus_neighbor_left = item.get_path_to(items[maxi(0,i-1)])
		item.focus_neighbor_right = item.get_path_to(items[mini(items.size()-1,i+1)])

# Following rows sit side by side in one line until strip is cleared.
func side_by_side() -> void:
	strip = HBoxContainer.new()
	strip.add_theme_constant_override("separation",6)
	column.add_child(strip)

func quick_race_caption() -> String:
	var hosted: String = hosted_start_caption.call()
	if not hosted.is_empty(): return hosted
	return "Quick Race   ·   "+quick_race_action()

func quick_race_action() -> String:
	return "Start qualifying" if profile.options.qualifying and hosted_start_caption.call()=="" else "Start race"

func quick_race_summary() -> String:
	var conditions := "%s · %s" % [shown_value("weather"),Profile.Teams.NAMES[profile.options.team]]
	if hosted_start_caption.call()!="": return conditions+" · Waiting players join"
	return "%s · %d cars · %s · %s" % [Profile.CIRCUITS[profile.circuit],profile.options.grid_size,laps_caption(),conditions]

func laps_caption() -> String:
	var laps: int = profile.options.laps
	return "%d %s" % [laps,"lap" if laps==1 else "laps"]

func quick_race_hint() -> String:
	if hosted_start_caption.call()!="": return "Waiting players join in available rival cars."
	return "Qualify to set your starting position." if profile.options.qualifying else "Start from the grid with no qualifying."

func championship_caption() -> String:
	if profile.season_differs(): return "Review season   ›"
	return "Continue championship" if profile.season_round>0 else "Start championship"

func championship_action() -> String:
	if profile.season_differs(): return "Review season choices"
	return "Start qualifying" if profile.options.qualifying else "Start race"

func season_round_caption() -> String:
	var round := maxi(1,profile.season_round)
	return "Round %d/%d · %s" % [round,Profile.SEASON.size(),Profile.CIRCUITS[profile.season_order[round-1]]]

func championship_status() -> String:
	if rounds_scored()==0: return "Calendar & scoring"
	var points: int = profile.season_points[0]
	var position := "P%d · %d %s" % [profile.standings().find(0)+1,points,"point" if points==1 else "points"]
	return "Last season · "+position if profile.season_round==0 else position

func trial_summary() -> String:
	var best := "Best "+Profile.clock_time(profile.best) if profile.best>0 else "No lap set"
	return "%s · %s" % [Profile.CIRCUITS[profile.circuit],best]

func standings_caption() -> String:
	var points: int = profile.season_points[0]
	var label := "Championship standings" if profile.season_round>0 else "Last championship standings"
	return "%s   ·   P%d   ·   %d %s   ›" % [label,profile.standings().find(0)+1,points,"point" if points==1 else "points"]

func setup_caption() -> String:
	var own := own_setup(profile.circuit)
	return "Car setup   ·   Wing %d  ·  %s  ·  %d%% front   ›" % [int(own.wing),CarSetup.GEARING_NAMES[int(own.gearing)],roundi(float(own.brake)*100.0)]

func scheduled_setup_circuit() -> String:
	return profile.season_order[maxi(0,profile.season_round-1)]

func championship_hint() -> String:
	if profile.season_differs(): return "The season uses %s. Choose whether to keep it or start over." % season_field()
	var field := season_field() if profile.season_round>0 else options_field()
	return "%s · %s · %s." % [field,laps_caption(),championship_action()]

func build_championship_details() -> void:
	var active := profile.season_round>0
	var id := scheduled_setup_circuit()
	text_row(season_round_caption(),22,GOLD)
	text_row(("Locked field and team · " if active else "Starting field and team · ")+(season_field() if active else options_field()),17,CREAM)
	text_row("Round options · %s · %s · %s" % [laps_caption(),shown_value("weather"),"Qualifying first" if profile.options.qualifying else "No qualifying"],17,CREAM)
	text_row("Current setup · "+CarSetup.describe(own_setup(id)),17,CREAM)
	command(championship_caption,"championship","championship",championship_hint)
	link("Round setup   ›","round_setup","round_setup","This setup applies every time you drive %s." % Profile.CIRCUITS[id])
	link("Calendar & scoring   ›","season_calendar","season_calendar","See every round in order and how points are awarded.")
	link("Edit round options   ›","race_options","race_options","Change the format and conditions for the next round. These changes also apply to free play.")
	if rounds_scored()>0: link(standings_caption,"standings","standings","Every driver's points, wins and podiums so far.")
	if not profile.championship_history.is_empty(): button("Championship history   ›",open_history,"history","Recorded rounds, points and leaders across seasons.")
	if active: command("Start new season   ›","championship_new","championship_new","Review replacing the active season. Completed rounds stay in Championship history.")
	button("Back",back,"back")

func build_season_calendar() -> void:
	var field: int = profile.season_teams.size() if profile.season_round>0 else int(profile.options.grid_size)
	var table := Profile.points_table(field)
	var scores := ", ".join(table.slice(0,-1).map(func(value: int) -> String: return str(value)))
	text_row("The first %s finishers score %s and %d points.%s" % ["ten" if table.size()==10 else "six",scores,table[-1],
		" Both cars count toward their team's total." if field>Profile.Teams.NAMES.size() else ""],17,CREAM)
	var calendar := HBoxContainer.new()
	calendar.add_theme_constant_override("separation",12)
	column.add_child(calendar)
	var next_round := maxi(1,profile.season_round)
	var half := ceili(Profile.SEASON.size()/2.0)
	for first in [0,half]:
		var rounds := VBoxContainer.new()
		rounds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		calendar.add_child(rounds)
		for i in range(first,mini(first+half,Profile.SEASON.size())):
			var next := i+1==next_round
			text_row("%02d  %s%s" % [i+1,Profile.CIRCUITS[profile.season_order[i]]," · Next" if next else ""],16,GOLD if next else CREAM,rounds)
	button("Back",back,"back")

func build_more() -> void:
	text_row(Profile.CIRCUITS[profile.circuit],22,GOLD)
	command("Opening-sector sprint","sprint","sprint","Race the same grid to the gold stripe after the opening corners.")
	command("Driving school   ›","school_menu","school","Three short challenges against a target time, always in the dry.")
	var watch := "Watch AI race"
	if profile.options.qualifying: watch += "   ·   Simulated qualifying"
	command(watch,"watch_race","watch_race","The AI drives every car. Left and right change the car you follow.")
	button("Back",back,"back")

func build_garage() -> void:
	text_row(Profile.CIRCUITS[profile.circuit],22,GOLD)
	link(func(): return "Team car   ·   "+Profile.Teams.NAMES[profile.options.team]+"   ›","teams","team","Choose the team whose car you drive.")
	link(setup_caption,"setup","setup","Adjust wing, gearing and brake balance for this circuit.")
	button("Back",back,"back")

# The championship in progress's field: "6 cars · McLaren".
func season_field() -> String:
	return "%d cars  ·  %s" % [profile.season_teams.size(),Profile.Teams.NAMES[int(profile.season_teams[0])]]

func options_field() -> String:
	return "%d cars  ·  %s" % [int(profile.options.grid_size),Profile.Teams.NAMES[int(profile.options.team)]]

# Continuing a championship whose field or team no longer matches the options: keep it as it
# started, or start a new one with the options.
func build_new_season() -> void:
	text_row("This championship runs %s, as it started. Race options and Team car now say %s." % [season_field(),options_field()],17,CREAM)
	default_focus = "championship_continue"
	command("Continue round %d   ·   %s" % [profile.season_round,season_field()],"championship_continue","championship_continue","Keep this season's field, team and points.")
	command("New championship   ·   %s   ›" % options_field(),"championship_new","championship_new","Review replacing the current season with your race options.")
	button("Back",back,"back")

func add_session_exit(exit_action: String, into: Container = null) -> void:
	var caption := "Main menu"
	match exit_action:
		"retire": caption = "Retire   ·   0 points this round   ›"
		"end_shared_race": caption = "End race for everyone   ›"
		"leave_shared_race": caption = "Leave race"
	session_exit_row = command(caption,exit_action,"","",into)

func build_pause() -> void:
	return_page = "pause"
	var race_live: bool = live.call()
	var exit_action: String = session_exit.call()
	var last: bool = not race_live and replay_ready.call()
	var crash: bool = not race_live and crash_ready.call()
	if race_live: text_row(live_status_text(),17,GOLD)
	command("Return to broadcast" if race_live and watching.call() else "Resume","resume")
	if mode!="school" and not (spectating or watching.call()): command("Return car to track","recover")
	if championship and rounds_scored()>0: link("Championship standings   ›","standings","standings")
	if not guest and exit_action!="end_shared_race": command("Restart session","restart")
	if mode=="trial": command("Finish Time Trial","end_trial")
	if mode=="qualify": command("Finish qualifying","end_qualifying")
	link("Settings   ›","settings","settings")
	add_session_exit(exit_action)
	if last and crash: section("REPLAYS")
	if last: command("Replay last 30 seconds","replay")
	if crash: command("Replay the last crash","replay_crash")

func build_pit_tyres() -> void:
	default_focus = "resume"
	if restart_note.is_empty():
		text_row(pit_summary.call(),17,CREAM)
		command("Stay out","resume","","Resume driving without booking a stop.")
	else:
		text_row(restart_note,17,CREAM)
		command("Keep these tyres","resume","","Go to the grid on the tyres already fitted.")
	command(Profile.Tyres.description(Profile.Tyres.SOFT),"box_soft")
	command(Profile.Tyres.description(Profile.Tyres.HARD),"box_hard")
	command(Profile.Tyres.description(Profile.Tyres.INTER),"box_inter")
	command(Profile.Tyres.description(Profile.Tyres.WET),"box_wet")

func round_options_open() -> bool:
	return page=="race_options" and not trail.is_empty() and trail[-1].page=="championship_details"

func build_race_options() -> void:
	if round_options_open():
		text_row(season_round_caption(),19,GOLD)
		text_row("These settings also apply to free play.",16,CREAM)
	if not round_options_open() or profile.season_round==0: option("grid_size")
	for key in ["start_tyre","laps","qualifying","weather","time_of_day","rival_skill","hybrid","formation","manual_launch","cooldown_lap"]: option(key)
	button("Back",back,"back")

func build_settings() -> void:
	if is_pause_overlay(): default_focus = pause_settings_category
	text_row("Changes apply without restarting and save automatically.",16,CREAM)
	for key: String in SETTINGS_CATEGORIES:
		var category: Dictionary = SETTINGS_CATEGORIES[key]
		link(category.title+"   ›",key,key,category.hint)
	button("Back",back,"back")

func build_settings_category() -> void:
	if is_pause_overlay(): pause_settings_category = page
	for key: String in SETTINGS_CATEGORIES[page].options: option(key)
	if page=="controls":
		link("Remap driving controls   ›","remap","remap","Change the keys and controller buttons for driving.")
		link("Calibrate pedals   ›","calibrate","calibrate","Measure where the controller's throttle and brake triggers rest and how far they press.")
		for action: String in Pedals.ACTIONS:
			if pedals.worn(action): text_row("The %s trigger rests at %d%% pressed. The car measures it from there; Calibrate pedals also records how far it presses. If it gets worse, check the controller." % [pedal_name(action),roundi(pedals.rest[action]*100.0)],15,GOLD)
	if page=="graphics":
		link("Recorded frame rates   ›","frame_rates","frame_rates","FPS recorded while you drive, for each circuit and graphics level, and by corner.")
	button("Back",back,"back")

func build_setup() -> void:
	var id := scheduled_setup_circuit() if page=="round_setup" else profile.circuit
	var usual := CarSetup.circuit_default(id)
	text_row(Profile.CIRCUITS[id],20,GOLD)
	text_row("Circuit default · "+CarSetup.describe(usual),16,CREAM)
	text_row("Current setup",16,CREAM)
	setup_option(id,"Wing level","wing",range(1,CarSetup.WINGS+1),"Less wing is faster on the straights. More wing grips harder in the bends.")
	setup_option(id,"Gearing","gearing",[CarSetup.STANDARD,CarSetup.LONG],"Long gears allow a higher top speed but pull a little less out of corners.")
	setup_option(id,"Brake balance","brake",CarSetup.BALANCES,"Brakes stop soonest at 52 to 56% front. With more rear bias, the rears can lock first without ABS.")
	var report: String = setup_report.call(id)
	if report!="": text_row(report,16,CREAM).set_meta("caption",setup_report.bind(id))
	button("Use the circuit's usual setup",func():
		if profile.setups.erase(id): save_setup(id)
	,"usual","Restore the displayed circuit default.")
	setup_status_row = text_row(setup_save_status.bind(id),16,GOLD)
	button("Back",back,"back")

func build_results() -> void:
	var exit_action: String = session_exit.call()
	summary_row = text_row(summary,22,GOLD,report_header)
	if not final_player_result.is_empty():
		text_row(grid_to_finish(final_player_result),17,CREAM,report_header)
	if not new_records.is_empty():
		text_row("\n".join(new_records.map(new_record_text)),17,GOLD,report_header)
	if report.begins_with("Pos\tDriver\t"):
		ensure_classification()
		details = classification_details
		details.show()
	else:
		details = VBoxContainer.new()
		details.add_theme_constant_override("separation",4)
		column.add_child(details)
	refresh_report()
	var telemetry_panel: TelemetryGraph
	if not graph.is_empty():
		var key := "Speed along your best lap:  gold this session  ·  blue personal best" if not (graph.reference as Dictionary).is_empty() else "Speed along your best lap:  gold this session"
		var gaps: PackedFloat32Array = graph.get("delta",PackedFloat32Array())
		var middle := "  Then seconds behind the personal best (up) or ahead of it (down)." if gaps.size()>=2 else ""
		text_row(key+"  ·  faint the planned speed."+middle+"  Below: throttle green, brake red.",15,CREAM)
		telemetry_panel = TelemetryGraph.new()
		telemetry_panel.data = graph
		telemetry_panel.custom_minimum_size = Vector2(0,310 if gaps.size()>=2 else 250)
		column.add_child(telemetry_panel)
	var next_challenge := mode=="school" and school_passed and school_next
	var locked := championship and mode=="race" and awaiting!=""
	if mode=="school":
		if next_challenge: report_primary("Next challenge","school_next")
		else: report_primary("Retry","restart")
	elif mode=="qualify":
		report_primary("Start race","start_race")
	elif locked:
		awaiting_row = text_row(awaiting,17,GOLD,report_header)
	elif championship:
		if finale_ready: report_primary("Championship finale   ›","finale","The season's podium and final standings.")
		elif season_next!="": report_primary("Next round   ·   "+season_next,"championship")
	elif guest and mode=="race":
		text_row("Waiting for the host to start the next race.",17,GOLD,report_header)
	elif exit_action=="end_shared_race":
		text_row("The race continues while other cars finish.",17,GOLD,report_header)
	else:
		var caption := "Race again"
		if mode=="trial": caption = "Drive again"
		elif mode=="sprint": caption = "Sprint again"
		elif spectating: caption = "Watch again"
		report_primary(caption,"restart")

	var secondary := report_options()
	if mode=="school":
		if next_challenge: command("Retry","restart","","",secondary)
		elif school_next: command("Next challenge","school_next","","",secondary)
		command("Driving school   ›","school_menu","","",secondary)
	elif mode=="qualify":
		command("Qualify again","restart","","",secondary)
	elif locked:
		command("Restart race","restart","","",secondary)
	elif championship and not profile.championship_history.is_empty():
		button("Championship history   ›",open_history,"history","",secondary)
	if not final_player_result.is_empty():
		button("Lap details   ›",open_lap_details.bind(final_player_result),"lap_details","",secondary)
	if is_instance_valid(telemetry_panel):
		button("View telemetry",scroll.ensure_control_visible.bind(telemetry_panel),"telemetry","",secondary)
	if mode!="school" and not live.call():
		if replay_ready.call(): command("Watch replay","replay","","The last 30 seconds again from beside the track.",secondary)
		if crash_ready.call(): command("Replay the last crash","replay_crash","","",secondary)
	add_report_pictures(secondary)
	secondary.visible = secondary.get_child_count()>0
	if not locked: add_session_exit(exit_action,report_actions)

func report_primary(caption: String, action: String, hint := "") -> void:
	var item := command(caption,action,"",hint,report_actions)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_color_override("font_color",GOLD)

func report_options() -> GridContainer:
	var options := GridContainer.new()
	options.columns = 2
	options.add_theme_constant_override("h_separation",6)
	options.add_theme_constant_override("v_separation",6)
	report_actions.add_child(options)
	options.child_entered_tree.connect(func(child: Node):
		(child as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	)
	return options

func add_report_pictures(options: GridContainer) -> void:
	if not picture_ready: return
	button(PICTURE_TITLE,press_picture,"podium_picture",picture_hint.bind(false),options)
	button(RESULTS_TITLE,press_results_picture,"results_picture",picture_hint.bind(true),options)

func picture_hint(results: bool) -> String:
	var shortcuts := picture_shortcuts(results)
	return "Picture shortcut · "+shortcuts if shortcuts!="" else ""

func picture_shortcuts(results: bool) -> String:
	var shortcuts := PackedStringArray()
	var can_restart := page=="results" and find_row("restart")!=null
	if not can_restart or int(profile.keys.restart)!=KEY_F12:
		shortcuts.append("Shift+F12" if results else "F12")
	var pad_button := JOY_BUTTON_RIGHT_SHOULDER if results else JOY_BUTTON_Y
	if not can_restart or int(profile.pads.restart)!=pad_button:
		shortcuts.append("RB" if results else "Y")
	return " / ".join(shortcuts)

func build_picture_button() -> void:
	corner_button(picture_button,CAMERA_ICON,PICTURE_TITLE,0,press_picture)
	corner_button(results_button,TABLE_ICON,RESULTS_TITLE,1,press_results_picture)
	picture_label.add_theme_font_size_override("font_size",14)
	picture_label.add_theme_color_override("font_color",CREAM)
	picture_label.add_theme_color_override("font_outline_color",Color("#07090c"))
	picture_label.add_theme_constant_override("outline_size",6)
	picture_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	picture_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	picture_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	picture_label.offset_right = -PICTURE_MARGIN
	picture_label.offset_top = PICTURE_MARGIN+CORNER_STEP*2+2
	picture_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture_label.visible = false
	backdrop.add_child(picture_label)

# A round corner button: its icon, its name while the pointer is on it, its row from the top.
func corner_button(item: Button, icon: String, title: String, row: int, action: Callable) -> void:
	var drawing := Image.new()
	drawing.load_svg_from_string(icon,0.6)
	item.icon = ImageTexture.create_from_image(drawing)
	item.focus_mode = Control.FOCUS_NONE
	item.add_theme_font_size_override("font_size",17)
	for colour in ["font_color","font_hover_color","font_pressed_color"]: item.add_theme_color_override(colour,CREAM)
	item.add_theme_color_override("icon_normal_color",Color(CREAM,0.8))
	item.add_theme_color_override("icon_hover_color",CREAM)
	item.add_theme_color_override("icon_pressed_color",GOLD)
	item.add_theme_constant_override("h_separation",10)
	for state in ["normal","hover","pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#07090c",0.3 if state=="normal" else 0.78)
		style.border_color = Color(CREAM,0.3 if state=="normal" else 0.65)
		style.set_border_width_all(1)
		style.set_corner_radius_all(26)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		item.add_theme_stylebox_override(state,style)
	item.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	item.set_meta("title",title)
	item.set_meta("row",row)
	item.mouse_entered.connect(name_picture_button.bind(item,true))
	item.mouse_exited.connect(name_picture_button.bind(item,false))
	item.pressed.connect(action)
	item.visible = false
	backdrop.add_child(item)
	name_picture_button(item,false)

# A results sheet: a title bar and table rows on a page, with a corner folded over, in white.
const TABLE_ICON := "<svg xmlns='http://www.w3.org/2000/svg' width='48' height='48' viewBox='0 0 48 48'><path d='M9 5 H31 L39 13 V43 H9 Z' fill='none' stroke='#ffffff' stroke-width='3' stroke-linejoin='round'/><path d='M31 5 V13 H39' fill='none' stroke='#ffffff' stroke-width='3' stroke-linejoin='round'/><rect x='14' y='18' width='14' height='3.5' rx='1' fill='#ffffff'/><rect x='14' y='26' width='20' height='3' rx='1' fill='#ffffff'/><rect x='14' y='32' width='20' height='3' rx='1' fill='#ffffff'/><rect x='14' y='38' width='20' height='3' rx='1' fill='#ffffff'/></svg>"

# A camera: body with its top bump, lens and flash, in white for the icon colours to tint.
const CAMERA_ICON := "<svg xmlns='http://www.w3.org/2000/svg' width='48' height='48' viewBox='0 0 48 48'><path d='M17 10 H31 L34 15 H41 A4 4 0 0 1 45 19 V37 A4 4 0 0 1 41 41 H7 A4 4 0 0 1 3 37 V19 A4 4 0 0 1 7 15 H14 Z' fill='none' stroke='#ffffff' stroke-width='3' stroke-linejoin='round'/><circle cx='24' cy='27.5' r='8' fill='none' stroke='#ffffff' stroke-width='3'/><circle cx='38.5' cy='21' r='2' fill='#ffffff'/></svg>"

# Shows the title while the pointer is on the button; the button stays in the corner and
# widens to the left.
func name_picture_button(item: Button, named: bool) -> void:
	item.text = str(item.get_meta("title")) if named else ""
	if named:
		var shortcuts := picture_shortcuts(item==results_button)
		if shortcuts!="": item.text += "   "+shortcuts
	var fit := item.get_minimum_size()
	var top := PICTURE_MARGIN+CORNER_STEP*int(item.get_meta("row"))
	item.offset_right = -PICTURE_MARGIN
	item.offset_left = -PICTURE_MARGIN-fit.x
	item.offset_top = top
	item.offset_bottom = top+fit.y

func update_picture_button() -> void:
	picture_button.visible = picture_ready and page in PICTURE_PAGES
	results_button.visible = picture_button.visible
	picture_label.visible = picture_button.visible and picture_note!=""
	picture_label.text = picture_note

func press_picture() -> void:
	if not picture_button.visible: return
	play_ui("confirm")
	requested.emit("podium_picture")

func press_results_picture() -> void:
	if not results_button.visible or carding: return
	play_ui("confirm")
	requested.emit("results_picture")

# The results picture: the page's title, summary and whole table, however long, on the menu's
# panel beside still (the podium as it stands behind the page), drawn off screen at the
# window's width and as tall as the table needs. null when it cannot be drawn (headless).
func results_card(still: Image) -> Image:
	if carding or DisplayServer.get_name()=="headless": return null
	carding = true
	var screen := Vector2i(get_viewport().get_visible_rect().size)
	var width: int = STANDINGS_WIDTH if page=="season_final" else RESULTS_WIDTH
	var view := SubViewport.new()
	view.disable_3d = true
	view.transparent_bg = false
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = screen
	add_child(view)
	var ground := ColorRect.new()
	ground.color = Color("#0b0f15")
	view.add_child(ground)
	var photo := TextureRect.new()
	if still!=null and not still.is_empty(): photo.texture = ImageTexture.create_from_image(still)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	view.add_child(photo)
	var panel := Shade.new()
	panel.body = width
	view.add_child(panel)
	var sheet := VBoxContainer.new()
	sheet.add_theme_constant_override("separation",6)
	sheet.position = Vector2(44,28)
	sheet.size = Vector2(width-84,0)
	view.add_child(sheet)
	page_header(sheet)
	text_row(summary,22,GOLD,sheet)
	var table := VBoxContainer.new()
	table.add_theme_constant_override("separation",4)
	sheet.add_child(table)
	fill_report(table,season_report if page=="season_final" else report)
	await RenderingServer.frame_post_draw
	# As tall as the table needs; the podium stays its own shape, centred down the right.
	var tall := maxi(screen.y,ceili(sheet.get_combined_minimum_size().y)+28+28)
	view.size = Vector2i(screen.x,tall)
	ground.size = Vector2(screen.x,tall)
	panel.size = Vector2(width+Shade.FADE,tall)
	photo.size = Vector2(screen)
	photo.position = Vector2(0,(tall-screen.y)*0.5)
	panel.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var card := view.get_texture().get_image()
	view.queue_free()
	carding = false
	return card

# Where the picture went, under the button, fading after a few seconds.
func picture_saved(note: String) -> void:
	picture_note = note
	update_picture_button()
	picture_label.modulate.a = 1.0
	var fade := create_tween()
	fade.tween_interval(4.0)
	fade.tween_property(picture_label,"modulate:a",0.0,0.6)
	fade.tween_callback(func() -> void:
		if picture_note==note:
			picture_note = ""
			update_picture_button()
	)

# The championship table after the finale: each round's top three and the final standings.
func build_season_final() -> void:
	summary_row = text_row(summary,22,GOLD,report_header)
	details = VBoxContainer.new()
	details.add_theme_constant_override("separation",4)
	column.add_child(details)
	draw_report(season_report)
	var secondary := report_options()
	if not profile.championship_history.is_empty():
		button("Championship history   ›",open_history,"history","",secondary)
	add_report_pictures(secondary)
	secondary.visible = secondary.get_child_count()>0
	add_session_exit("home",report_actions)
	default_focus = "home"

func play_ui(kind: String) -> void:
	if building or not visible or DisplayServer.get_name()=="headless": return
	ui_voice.stream = ui_sounds[kind]
	ui_voice.volume_db = linear_to_db(maxf(float(profile.options.effects)*0.6,0.00001))
	ui_voice.play()

func open_history() -> void:
	history_return = page
	history_index = profile.championship_history.size()-1
	if page=="driver" and history_index>0 and profile.championship_history[history_index].is_empty():
		history_index -= 1
	open("history","history")

func browse_history(index: int) -> void:
	history_index = index
	show_page("history")

# Leaves the delete confirmation for the season now in the deleted one's place, or for the
# page that opened the history once no season is left.
func season_deleted() -> void:
	history_index = clampi(history_index,0,maxi(0,profile.championship_history.size()-1))
	if profile.championship_history.is_empty(): trail.pop_back()
	else: trail[-1].merge({"key":"","scroll":0},true)
	close_page()

func draw_history() -> void:
	var rounds: Array = profile.championship_history[history_index]
	if history_index>0: button("Previous season",browse_history.bind(history_index-1),"previous_season")
	if history_index+1<profile.championship_history.size(): button("Next season",browse_history.bind(history_index+1),"next_season")
	if season_deletable.call(history_index):
		command("Delete this season","delete_season","delete_season","Permanently remove this season from Championship history. You confirm it first.")
		default_focus = "previous_season" if history_index>0 else ("next_season" if history_index+1<profile.championship_history.size() else "back")
	button("Back",back,"back")
	if rounds.is_empty():
		text_row("Season %d   ·   No rounds recorded yet" % (history_index+1),20,CREAM)
	else:
		var last: Dictionary = rounds[-1]
		# Rounds saved before they were kept have no standings, and seasons of one car a team have
		# none for teams.
		var teams: Array = last.get("teams",[])
		var drivers: Array = last.get("drivers",[])
		var complete: bool = last.round==Profile.SEASON.size()
		var heading := "%s   ·   %d points" % [Profile.Teams.NAMES[last.team],last.total]
		if complete and not drivers.is_empty(): heading = places_text(drivers,teams,last.team)
		text_row("Season %d   ·   %s" % [history_index+1,heading],22,GOLD)
		if complete and not drivers.is_empty(): text_row("Champion   %s   ·   %d points" % [race_driver(drivers[0][0],last.team),drivers[0][1]],20,GOLD)
		if complete and not teams.is_empty(): text_row("Constructors' champion   %s   ·   %d points" % [Profile.Teams.NAMES[teams[0][0]],teams[0][1]],20,GOLD)
		for row: Dictionary in rounds:
			if row.has("drivers_title"): text_row(title_won_text("Drivers'",race_driver(row.drivers_title,row.team),row),17,CREAM)
			if row.has("teams_title"): text_row(title_won_text("Constructors'",Profile.Teams.NAMES[row.teams_title],row),17,CREAM)
		# The season in progress may have been settled before rounds noted it: then the round is unknown.
		if history_index==profile.championship_history.size()-1 and profile.season_round==last.round+1:
			var titles := profile.titles_won(profile.rounds_left())
			var remaining := "with %d %s left" % [profile.rounds_left(),"round" if profile.rounds_left()==1 else "rounds"]
			if titles.drivers>=0 and not rounds.any(func(row: Dictionary) -> bool: return row.has("drivers_title")):
				text_row("Drivers' title already won by %s, %s" % [race_driver(titles.drivers,last.team),remaining],17,CREAM)
			if titles.teams>=0 and not rounds.any(func(row: Dictionary) -> bool: return row.has("teams_title")):
				text_row("Constructors' title already won by %s, %s" % [Profile.Teams.NAMES[titles.teams],remaining],17,CREAM)
		var difficulty := season_difficulty_text(rounds)
		if difficulty!="": text_row(difficulty,17,CREAM)
		if rounds[0].round>1: text_row("Results recorded from round %d." % rounds[0].round,16,CREAM)
		var awards := season_awards_report(rounds)
		if not awards.is_empty(): text_row(awards,17,CREAM)
		details = VBoxContainer.new()
		column.add_child(details)
		var lines := PackedStringArray(["Round\tCircuit\tGrid\tFinish\tStops\tPenalty\tPoints\tTotal\tLeader"])
		if not awards.is_empty(): lines[0] += "\tDriver of the Day"
		for row: Dictionary in rounds:
			var line := "%d\t%s\t%s\t%s\t%s\t%s\t+%d\t%d\t%s" % [
				row.round,Profile.CIRCUITS[row.circuit],"P%d"%row.start if row.start>0 else "—",
				"P%d"%row.finish if row.finish>0 else "DNF",str(row.stops) if row.stops>=0 else "—",
				"%.0f s"%row.penalty if row.penalty>=0 else "—",row.points,row.total,race_driver(row.leader,row.team)]
			if not awards.is_empty(): line += "\t"+round_award_recipient(row)
			lines.append(line)
		var after := "" if complete else " after round %d" % last.round
		if not drivers.is_empty(): lines.append_array(["","Drivers"+after,ranking_table("Driver",drivers,race_driver.bind(last.team))])
		if not teams.is_empty(): lines.append_array(["","Teams"+after,team_table(teams)])
		draw_report("\n".join(lines))
		for row: Dictionary in rounds:
			if row.previous>=0 and row.previous!=row.leader:
				text_row("Round %d   ·   %s took the lead from %s." % [row.round,race_driver(row.leader,row.team),race_driver(row.previous,row.team)],16,CREAM)

# The rival skill a season was driven at, by runs of rounds where it changed; "" when no round
# recorded it.
func season_difficulty_text(rounds: Array) -> String:
	var runs := []
	for row: Dictionary in rounds:
		var skill: int = row.get("difficulty",-1)
		if runs.is_empty() or runs[-1][0]!=skill: runs.append([skill,row.round,row.round])
		else: runs[-1][2] = row.round
	if runs.all(func(run: Array) -> bool: return run[0]<0): return ""
	if runs.size()==1: return "Difficulty   ·   "+Profile.SKILL_NAMES[runs[0][0]]
	var parts := PackedStringArray(["Difficulty"])
	for run: Array in runs:
		parts.append("%s, %s" % [Profile.SKILL_NAMES[run[0]] if run[0]>=0 else "Not recorded",
			"round %d" % run[1] if run[1]==run[2] else "rounds %d–%d" % [run[1],run[2]]])
	return "   ·   ".join(parts)

func season_awards_report(season: Array) -> String:
	var counts := {}
	for row: Dictionary in season:
		var recipient := round_award_recipient(row)
		if recipient!="—": counts[recipient] = int(counts.get(recipient,0))+1
	if counts.is_empty(): return ""
	var recipients := counts.keys()
	recipients.sort_custom(func(a: String,b: String) -> bool: return counts[a]>counts[b] if counts[a]!=counts[b] else a<b)
	var entries := PackedStringArray(["Driver of the Day awards"])
	for recipient: String in recipients: entries.append("%s %d" % [recipient,counts[recipient]])
	return "   ·   ".join(entries)

func round_award_recipient(row: Dictionary) -> String:
	var id: int = row.get("driver_of_the_day_team",-1)
	if id<0 or id>=Profile.Teams.MOST: return "—"
	if id==row.team:
		return profile.shown_name()+" (you)" if not profile.driver_name.is_empty() else "You"
	return Profile.Teams.driver(id)

# A driver in a saved round, by number; the player drives the first car of their team.
func race_driver(id: int, player_team: int) -> String:
	return profile.shown_name() if id==player_team else Profile.Teams.driver(id)

# The constructors' championship as a table, from rows of [team, points, wins, podiums] in order.
func team_table(table: Array) -> String:
	return ranking_table("Team",table,func(team: int) -> String: return Profile.Teams.NAMES[team])

# A championship as a table, from rows of [number, points, wins, podiums] in order; named gives
# the name for a number.
func ranking_table(heading: String, table: Array, named: Callable) -> String:
	var rows := PackedStringArray(["Pos\t%s\tPoints\tGap\tWins\tPodiums" % heading])
	for place in range(table.size()):
		var row: Array = table[place]
		rows.append("%d\t%s\t%d\t%s\t%d\t%d" % [place+1,named.call(row[0]),row[1],"—" if place==0 else "-%d" % (table[0][1]-row[1]),row[2],row[3]])
	return "\n".join(rows)

# What the player can still reach in each championship, one line for each; once the season has
# ended, the final places.
func title_lines() -> PackedStringArray:
	if profile.season_round==0: return PackedStringArray([final_places()])
	var lines := PackedStringArray([title_line("Drivers'",profile.driver_outlook())])
	if profile.has_team_championship(): lines.append(title_line("Constructors'",profile.team_outlook()))
	return lines

func title_line(title: String, outlook: Dictionary) -> String:
	var left := profile.rounds_left()
	if outlook.won: return "%s title won with %d %s left" % [title,left,"round" if left==1 else "rounds"]
	if outlook.rank>1: return "%s title out of reach, best possible P%d" % [title,outlook.rank]
	var round: int = profile.season_round+outlook.rounds-1
	return "%s title: earliest at round %d, %s" % [title,round,Profile.CIRCUITS[profile.season_order[round-1]]]

# Who won a title in a saved season, and at which of its rounds.
func title_won_text(title: String, winner: String, row: Dictionary) -> String:
	var round: int = row.round
	var left := Profile.SEASON.size()-round
	var circuit: String = Profile.CIRCUITS[row.circuit]
	if left==0: return "%s title won by %s at the final round, %s" % [title,winner,circuit]
	return "%s title won by %s at round %d, %s, with %d %s left" % [title,winner,round,circuit,left,"round" if left==1 else "rounds"]

func final_places() -> String:
	return places_text(profile.driver_standings(),profile.team_standings() if profile.has_team_championship() else [],profile.season_teams[0])

# The player's place in the drivers' standings and, where there are any, their team's in the teams'.
func places_text(drivers: Array, teams: Array, team: int) -> String:
	var parts := PackedStringArray()
	for entry: Array in [["You",drivers],[Profile.Teams.NAMES[team],teams]]:
		for place in range(entry[1].size()):
			var row: Array = entry[1][place]
			if row[0]==team: parts.append("%s P%d, %d %s" % [entry[0],place+1,row[1],"point" if row[1]==1 else "points"])
	return "   ·   ".join(parts)

# Rounds scored in the championship in progress, or in the last one once it has ended; 0 when
# there is nothing to show.
func rounds_scored() -> int:
	if profile.season_round>0: return profile.season_round-1
	for points in profile.season_points:
		if points>0: return Profile.SEASON.size()
	return 0

# The championship table: every driver's points, gap to the leader, wins and podiums.
func draw_standings() -> void:
	var done := rounds_scored()
	if done==0:
		text_row("No rounds scored yet.",20,CREAM)
		button("Back",back,"back")
		return
	var table := profile.standings()
	var leader: int = profile.season_points[table[0]]
	var caption := "After round %d of %d" % [done,Profile.SEASON.size()]
	if profile.season_round>0: caption += "   ·   Next   %s" % Profile.CIRCUITS[profile.season_order[profile.season_round-1]]
	else: caption = "Final standings   ·   Champion   %s" % standings_name(table[0])
	text_row(caption,20,GOLD)
	if profile.season_round==0 and profile.has_team_championship():
		text_row("Constructors' champion   %s" % Profile.Teams.NAMES[profile.team_standings()[0][0]],20,GOLD)
	if not profile.championship_history.is_empty():
		var awards := season_awards_report(profile.championship_history[-1])
		if not awards.is_empty(): text_row(awards,17,CREAM)
	details = VBoxContainer.new()
	column.add_child(details)
	var lines := PackedStringArray(["Pos\tDriver\tTeam\tPoints\tGap\tWins\tPodiums"])
	for place in range(table.size()):
		var i: int = table[place]
		var points: int = profile.season_points[i]
		var places: Array = profile.season_places[i]
		var podiums := 0
		for k in range(mini(3,places.size())): podiums += int(places[k])
		lines.append("%d\t%s\t%s\t%d\t%s\t%d\t%d" % [place+1,standings_name(i)+("   ·   you" if i==0 and profile.driver_name!="" else ""),Profile.Teams.NAMES[int(profile.season_teams[i])],points,"—" if place==0 else "-%d" % (leader-points),int(places[0]) if places.size()>0 else 0,podiums])
	if profile.has_team_championship(): lines.append_array(["","Teams",team_table(profile.team_standings())])
	draw_report("\n".join(lines))
	var own := table.find(0)+1
	if own>1:
		text_row("You are P%d, %d %s behind the leader." % [own,leader-int(profile.season_points[0]),"point" if leader-int(profile.season_points[0])==1 else "points"],16,CREAM)
	# Under the tables, where the page opens: a full field scrolls down to its first button.
	for line: String in title_lines(): text_row(line,17,CREAM)
	if not profile.championship_history.is_empty(): button("Championship history   ›",open_history,"history")
	button("Back",back,"back")

func standings_name(i: int) -> String:
	return profile.shown_name() if i==0 else Profile.Teams.driver(Profile.Teams.driver_ids(profile.season_teams)[i])

func ensure_classification() -> void:
	if is_instance_valid(classification_details): return
	classification_details = VBoxContainer.new()
	classification_details.add_theme_constant_override("separation",4)
	classification_details.hide()
	column.add_child(classification_details)
	classification_card = table_card()
	classification_grid = GridContainer.new()
	classification_grid.add_theme_constant_override("h_separation",12)
	classification_grid.add_theme_constant_override("v_separation",3)
	classification_card.add_child(classification_grid)
	classification_details.add_child(classification_card)

# Attach one row per finish-camera tick. No times or placings are frozen here.
func prepare_classification(drivers: int) -> void:
	if visible or not report.begins_with("Pos\tDriver\t"): return
	ensure_classification()
	var first := classification_grid.get_child_count()
	if first==0: classification_grid.columns = report.get_slice("\n",0).count("\t")+1
	var columns := classification_grid.columns
	var row := first/columns
	if row>drivers: return
	var values := report.get_slice("\n",row).split("\t")
	if values.size()!=columns: return
	var own := row>0 and values.has(profile.shown_name())
	for c in range(columns):
		var cell := Label.new()
		cell.text = values[c].replace(CELL_BREAK,"\n")
		style_cell(cell,row==0,own,c>=2 and c<columns-1,c==1 or c==columns-1)
		classification_grid.add_child(cell)

func style_cell(cell: Label, heading_cell: bool, own: bool, numeric: bool, wrap: bool) -> void:
	var colour := GOLD if heading_cell else (OWN_ROW if own else CREAM)
	if not cell.has_theme_font_size_override("font_size"):
		cell.add_theme_font_size_override("font_size",14 if heading_cell else 17)
		if heading_cell: cell.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		if wrap:
			cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not cell.has_theme_color_override("font_color") or cell.get_theme_color("font_color")!=colour:
		cell.add_theme_color_override("font_color",colour)
	var alignment := HORIZONTAL_ALIGNMENT_RIGHT if numeric else HORIZONTAL_ALIGNMENT_LEFT
	if cell.horizontal_alignment!=alignment: cell.horizontal_alignment = alignment

func refresh_report() -> void:
	draw_report(report)

func add_driver_of_the_day(target: Container) -> void:
	var card := table_card()
	var style := card.get_theme_stylebox("panel") as StyleBoxFlat
	style.bg_color = Color("#211b16ef")
	style.border_color = Color(GOLD,0.65)
	style.border_width_left = 3
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",2)
	card.add_child(body)
	target.add_child(card)
	text_row("DRIVER OF THE DAY",13,GOLD,body).add_theme_font_override("font",spaced)
	text_row(driver_of_the_day.name,22,CREAM,body).add_theme_font_override("font",italic)
	var gain: int = driver_of_the_day.gained
	var change := "Position held" if gain==0 else "%+d %s" % [gain,"place" if absi(gain)==1 else "places"]
	var stats := PackedStringArray(["P%d → P%d" % [driver_of_the_day.start,driver_of_the_day.finish],change])
	if driver_of_the_day.best_lap>0: stats.append("Best clean lap %s" % Profile.clock_time(driver_of_the_day.best_lap))
	var stops: int = driver_of_the_day.stops
	stats.append("%d %s" % [stops,"stop" if stops==1 else "stops"])
	if driver_of_the_day.penalty>0: stats.append("+%.0f s penalty" % driver_of_the_day.penalty)
	text_row("   ·   ".join(stats),16,OWN_ROW,body)

func add_driver_of_the_day_badge(target: Container) -> void:
	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.tooltip_text = "Driver of the Day"
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#584023")
	style.set_corner_radius_all(3)
	style.content_margin_left = 5
	style.content_margin_right = 5
	badge.add_theme_stylebox_override("panel",style)
	var label := Label.new()
	label.text = DOTD_BADGE
	label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color",GOLD)
	badge.add_child(label)
	target.add_child(badge)

# Draws the report: runs of lines with tabs become a table whose number columns are aligned
# right, and other lines are plain text.
func draw_report(content: String, races: Array = []) -> void:
	if not is_instance_valid(details): return
	if details.get_instance_id()==drawn_details and content==drawn_report: return
	drawn_details = details.get_instance_id()
	drawn_report = content
	for child in details.get_children():
		if details==classification_details and child==classification_card: continue
		details.remove_child(child)
		child.queue_free()
	fill_report(details,content,races)

# The report's lines into target: runs of lines with tabs become tables, others plain text.
func fill_report(target: Container, content: String, races: Array = []) -> void:
	var has_award := page=="results" and not driver_of_the_day.is_empty()
	if has_award: add_driver_of_the_day(target)
	var lines := content.split("\n")
	var k := 0
	while k<lines.size():
		if not lines[k].contains("	"):
			var item := Label.new()
			item.text = lines[k]
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item.add_theme_font_size_override("font_size",17 if lines[k]!="" else 6)
			item.add_theme_color_override("font_color",CREAM)
			target.add_child(item)
			k += 1
			continue
		var rows: Array[PackedStringArray] = []
		var columns := 0
		while k<lines.size() and lines[k].contains("	"):
			rows.append(lines[k].split("	"))
			columns = maxi(columns,rows[rows.size()-1].size())
			k += 1
		var header := rows[0][0] in ["Pos","Sector","Round","Date (UTC)","Lap","Group","Record","Circuit","Corner"]
		var numeric: Array[bool] = []
		for c in range(columns):
			var all_numbers := c>0
			for r in range(1 if header else 0,rows.size()):
				var cell := rows[r][c] if c<rows[r].size() else ""
				if cell!="" and not (cell[0] in "0123456789+-—" or cell in ["On course","No time"] or cell.begins_with("DNF") or cell.begins_with("Lap ")): all_numbers = false
			numeric.append(all_numbers)
		var reuse := target==classification_details and k==rows.size()
		var grid := classification_grid if reuse else GridContainer.new()
		if reuse and grid.columns!=columns:
			for child in grid.get_children(): child.free()
		grid.columns = columns
		var compact_table := page in PICTURE_PAGES or (header and rows[0].has("Driver of the Day"))
		if reuse:
			target.move_child(classification_card,-1)
			while grid.get_child_count()>columns*rows.size():
				grid.get_child(-1).free()
		else:
			grid.add_theme_constant_override("h_separation",12 if compact_table or page=="frame_rates" else 18)
			grid.add_theme_constant_override("v_separation",3)
			var card := table_card()
			card.add_child(grid)
			target.add_child(card)
		# The player's own row is picked out in a pale gold.
		var own_name := profile.shown_name() if profile!=null else ""
		for r in range(rows.size()):
			var own_row := r>0 and own_name!="" and (rows[r].has(own_name) or "\t".join(rows[r]).contains("   ·   you"))
			for c in range(columns):
				if not races.is_empty() and r>0 and c==columns-1:
					var race_record: Dictionary = races[r-1]
					var action: Button
					if page=="frame_rates": action = button("Corners   ›",open_frame_corners.bind(race_record),"frames_"+FrameStats.key(race_record),"",grid)
					else: action = button("Lap details   ›",open_lap_details.bind(race_record),"race_"+race_record.id,"",grid)
					action.custom_minimum_size.y = 24 if page=="recent_performance" else 28
					action.add_theme_font_size_override("font_size",15)
					action.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
					continue
				var cell_text := (rows[r][c] if c<rows[r].size() else "").replace(CELL_BREAK,"\n")
				var cell_parent: Container = grid
				var slot := r*columns+c
				var badge := has_award and c==columns-1 and cell_text.get_slice("\n",0)==DOTD_BADGE
				var existing: Label
				if reuse and slot<grid.get_child_count():
					var old := grid.get_child(slot)
					if badge or not old is Label: old.free()
					else: existing = old
				if badge:
					var notes := VBoxContainer.new()
					notes.add_theme_constant_override("separation",2)
					grid.add_child(notes)
					if reuse: grid.move_child(notes,slot)
					add_driver_of_the_day_badge(notes)
					cell_parent = notes
					cell_text = cell_text.substr(DOTD_BADGE.length()+1)
					if cell_text.is_empty(): continue
				var cell := existing if existing!=null else Label.new()
				if cell.text!=cell_text: cell.text = cell_text
				var wrap := compact_table and ((header and c<rows[0].size() and rows[0][c] in ["Driver","Circuit","P1","P2","P3","Driver of the Day",""]) or (not header and c==1))
				style_cell(cell,header and r==0,own_row,numeric[c],wrap)
				if existing==null:
					cell_parent.add_child(cell)
					if reuse and cell_parent==grid: grid.move_child(cell,slot)

# A saved option as a choice row, named and explained by OPTIONS.
func option(key: String) -> Button:
	var entry: Array = OPTIONS[key]
	return choice(entry[0],func(): return shown_value(key),func(direction: int) -> void: step_option(key,direction),key,entry[1])

func option_values(key: String) -> Array:
	match key:
		"grid_size": return Profile.Teams.FIELDS
		"start_tyre": return [Profile.Tyres.SOFT,Profile.Tyres.HARD,Profile.Tyres.INTER,Profile.Tyres.WET]
		"laps": return Profile.LAP_CHOICES
		"weather": return range(Profile.WEATHER_NAMES.size())
		"time_of_day": return range(Profile.TIME_NAMES.size())
		"rival_skill": return range(Profile.SKILL_NAMES.size())
		"racing_line": return range(Profile.LINE_NAMES.size())
		"camera": return range(4)
		"field_of_view": return range(45,86)
		"frame_limit": return range(Profile.FRAME_NAMES.size())
		"detail": return range(Profile.DETAIL_NAMES.size())
		"sensitivity": return [0.5,0.75,1.0,1.25,1.5]
		"dead_zone": return [0.05,0.12,0.20,0.30]
		"engine","radio_volume","effects","music": return [0.0,0.2,0.4,0.6,0.8,1.0]
		"radio_frequency": return range(Profile.RADIO_FREQUENCY_NAMES.size())
		"steering_aid","traction_aid","abs","stability_aid","aero_aid","vibration","camera_shake","name_tags","ghost","wall_clock","formation","manual_launch","cooldown_lap","qualifying": return [true,false]
		"hybrid": return [false,true]
		"fullscreen","fps_counter": return [false,true]
	return []

func shown_value(key: String) -> String:
	var val: Variant = profile.options[key]
	match key:
		"start_tyre": return Profile.Tyres.description(int(val))
		"detail": return str(Profile.DETAIL_NAMES[int(val)])
		"rival_skill": return str(Profile.SKILL_NAMES[int(val)])
		"fullscreen","steering_aid","traction_aid","abs","stability_aid","aero_aid","vibration","camera_shake","name_tags","ghost","fps_counter","wall_clock","formation","manual_launch","cooldown_lap","qualifying": return "On" if val else "Off"
		"hybrid": return "2026 hybrid" if val else "Engine only"
		"camera": return ["Chase","Nose","Cockpit","T-cam"][int(val)]
		"field_of_view": return str(val)+" degrees"
		"frame_limit": return str(Profile.FRAME_NAMES[int(val)])
		"radio_volume","effects","engine","dead_zone","music": return "%d%%" % roundi(float(val)*100)
		"radio_frequency": return str(Profile.RADIO_FREQUENCY_NAMES[int(val)])
		"racing_line": return str(Profile.LINE_NAMES[int(val)])
		"sensitivity": return "%.2f×" % val
		"weather": return str(Profile.WEATHER_NAMES[int(val)])
		"time_of_day":
			var shown: String = Profile.TIME_NAMES[int(val)]
			if int(val)==0:
				if round_options_open(): return "Circuit default"
				shown += " (night)" if night_circuit else " (day)"
			return shown
	return str(val)

# Steps a saved option to its next (or previous) choice, saves it and lets the race apply it.
func step_option(key: String, direction := 1) -> void:
	profile.options[key] = stepped(option_values(key),profile.options[key],direction)
	profile.save_driver()
	option_changed.emit(key)
	if visible: refresh()

# The choice after (or before) current, wrapping round. A saved value that is not one of the
# choices (the profile only clamps numbers to their range) steps to the nearest choice that way.
static func stepped(values: Array, current: Variant, direction: int) -> Variant:
	var at := values.find(current)
	if at>=0: return values[posmod(at+direction,values.size())]
	if (current is float or current is int) and (values[0] is float or values[0] is int):
		var order := range(values.size()) if direction>0 else range(values.size()-1,-1,-1)
		for k: int in order:
			if (values[k]>current) if direction>0 else (values[k]<current): return values[k]
	return values[0] if direction>0 else values[-1]

func own_setup(circuit: String) -> Dictionary:
	return CarSetup.checked(profile.setups.get(circuit),CarSetup.circuit_default(circuit))

func setup_option(circuit: String, title: String, key: String, values: Array, hint: String) -> void:
	choice(title,func():
		var val: Variant = own_setup(circuit)[key]
		match key:
			"wing": return "%d of %d" % [int(val),CarSetup.WINGS]
			"gearing": return str(CarSetup.GEARING_NAMES[int(val)])
			"brake": return "%d%% front" % roundi(float(val)*100.0)
		return str(val)
	,func(direction: int) -> void:
		var changed := own_setup(circuit)
		changed[key] = stepped(values,changed[key],direction)
		if changed==CarSetup.circuit_default(circuit): profile.setups.erase(circuit)
		else: profile.setups[circuit] = changed
		save_setup(circuit)
	,key,hint)

func save_setup(circuit: String) -> void:
	setup_changed.emit(circuit)
	profile.save_driver_async()
	refresh()

func setup_save_status(circuit: String) -> String:
	if profile.driver_save_pending: return "Saving setup…"
	if profile.driver_save_error: return "Setup changes are in memory. Retry save to keep them."
	if not profile.setups.has(circuit): return "Using circuit default"
	return "Saved for this circuit" if profile.persist else "Setup applies for this session"

func update_setup_save_status() -> void:
	if is_instance_valid(setup_status_row):
		setup_status_row.text = read(setup_status_row.get_meta("caption"))

func select_team(team: int) -> void:
	if profile.options.team!=team:
		profile.options.team = team
		team_selected.emit()
		profile.save_driver()
	close_page()

func back() -> void:
	play_ui("back")
	notice = ""
	match page:
		"home": pass
		"pause","pit_tyres": requested.emit("resume")
		"retire_confirm","restart_confirm","leave_confirm","recover_confirm","replace_season_confirm","delete_season_confirm","end_shared_race_confirm": requested.emit("cancel_confirmation")
		"results":
			if is_instance_valid(session_exit_row): requested.emit(session_exit.call())
		"season_final": requested.emit("home")
		_:
			if page=="driver": profile.save_driver()
			close_page()

const CONTROL_TITLE_WIDTH := 170.0

# A Controls line: the action's title, then (for the header) column titles or (for an action)
# the keyboard and controller rows that follow, side by side until strip is cleared.
func control_line(title: String, columns: Array) -> void:
	side_by_side()
	var name_label := Label.new()
	name_label.text = title
	name_label.custom_minimum_size.x = CONTROL_TITLE_WIDTH
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size",18)
	name_label.add_theme_color_override("font_color",CREAM)
	strip.add_child(name_label)
	for column_title: String in columns:
		var item := Label.new()
		item.text = column_title
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.add_theme_font_size_override("font_size",14)
		item.add_theme_color_override("font_color",GOLD)
		item.add_theme_font_override("font",heavy)
		# Lines up with the text inside the rows below.
		var inset := StyleBoxEmpty.new()
		inset.content_margin_left = 15
		item.add_theme_stylebox_override("normal",inset)
		strip.add_child(item)
	if not columns.is_empty(): strip = null

func pedal_name(action: String) -> String:
	return "throttle" if action=="gas" else "brake"

func build_calibration() -> void:
	if pedals.profile==null: pedals.profile = profile
	if pedals.controller()!=pedals.guid: pedals.use_controller(pedals.controller())
	pedal_meters.clear()
	if pedals.guid=="":
		calibration_step = ""
		text_row("Connect a controller to calibrate its throttle and brake triggers.",17,CREAM)
		button("Back",back,"back")
		return
	for action: String in Pedals.ACTIONS:
		var meter := PedalMeter.new()
		meter.pedals = pedals
		meter.action = action
		meter.custom_minimum_size.y = 46
		column.add_child(meter)
		pedal_meters.append(meter)
	calibration_status = text_row(calibration_text(),17,CREAM)
	var start_hint := "Release both triggers, then press the throttle fully and let go, then the brake."
	if calibration_step=="done":
		button("Save calibration",save_calibration,"calibration_save","Use these readings for this controller from now on.")
		button("Measure again",start_calibration,"calibration_start",start_hint)
	else:
		button("Start calibration" if calibration_step=="" else "Start again",start_calibration,"calibration_start",start_hint)
	if pedals.calibrated: button("Clear saved calibration",clear_calibration,"calibration_clear","Forget this controller's readings. The car then measures its triggers afresh.")
	button("Back",back,"back")

func start_calibration() -> void:
	calibration_step = "rest"
	calibration_time = 0.0
	calibration_readings = {}
	calibration_saved = false
	for action: String in Pedals.ACTIONS:
		calibration_low[action] = pedals.raw(action)
		calibration_high[action] = pedals.raw(action)
	focus_key = "calibration_start"
	build(page)

# One frame of the calibration: wait for both triggers to rest still, then for each to be
# pressed at least Profile.MIN_PEDAL_TRAVEL past its rest and let go.
func update_calibration(dt: float) -> void:
	for meter in pedal_meters: meter.queue_redraw()
	if pedals.guid=="" or pedals.controller()!=pedals.guid:
		if calibration_step!="" or pedals.guid!=pedals.controller(): build(page)
		return
	match calibration_step:
		"rest":
			var still := true
			for action: String in Pedals.ACTIONS:
				var reading := pedals.raw(action)
				calibration_low[action] = minf(calibration_low[action],reading)
				calibration_high[action] = maxf(calibration_high[action],reading)
				if calibration_high[action]-calibration_low[action]>CALIBRATION_STILL: still = false
			if still: calibration_time += dt
			else:
				calibration_time = 0.0
				for action: String in Pedals.ACTIONS:
					calibration_low[action] = pedals.raw(action)
					calibration_high[action] = pedals.raw(action)
			if calibration_time>=CALIBRATION_REST_TIME:
				for action: String in Pedals.ACTIONS:
					calibration_readings[action+"_rest"] = (calibration_low[action]+calibration_high[action])*0.5
					calibration_peak[action] = calibration_readings[action+"_rest"]
				calibration_step = "gas"
		"gas","brake":
			var action := calibration_step
			var reading := pedals.raw(action)
			var base: float = calibration_readings[action+"_rest"]
			calibration_peak[action] = maxf(calibration_peak[action],reading)
			if calibration_peak[action]-base>=Profile.MIN_PEDAL_TRAVEL and reading<=base+(calibration_peak[action]-base)*0.3:
				calibration_readings[action+"_full"] = calibration_peak[action]
				calibration_step = "brake" if action=="gas" else "done"
				if calibration_step=="done":
					focus_key = "calibration_save"
					build(page)
					return
	if is_instance_valid(calibration_status): calibration_status.text = calibration_text()

func calibration_text() -> String:
	match calibration_step:
		"rest": return "Keep both triggers released…"
		"gas","brake": return "Press the %s trigger all the way, then let go.   Pressed %d%% so far." % [pedal_name(calibration_step),roundi(calibration_peak[calibration_step]*100.0)]
		"done":
			var lines := []
			var notes := []
			for action: String in Pedals.ACTIONS:
				var low: float = calibration_readings[action+"_rest"]
				var high: float = calibration_readings[action+"_full"]
				lines.append("%s rests at %d%% and presses to %d%%." % [pedal_name(action).capitalize(),roundi(low*100.0),roundi(high*100.0)])
				if low>Pedals.WORN_REST: notes.append("The %s trigger does not return fully." % pedal_name(action))
				if high<0.9: notes.append("The %s trigger does not press fully." % pedal_name(action))
			if not notes.is_empty(): notes.append("The car measures from these readings; if they get worse, check the controller.")
			return "\n".join(lines+notes)
	if calibration_saved: return "Saved for this controller. The car measures its triggers from these readings."
	if pedals.calibrated: return "This controller is calibrated. The gold bar is the pedal as the car takes it."
	return "Release both triggers, then choose Start calibration. The grey bar is the trigger, the gold bar the pedal as the car takes it."

func save_calibration() -> void:
	pedals.save_calibration(calibration_readings)
	calibration_step = ""
	calibration_saved = true
	focus_key = "back"
	build(page)

func clear_calibration() -> void:
	pedals.clear_calibration()
	calibration_step = ""
	calibration_saved = false
	focus_key = "calibration_start"
	build(page)

# A pedal's live reading on the Calibrate pedals page: the trigger (grey), the pedal as the car
# takes it (gold), and where the trigger rests and reaches pressed fully (orange marks).
class PedalMeter extends Control:
	var pedals
	var action := "gas"

	func _draw() -> void:
		var font := get_theme_default_font()
		var trigger: float = pedals.raw(action)
		var car: float = pedals.value(action)
		draw_string(font,Vector2(0,14),"THROTTLE" if action=="gas" else "BRAKE",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#9aa5b1"))
		draw_string(font,Vector2(0,14),"trigger %d%%   ·   car %d%%" % [roundi(trigger*100.0),roundi(car*100.0)],HORIZONTAL_ALIGNMENT_RIGHT,size.x,13,Color("#fff2d2"))
		draw_rect(Rect2(0,20,size.x,12),Color("#05070ad0"))
		draw_rect(Rect2(0,20,size.x*trigger,12),Color("#9aa5b1"))
		draw_rect(Rect2(0,34,size.x,6),Color("#05070ad0"))
		draw_rect(Rect2(0,34,size.x*car,6),Color("#ffcb64"))
		if pedals.guid!="":
			for mark: float in [pedals.rest[action],pedals.full[action]]:
				draw_line(Vector2(size.x*mark,18),Vector2(size.x*mark,42),Color("#ff7a3c"),2.0)

func restore_controls() -> void:
	profile.keys = Profile.KEYS.duplicate()
	profile.pads = Profile.PADS.duplicate()
	profile.bind_controls()
	profile.save_driver()
	close_page()

func finish_capture() -> void:
	capture = ""
	capture_notice = ""
	show_help(get_viewport().gui_get_focus_owner())

func arm(group: String, action: String) -> void:
	device_group = group
	capture = action
	capture_notice = ""
	var item := find_row(group+":"+action)
	item.grab_focus()
	show_help(item)

# The choice row with focus, which Left and Right step.
func focused_choice() -> Button:
	var focused := column.get_viewport().gui_get_focus_owner()
	if focused is Button and focused.has_meta("step") and column.is_ancestor_of(focused): return focused
	return null

func scroll_report_input(event: InputEvent) -> bool:
	var direction := 0
	if event is InputEventKey and event.pressed:
		var key: Key = event.physical_keycode if event.physical_keycode!=0 else event.keycode
		if key==KEY_PAGEUP: direction = -1
		elif key==KEY_PAGEDOWN: direction = 1
	elif event is InputEventJoypadMotion and event.axis==JOY_AXIS_RIGHT_Y:
		var stick := int(signf(event.axis_value)) if absf(event.axis_value)>0.65 else 0
		if stick!=report_stick: direction = stick
		report_stick = stick
	if direction==0: return false
	scroll.scroll_vertical += direction*maxi(1,int(scroll.size.y)-32)
	return true

func picture_shortcut(event: InputEvent, results: bool) -> bool:
	if not event.is_pressed(): return false
	if event is InputEventKey:
		var key: Key = event.physical_keycode if event.physical_keycode!=0 else event.keycode
		return key==KEY_F12 and event.shift_pressed==results
	var pad_button := JOY_BUTTON_RIGHT_SHOULDER if results else JOY_BUTTON_Y
	return event is InputEventJoypadButton and event.button_index==pad_button

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if page in ["credits","licenses"] and event.is_pressed():
		var direction := 0
		if event is InputEventKey:
			if event.keycode==KEY_PAGEUP: direction = -1
			if event.keycode==KEY_PAGEDOWN: direction = 1
		elif event is InputEventJoypadButton:
			if event.button_index==JOY_BUTTON_LEFT_SHOULDER: direction = -1
			if event.button_index==JOY_BUTTON_RIGHT_SHOULDER: direction = 1
		if direction!=0:
			credits_text.scroll_vertical += direction*maxi(1,credits_text.get_visible_line_count()-1)
			get_viewport().set_input_as_handled()
			return
	if capture!="":
		get_viewport().set_input_as_handled()
		var code := -1
		if event is InputEventKey and event.pressed and not event.echo:
			var key: int = event.physical_keycode if event.physical_keycode!=0 else event.keycode
			if key==KEY_ESCAPE:
				finish_capture()
			elif device_group=="keys":
				code = key
		elif event is InputEventJoypadButton and event.pressed:
			if event.button_index==JOY_BUTTON_START: finish_capture()
			elif device_group=="pads": code = event.button_index
		elif device_group=="pads" and event is InputEventJoypadMotion and absf(event.axis_value)>0.70:
			code = 100+2*event.axis+int(event.axis_value>0)
		if code>=0:
			var bindings := profile.keys if device_group=="keys" else profile.pads
			var owner: Variant = bindings.find_key(code)
			if not profile.allowed(device_group,code):
				capture_notice = "That control is reserved."
			elif owner!=null and str(owner)!=capture:
				capture_notice = "That control already operates "+str(Profile.TITLES[owner]).to_lower()+"."
			else:
				bindings[capture] = code
				profile.bind_controls()
				profile.save_driver()
				find_row(device_group+":"+capture).text = profile.binding_name(device_group,capture)
				finish_capture()
				return
			show_help(get_viewport().gui_get_focus_owner())
	elif (event.is_action_pressed("ui_left",true) or event.is_action_pressed("ui_right",true)) and focused_choice()!=null:
		step_row(focused_choice(),-1 if event.is_action_pressed("ui_left",true) else 1)
		get_viewport().set_input_as_handled()
	elif page in SCROLLABLE_REPORTS and scroll_report_input(event):
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.echo:
		return
	elif page=="circuits" and ((event is InputEventKey and event.pressed and event.physical_keycode==KEY_J)
		or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_X)):
		open("circuit_jump","circuit_"+focused_circuit)
		get_viewport().set_input_as_handled()
	elif page=="circuits" and ((event is InputEventKey and event.pressed and event.physical_keycode==KEY_S)
		or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_Y)):
		open_circuit_stats()
		get_viewport().set_input_as_handled()
	elif page=="results" and (event.is_action_pressed("key_restart") or event.is_action_pressed("pad_restart")) and find_row("restart")!=null:
		requested.emit("restart")
		get_viewport().set_input_as_handled()
	elif results_button.visible and picture_shortcut(event,true):
		press_results_picture()
		get_viewport().set_input_as_handled()
	elif picture_button.visible and picture_shortcut(event,false):
		press_picture()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_START and (page in ["pause","pit_tyres"] or CONFIRMATIONS.has(page))):
		var focused := get_viewport().gui_get_focus_owner() as LineEdit
		if focused!=null and column.is_ancestor_of(focused) and focused.is_editing():
			if event is InputEventKey: return # LineEdit handles Escape and input composition.
			focused.unedit()
			show_help(focused)
		else:
			back()
		get_viewport().set_input_as_handled()

# A menu row: a faint slanted bar, like the logo's. Focus lays a racing-orange wash over it with
# a solid orange edge on the left; hover brightens it.
static var row_styles := {}
static func row_style(state: String) -> StyleBoxFlat:
	if row_styles.has(state): return row_styles[state]
	var style := StyleBoxFlat.new()
	style.bg_color = {"normal":ROW,"hover":ROW_LIT,"pressed":Color(ACCENT,0.75),"focus":Color(ACCENT,0.6)}[state]
	style.set_corner_radius_all(2)
	style.skew = Vector2(0.16,0)
	style.content_margin_left = 18
	style.content_margin_right = 15
	if state=="focus":
		style.border_width_left = 4
		style.border_color = ACCENT
	row_styles[state] = style
	return style

# The menu's width on the current page; the shade behind it follows.
func set_pane_width(width: int) -> void:
	pane.offset_right = width
	shade.body = width
	shade.offset_right = width+Shade.FADE
	shade.queue_redraw()

# A table in a card of its own, as the race display's panels are.
static func table_card() -> PanelContainer:
	var card := PanelContainer.new()
	var style := Display.make_card_style(Color("#0c1016e0"))
	style.set_border_width_all(0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel",style)
	return card

func build_circuit_picker() -> void:
	default_focus = "circuit_"+profile.circuit
	if focus_key.is_empty() or not Profile.CIRCUITS.has(focused_circuit): focused_circuit = profile.circuit
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",6)
	column.add_child(grid)
	strip = grid
	var circuits: Array[Button] = []
	for id: String in Profile.SEASON:
		var best: float = profile.best_laps.get(profile.record_key(id),0.0)
		var record := "Best  "+Profile.clock_time(best) if best>0 else "No lap set"
		if id==profile.circuit: record += "   ·   Selected"
		var item := button("%s\n%s" % [Profile.CIRCUITS[id],record],
			func(): requested.emit("circuit_"+id),"circuit_"+id,"J / X  Jump by name     ·     S / Y or right-click  Stats")
		item.custom_minimum_size.y = 44
		item.add_theme_font_size_override("font_size",15)
		item.add_theme_constant_override("line_spacing",-2)
		if id==profile.circuit:
			for colour in ["font_color","font_focus_color","font_hover_color"]: item.add_theme_color_override(colour,GOLD)
		item.focus_entered.connect(show_circuit.bind(id))
		item.mouse_entered.connect(item.grab_focus)
		item.gui_input.connect(circuit_row_input.bind(id))
		if item.has_focus(): focused_circuit = id
		circuits.append(item)
	strip = null
	for child in circuit_actions.get_children():
		circuit_actions.remove_child(child)
		child.queue_free()
	var jump := button("Jump by name   ›",open.bind("circuit_jump","circuit_jump"),"circuit_jump",
		"Find a circuit alphabetically and preview it in the calendar.",circuit_actions)
	var leave := button("Back",back,"back","Return to the previous menu.",circuit_actions)
	for item in [jump,leave]: item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show_circuit(focused_circuit)
	for i in range(circuits.size()):
		var item := circuits[i]
		var paired := i%2==0 and i+1<circuits.size()
		if i>=2: item.focus_neighbor_top = item.get_path_to(circuits[i-2])
		var below := i+2
		if below==circuits.size() and i%2==1: below -= 1 # Sepang can move down to unpaired Miami.
		item.focus_neighbor_bottom = item.get_path_to(circuits[below] if below<circuits.size() else jump)
		item.focus_neighbor_left = item.get_path_to(circuits[i-1] if i%2==1 else item)
		item.focus_neighbor_right = item.get_path_to(circuits[i+1] if paired else card_stats)
	jump.focus_neighbor_left = jump.get_path_to(jump)
	jump.focus_neighbor_right = jump.get_path_to(leave)
	leave.focus_neighbor_left = leave.get_path_to(jump)
	leave.focus_neighbor_right = leave.get_path_to(card_stats)
	card_stats.focus_neighbor_bottom = card_stats.get_path_to(jump)
	card_stats.focus_neighbor_right = card_stats.get_path_to(card_stats)

# A mouse crossing the second column to reach the card would change the preview.
func circuit_row_input(event: InputEvent, id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		focused_circuit = id
		open_circuit_stats()

func build_circuit_jump() -> void:
	var ids := Profile.SEASON.duplicate()
	ids.sort_custom(func(left: String,right: String) -> bool: return Profile.CIRCUITS[left]<Profile.CIRCUITS[right])
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",6)
	column.add_child(grid)
	strip = grid
	for id: String in ids:
		button(Profile.CIRCUITS[id],jump_to_circuit.bind(id),"jump_"+id,"Preview this circuit in the calendar.")
	strip = null
	button("Back",back,"back")

func jump_to_circuit(id: String) -> void:
	trail[-1].key = "circuit_"+id
	close_page()

# The card beside the circuit list, made the first time the list opens.
func show_circuit(id: String) -> void:
	focused_circuit = id
	if not is_instance_valid(circuit_card):
		circuit_card = PanelContainer.new()
		var style := Display.make_card_style(INK)
		style.set_corner_radius_all(12)
		style.content_margin_left = 26
		style.content_margin_right = 26
		style.content_margin_top = 18
		style.content_margin_bottom = 20
		circuit_card.add_theme_stylebox_override("panel",style)
		circuit_card.position = Vector2(WIDTH+40,120)
		circuit_card.custom_minimum_size = Vector2(1280-WIDTH-80,0)
		circuit_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation",6)
		circuit_card.add_child(stack)
		var kicker := Label.new()
		kicker.text = "CIRCUIT PREVIEW"
		kicker.add_theme_font_size_override("font_size",14)
		kicker.add_theme_font_override("font",spaced)
		kicker.add_theme_color_override("font_color",ACCENT)
		stack.add_child(kicker)
		card_name = Label.new()
		card_name.add_theme_font_size_override("font_size",32)
		card_name.add_theme_font_override("font",italic)
		card_name.add_theme_color_override("font_color",CREAM)
		stack.add_child(card_name)
		card_outline = CourseOutline.new()
		card_outline.custom_minimum_size = Vector2(0,300)
		card_outline.width = 4.5
		card_outline.selected = true
		stack.add_child(card_outline)
		card_best = Label.new()
		card_best.add_theme_font_size_override("font_size",20)
		card_best.add_theme_color_override("font_color",CREAM)
		stack.add_child(card_best)
		backdrop.add_child(circuit_card)
		card_stats = button(circuit_stats_caption,open_circuit_stats,"circuit_stats",
			"View the previewed circuit’s records and recent races.",stack)
	circuit_card.visible = page=="circuits"
	card_name.text = str(Profile.CIRCUITS.get(id,id))
	card_stats.text = circuit_stats_caption()
	card_outline.points = outlines.get(id,PackedVector2Array())
	card_outline.queue_redraw()
	var best: float = profile.best_laps.get(profile.record_key(id),0.0)
	var selection := "Selected" if id==profile.circuit else "Selected · "+str(Profile.CIRCUITS[profile.circuit])
	card_best.text = ("Best lap   "+Profile.clock_time(best) if best>0 else "No lap set yet")+"     /     "+selection
	var preview := find_row("circuit_"+id)
	if preview!=null:
		card_stats.focus_neighbor_left = card_stats.get_path_to(preview)
		for item: Button in circuit_actions.get_children(): item.focus_neighbor_top = item.get_path_to(preview)

func circuit_stats_caption() -> String:
	return "Stats for %s   ›" % Profile.CIRCUITS[focused_circuit]

func open_circuit_stats() -> void:
	reset_records_view()
	stats_circuit = focused_circuit
	circuit_results_page = 0
	open("circuit_stats","circuit_"+stats_circuit)

func open_selected_circuit_records() -> void:
	reset_records_view()
	stats_circuit = profile.circuit
	circuit_results_page = 0
	open("circuit_stats","circuit_records")

func draw_race_totals(totals: Dictionary) -> void:
	var stats := RaceStats.lifetime(totals)
	var scope := "LIFETIME RACES" if page=="driver" else "LIFETIME RACES AT THIS CIRCUIT"
	section("%s   ·   DRIVER OF THE DAY ×%d" % [scope,totals.get("driver_of_the_day",0)])
	text_row("%d recorded   ·   %d wins   ·   %d podiums   ·   %d DNF   ·   Best %s" % [
		stats.recorded,stats.wins,stats.podiums,stats.dnf,"P%d" % stats.best_finish if stats.best_finish>0 else "—"],17,CREAM)
	text_row("Win %s   ·   Podium %s   ·   DNF %s   ·   Finish %s" % [
		stat_value(stats.win_pct,"%.1f%%"),stat_value(stats.podium_pct,"%.1f%%"),
		stat_value(stats.dnf_pct,"%.1f%%"),stat_value(stats.finish_pct,"%.1f%%")],17,CREAM)

func draw_difficulty_totals() -> void:
	var counted := 0
	for skill in range(Profile.SKILL_NAMES.size()):
		var totals: Dictionary = profile.player_difficulty_totals.get(skill,{})
		if totals.is_empty() or totals.recorded==0: continue
		if counted==0: section("LIFETIME RACES BY DIFFICULTY")
		counted += totals.recorded
		text_row("%s  ·  %d recorded  ·  %d wins  ·  %d podiums  ·  %d DNF  ·  Best %s" % [
			Profile.SKILL_NAMES[skill],totals.recorded,totals.wins,totals.podiums,totals.dnf,
			"P%d" % totals.best_finish if totals.best_finish>0 else "—"],17,CREAM)
	var unknown: int = profile.player_race_totals.recorded-counted
	if counted>0 and unknown>0:
		text_row("%d earlier %s recorded without a difficulty." % [unknown,"race was" if unknown==1 else "races were"],15,MUTED)

func reset_records_view() -> void:
	records_skill = -1
	records_hybrid = -1
	records_wet = false

func open_lap_records() -> void:
	reset_records_view()
	open("lap_records","lap_records")

func shown_skill() -> int:
	return records_skill if records_skill>=0 else int(profile.options.rival_skill)

func shown_unit() -> String:
	return "hybrid" if (records_hybrid==1 if records_hybrid>=0 else bool(profile.options.hybrid)) else "standard"

func records_choices() -> void:
	choice("Difficulty",func(): return Profile.SKILL_NAMES[shown_skill()],func(direction: int) -> void:
		records_skill = posmod(shown_skill()+direction,Profile.SKILL_NAMES.size())
		redraw_records("records_skill")
	,"records_skill","Championship records are kept apart for each rival skill.")
	choice("Power unit",func(): return power_unit_name(shown_unit()),func(_direction: int) -> void:
		records_hybrid = 0 if shown_unit()=="hybrid" else 1
		redraw_records("records_unit")
	,"records_unit","The 2026 Hybrid and Standard cars have separate records.")

func redraw_records(key: String) -> void:
	focus_key = key
	show_page(page)

func trial_best(id: String) -> float:
	return profile.best_laps.get(id+(Profile.HYBRID_RECORDS if shown_unit()=="hybrid" else ""),0.0)

func record_holder(lap: Array, own: bool) -> String:
	return profile.shown_name() if own else Profile.Teams.driver(lap[1])

# One record set in the finished session, for the results.
func new_record_text(news: Dictionary) -> String:
	var title := "New championship best"
	if news.kind=="qualify": title = "New qualifying record" if news.track else "New qualifying best"
	elif news.track: title = "New track best"
	var text := "%s%s   ·   %s   ·   %s" % [title," in the wet" if news.wet else "",Profile.clock_time(news.lap[0]),record_holder(news.lap,news.own)]
	if news.previous>0: text += "   ·   %.3f s faster" % (news.previous-news.lap[0])
	return text

# The dry championship laps at the difficulty shown, or the wet ones where none is dry.
func circuit_records_summary(id: String) -> String:
	for on_wet: bool in [false,true]:
		var group := Profile.record_group(shown_unit(),shown_skill(),on_wet)
		var track := profile.track_record(id,group,"race")
		var you := profile.lap_record(id,group,"race","you")
		if track.lap.is_empty() and you.is_empty(): continue
		return "Championship   ·   %s, %s   ·   Your best %s   ·   Track best %s" % [Profile.SKILL_NAMES[shown_skill()],
			"wet" if on_wet else "dry",Profile.clock_time(you[0]) if not you.is_empty() else "—",
			Profile.clock_time(track.lap[0])+", "+record_holder(track.lap,track.own) if not track.lap.is_empty() else "—"]
	return "Championship   ·   %s   ·   No lap recorded" % Profile.SKILL_NAMES[shown_skill()]

# This circuit's championship laps at the chosen difficulty and power unit, dry then wet.
func draw_circuit_records() -> void:
	var id := stats_circuit if Profile.CIRCUITS.has(stats_circuit) else profile.circuit
	text_row(Profile.CIRCUITS[id],25,GOLD)
	records_choices()
	var lines := PackedStringArray(["Record\tRoad\tTime\tDriver\tTeam\tDate (UTC)\tRace laps"])
	for kind: String in Profile.RECORD_KINDS:
		for on_wet: bool in [false,true]:
			var group := Profile.record_group(shown_unit(),shown_skill(),on_wet)
			var track := profile.track_record(id,group,kind)
			var names := ["Your best lap","Track best","Fastest rival"] if kind=="race" else ["Your qualifying best","Qualifying record","Fastest rival in qualifying"]
			var entries := [[names[0],profile.lap_record(id,group,kind,"you"),true],[names[1],track.lap,track.own]]
			# When a rival holds the track best, it is the fastest rival's lap already.
			if track.own: entries.append([names[2],profile.lap_record(id,group,kind,"rival"),false])
			for entry: Array in entries:
				var lap: Array = entry[1]
				if lap.is_empty(): continue
				lines.append("%s\t%s\t%s\t%s\t%s\t%s\t%s" % [entry[0],"Wet" if on_wet else "Dry",Profile.clock_time(lap[0]),
					record_holder(lap,entry[2]),Profile.Teams.NAMES[int(lap[1])%Profile.Teams.NAMES.size()],
					Time.get_date_string_from_unix_time(int(lap[2])),str(lap[3]) if lap[3]>0 else "—"])
	if lines.size()==1:
		text_row("No championship laps recorded at this difficulty with this power unit.",17,CREAM)
	else:
		details = VBoxContainer.new()
		column.add_child(details)
		draw_report("\n".join(lines))
	button("Back",back,"back")

func draw_lap_records() -> void:
	records_choices()
	choice("Road",func(): return "Wet" if records_wet else "Dry",func(_direction: int) -> void:
		records_wet = not records_wet
		redraw_records("records_road")
	,"records_road","A lap is wet when the racing line needed rain tyres at its start and its end.")
	text_row("Championship laps at %s. Time Trial has no rivals and its bests are set in the dry." % Profile.SKILL_NAMES[shown_skill()],15,MUTED)
	var lines := PackedStringArray(["Circuit\tTime Trial\tYour best\tTrack best\tDriver\tQualifying record\tDriver"])
	var group := Profile.record_group(shown_unit(),shown_skill(),records_wet)
	for id: String in Profile.SEASON:
		var cells := PackedStringArray([Profile.CIRCUITS[id],"—" if records_wet else Profile.clock_time(trial_best(id))])
		var you := profile.lap_record(id,group,"race","you")
		cells.append(Profile.clock_time(you[0]) if not you.is_empty() else "—")
		for kind: String in Profile.RECORD_KINDS:
			var track := profile.track_record(id,group,kind)
			cells.append(Profile.clock_time(track.lap[0]) if not track.lap.is_empty() else "—")
			cells.append(record_holder(track.lap,track.own) if not track.lap.is_empty() else "—")
		lines.append("\t".join(cells))
	details = VBoxContainer.new()
	column.add_child(details)
	draw_report("\n".join(lines))
	button("Back",back,"back")

func stat_value(value: Variant, format: String) -> String:
	return format % value if value!=null else "—"

func open_recent_performance(circuit: String) -> void:
	performance_circuit = circuit
	performance_view = 0
	performance_page = 0
	open("recent_performance","recent_performance")

func draw_recent_performance() -> void:
	var stats := RaceStats.recent(profile.player_race_history,performance_circuit)
	text_row(Profile.CIRCUITS.get(performance_circuit,"All circuits"),25,GOLD)
	var retained := profile.player_race_history.size()
	var limit := Profile.PLAYER_RACE_HISTORY_LIMIT
	var scope := "%d of %d retained results match this circuit" % [stats.samples,retained]
	if performance_circuit.is_empty(): scope = "%d retained results" % retained
	text_row("%s   ·   Latest %d races kept across all circuits" % [scope,limit],15,MUTED)
	if stats.samples==0:
		text_row("No recent race results in this view.",17,CREAM)
		button("Back",back,"back")
		return
	text_row("Mean grid %s   ·   Mean finish %s   ·   Net positions gained %s" % [
		stat_value(stats.mean_grid,"P%.1f"),stat_value(stats.mean_finish,"P%.1f"),
		stat_value(stats.net_positions_gained,"%+d")],17,CREAM)
	text_row("%d classified   ·   Mean stops %s   ·   Total penalties %s" % [stats.classified,
		stat_value(stats.mean_stops,"%.1f"),stat_value(stats.total_penalty_seconds,"%.3f s")],17,CREAM)
	choice("View",func(): return PERFORMANCE_VIEWS[performance_view],step_performance_view,"performance_view")
	var lines := PackedStringArray()
	var entries: Array
	var groups: Dictionary
	if performance_view==0:
		lines.append("Date (UTC)\tCircuit\tGrid\tFinish\tGain\t")
		entries = stats.form
	else:
		lines.append("Group\tRaces\tWins\tPodiums\tDNF\tMean finish")
		groups = stats.breakdowns[PERFORMANCE_GROUPS[performance_view]]
		entries = groups.keys()
		entries.sort()
	var page_count := ceili(float(entries.size())/PERFORMANCE_ROWS_PER_PAGE)
	performance_page = clampi(performance_page,0,page_count-1)
	if page_count>1:
		choice("Page",func(): return "%d of %d" % [performance_page+1,page_count],
			step_performance_page.bind(page_count),"performance_page")
	var start := performance_page*PERFORMANCE_ROWS_PER_PAGE
	var races: Array[Dictionary] = []
	if performance_view==0:
		# Stats.form contains summaries only. Bind the matching saved races by ID.
		var by_id := {}
		for race in profile.player_race_history: by_id[race.id] = race
		for i in range(start,mini(start+PERFORMANCE_ROWS_PER_PAGE,entries.size())):
			races.append(by_id[entries[i].id])
	for i in range(start,mini(start+PERFORMANCE_ROWS_PER_PAGE,entries.size())):
		if performance_view==0:
			var row: Dictionary = entries[i]
			lines.append("%s\t%s\tP%d\t%s\t%s\t" % [Time.get_date_string_from_unix_time(int(row.timestamp)),
				Profile.CIRCUITS[row.circuit],row.grid_position,"DNF" if row.finish_position==null else "P%d" % row.finish_position,
				stat_value(row.positions_gained,"%+d")])
		else:
			var key: Variant = entries[i]
			var bucket: Dictionary = groups[key]
			lines.append("%s\t%d\t%d\t%d\t%d\t%s" % [performance_group_name(key),bucket.samples,
				bucket.wins,bucket.podiums,bucket.dnf,stat_value(bucket.mean_finish,"P%.1f")])
	details = VBoxContainer.new()
	column.add_child(details)
	draw_report("\n".join(lines),races)
	button("Back",back,"back")

func performance_group_name(key: Variant) -> String:
	match PERFORMANCE_GROUPS[performance_view]:
		"difficulty": return Profile.SKILL_NAMES[key]
		"team": return Profile.Teams.NAMES[key]
		"power_unit": return power_unit_name(key)
	return str(key)

func power_unit_name(unit: String) -> String:
	return "2026 Hybrid" if unit=="hybrid" else "Standard"

func step_performance_view(direction: int) -> void:
	performance_view = posmod(performance_view+direction,PERFORMANCE_VIEWS.size())
	performance_page = 0
	focus_key = "performance_view"
	show_page("recent_performance")

func step_performance_page(direction: int, page_count: int) -> void:
	performance_page = posmod(performance_page+direction,page_count)
	focus_key = "performance_page"
	show_page("recent_performance")

# Set by the race: adds the frames of the session under way to the records.
var gather_frames := func() -> void: pass
var frame_page := 0
var frame_record := {}

func step_frame_page(direction: int, page_count: int) -> void:
	frame_page = posmod(frame_page+direction,page_count)
	focus_key = "frame_page"
	build(page)

# Every recorded circuit and graphics level, the selected circuit first.
func draw_frame_rates() -> void:
	gather_frames.call()
	var records: Array[Dictionary] = []
	for record: Dictionary in profile.frame_records().values():
		if Profile.CIRCUITS.has(record.circuit) and record.detail>=0 and record.detail<Profile.DETAIL_NAMES.size() \
			and record.limit>=0 and record.limit<Profile.FRAME_NAMES.size(): records.append(record)
	if records.is_empty():
		text_row("Nothing recorded yet. Frame rates are recorded by themselves while you drive.",17,CREAM)
		button("Back",back,"back")
		return
	var order := Profile.CIRCUITS.keys()
	order.erase(profile.circuit)
	order.push_front(profile.circuit)
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.circuit!=b.circuit: return order.find(a.circuit)<order.find(b.circuit)
		if a.detail!=b.detail: return a.detail<b.detail
		return FrameStats.key(a)<FrameStats.key(b))
	text_row("Frames per second, higher is better. 90% and 99%: the rate that share of frames reach or beat. Lowest and highest are single frames.",15,MUTED)
	var page_count := ceili(float(records.size())/FRAME_ROWS_PER_PAGE)
	frame_page = clampi(frame_page,0,page_count-1)
	if page_count>1:
		choice("Page",func(): return "%d of %d" % [frame_page+1,page_count],step_frame_page.bind(page_count),"frame_page")
	var shown := records.slice(frame_page*FRAME_ROWS_PER_PAGE,(frame_page+1)*FRAME_ROWS_PER_PAGE)
	var lines := PackedStringArray(["Circuit\tGraphics\tAverage\t90%\t99%\tLowest\tHighest\tFrames\t"])
	for record: Dictionary in shown:
		lines.append("%s%s%s\t%s\t%s\t" % [Profile.CIRCUITS[record.circuit],CELL_BREAK,frame_conditions(record),
			Profile.DETAIL_NAMES[record.detail],"\t".join(frame_cells(FrameStats.figures(FrameStats.whole_lap(record))))])
	details = VBoxContainer.new()
	column.add_child(details)
	draw_report("\n".join(lines),shown)
	button("Back",back,"back")

func frame_conditions(record: Dictionary) -> String:
	return "%d×%d · %s · %d %s · %s, %s" % [record.size.x,record.size.y,"No limit" if record.limit==3 else Profile.FRAME_NAMES[record.limit],
		record.cars,"car" if record.cars==1 else "cars","night" if record.night else "day","wet" if record.wet else "dry"]

func frame_cells(row: Dictionary) -> PackedStringArray:
	var cells := PackedStringArray()
	for field: String in ["average","p90","p99","lowest","highest"]: cells.append("%d" % roundi(row[field]))
	cells.append(("%d*" if row.frames<FrameStats.ENOUGH_FRAMES else "%d") % row.frames)
	return cells

func open_frame_corners(record: Dictionary) -> void:
	frame_record = record
	open("frame_corners","frames_"+FrameStats.key(record))

func draw_frame_corners() -> void:
	if frame_record.is_empty():
		button("Back",back,"back")
		return
	text_row("%s   ·   %s" % [Profile.CIRCUITS[frame_record.circuit],Profile.DETAIL_NAMES[frame_record.detail]],25,GOLD)
	text_row("%s   ·   %s" % [frame_conditions(frame_record),frame_record.gpu],17,CREAM)
	text_row("Frames per second, higher is better. 90% and 99%: the rate that share of frames reach or beat. Lowest and highest are single frames. Slow: frames over 16.7 ms, too long for 60 FPS; lower is better.",15,MUTED)
	button("Back",back,"back")
	var head := "\tAverage\t90%\t99%\tLowest\tHighest\tFrames\tSlow"
	var lines := PackedStringArray(["Sector"+head,frame_line("Whole lap",FrameStats.figures(FrameStats.whole_lap(frame_record)))])
	for k in range(FrameStats.SECTORS):
		lines.append(frame_line("Sector %d" % (k+1),FrameStats.figures(frame_record.parts[frame_record.names.size()+k])))
	details = VBoxContainer.new()
	column.add_child(details)
	draw_report("\n".join(lines))
	section("CORNERS, SLOWEST 99% FIRST")
	var corners := FrameStats.slowest_corners(frame_record)
	var few := ""
	if not corners.is_empty() and corners.back()[1].frames<FrameStats.ENOUGH_FRAMES:
		few = " * Under %d frames: the 99%% figure is not reliable yet, so these come last." % FrameStats.ENOUGH_FRAMES
	text_row("Each corner includes the road after it, up to the next corner."+few,15,MUTED)
	lines = PackedStringArray(["Corner"+head])
	for row: Array in corners: lines.append(frame_line(row[0],row[1]))
	fill_report(column,"\n".join(lines))

func frame_line(title: String, row: Dictionary) -> String:
	if row.is_empty(): return title+"\t—".repeat(7)
	return "%s\t%s\t%.1f%%" % [title,"\t".join(frame_cells(row)),row.late*100.0]

func draw_circuit_stats() -> void:
	var id := stats_circuit if Profile.CIRCUITS.has(stats_circuit) else profile.circuit
	# The championship laps share the title's line, so a full page of results still fits at 720p.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation",18)
	column.add_child(top)
	text_row(Profile.CIRCUITS[id],25,GOLD,top).autowrap_mode = TextServer.AUTOWRAP_OFF
	var laps := text_row(circuit_records_summary(id),17,CREAM,top)
	laps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	laps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	laps.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var best := trial_best(id)
	text_row("Time Trial PB   ·   %s   ·   %s" % [power_unit_name(shown_unit()),Profile.clock_time(best) if best>0 else "No lap set"],18,CREAM)
	draw_race_totals(profile.player_circuit_totals.get(id,{}))
	side_by_side()
	button("Recent performance   ›",open_recent_performance.bind(id),"recent_performance")
	link("Championship lap records   ›","circuit_records","championship_records","Your best laps, the track best and qualifying records here at each difficulty.")
	strip = null
	var history := profile.player_race_history.filter(func(row: Dictionary) -> bool: return row.circuit==id)
	section("RECENT RESULTS")
	if history.is_empty():
		text_row("No recent race results for this circuit.",17,CREAM)
	else:
		var start := circuit_results_page*CIRCUIT_RESULTS_PER_PAGE
		var stop := mini(start+CIRCUIT_RESULTS_PER_PAGE,history.size())
		var races := history.slice(start,stop)
		var lines := PackedStringArray(["Date (UTC)\tMode\tResult\tField\tDifficulty\tConditions\t"])
		for row: Dictionary in races:
			var weather := "Wet" if row.wet_start else "Dry"
			if row.wet_start!=row.wet_end: weather += " → Wet" if row.wet_end else " → Dry"
			lines.append("%s\t%s\t%s\t%d\t%s\t%s\t" % [
				Time.get_date_string_from_unix_time(int(row.timestamp)),
				"Championship" if row.mode=="championship" else "Quick Race",
				"DNF" if row.finish_position==null else "P%d" % row.finish_position,row.field_size,
				Profile.SKILL_NAMES[row.difficulty],weather])
		details = VBoxContainer.new()
		column.add_child(details)
		draw_report("\n".join(lines),races)
		if history.size()>CIRCUIT_RESULTS_PER_PAGE:
			text_row("Results %d–%d of %d" % [start+1,stop,history.size()],15,MUTED)
			side_by_side()
			if start>0: button("Newer results",browse_circuit_results.bind(-1),"newer")
			if stop<history.size(): button("Older results",browse_circuit_results.bind(1),"older")
			strip = null
	button("Back",back,"back")

func browse_circuit_results(direction: int) -> void:
	circuit_results_page += direction
	var id := stats_circuit if Profile.CIRCUITS.has(stats_circuit) else profile.circuit
	var count := profile.player_race_history.filter(func(row: Dictionary) -> bool: return row.circuit==id).size()
	focus_key = "older" if direction>0 else "newer"
	if circuit_results_page==0: focus_key = "older"
	elif (circuit_results_page+1)*CIRCUIT_RESULTS_PER_PAGE>=count: focus_key = "newer"
	show_page("circuit_stats")

func open_lap_details(record: Dictionary) -> void:
	lap_detail_result = record
	open("lap_details","lap_details" if page=="results" else "race_"+record.id)

func draw_lap_details() -> void:
	var row := lap_detail_result
	if row.is_empty():
		button("Back",back,"back")
		return
	var stats := RaceStats.individual(row)
	var event := "Championship · Round %d" % row.round if row.mode=="championship" else "Quick Race"
	text_row("%s   ·   %s" % [Profile.CIRCUITS[row.circuit],event],21,GOLD)
	if row.get("driver_of_the_day",false): text_row("Driver of the Day",17,GOLD)
	var classification := grid_to_finish(row)
	if stats.positions_gained!=null: classification += "   ·   Positions gained %+d" % stats.positions_gained
	text_row("%s   ·   %d cars   ·   %d/%d laps" % [
		classification,row.field_size,row.completed_laps,row.scheduled_laps],19,CREAM)
	text_row("%s   ·   %s   ·   Weather setting %s   ·   Actual %s" % [Profile.Teams.NAMES[row.team],
		power_unit_name(row.power_unit),Profile.WEATHER_NAMES[row.weather],RaceStats.conditions(row)],17,CREAM)
	text_row("Started %s   ·   Recorded %s UTC" % [
		Time.get_datetime_string_from_unix_time(int(row.started_at),true),
		Time.get_datetime_string_from_unix_time(int(row.timestamp),true)],14,MUTED)
	var raw: Variant = row.raw_finish_seconds
	var corrected: Variant = raw+row.penalty_seconds if raw!=null else null
	text_row("Corrected %s   ·   Raw %s   ·   Penalty %.3f s   ·   Stops %d" % [
		lap_detail_time(corrected),lap_detail_time(raw),row.penalty_seconds,row.pit_stops],17,CREAM)
	var best := 0.0
	var sum := 0.0
	for i in range(row.completed_laps):
		var seconds: float = row.lap_times[i]
		sum += seconds
		if row.lap_valid[i] and (best==0.0 or seconds<best): best = seconds
	text_row("Best clean lap %s   ·   Mean completed lap %s" % [
		lap_detail_time(best),lap_detail_time(sum/row.completed_laps if row.completed_laps>0 else null)],17,CREAM)
	text_row("Clean-lap consistency (std. dev.) %s   ·   Clean laps %d" % [
		stat_value(stats.consistency_seconds,"%.3f s"),stats.clean_laps],17,CREAM)
	var sectors_best: Array = stats.best_sectors
	text_row("Best S1 %s   ·   S2 %s   ·   S3 %s   ·   Theoretical ideal lap %s" % [
		lap_detail_time(sectors_best[0]),lap_detail_time(sectors_best[1]),
		lap_detail_time(sectors_best[2]),lap_detail_time(stats.ideal_lap_seconds)],17,CREAM)
	if row.completed_laps==0: text_row("No laps completed.",17,MUTED)
	var splits: Array = row.get("lap_sectors",[])
	var stops: PackedInt32Array = row.get("pit_laps",PackedInt32Array())
	var partial: PackedFloat32Array = row.get("partial_sectors",PackedFloat32Array())
	var lines := PackedStringArray(["Lap\tTime\tStatus\tS1\tS2\tS3\tPit"])
	for i in range(row.completed_laps):
		var sectors := PackedFloat32Array() if splits.is_empty() else (splits[i] as PackedFloat32Array)
		lines.append(lap_detail_line(i+1,row.lap_times[i],"Clean" if row.lap_valid[i] else "Invalid",sectors,stops.has(i+1)))
	var next_lap: int = row.completed_laps+1
	if row.finish_position==null and next_lap<=row.scheduled_laps and (partial.count(0.0)<partial.size() or stops.has(next_lap)):
		lines.append(lap_detail_line(next_lap,null,"Incomplete",partial,stops.has(next_lap)))
	if lines.size()>1:
		details = VBoxContainer.new()
		column.add_child(details)
		draw_report("\n".join(lines))
	button("Back",back,"back")

func lap_detail_line(lap: int, seconds: Variant, status: String, splits: PackedFloat32Array, stop: bool) -> String:
	var cells := PackedStringArray([str(lap),lap_detail_time(seconds),status])
	for i in range(3):
		cells.append(lap_detail_time(splits[i]) if i<splits.size() else "—")
	cells.append("Stop" if stop else "—")
	return "\t".join(cells)

func lap_detail_time(seconds: Variant) -> String:
	return Profile.clock_time(seconds) if seconds!=null and seconds>0.0 else "—"

func grid_to_finish(row: Dictionary) -> String:
	var outcome := "P%d finish" % row.finish_position if row.finish_position!=null else "DNF"
	if row.finish_position==null:
		var special := {"abandoned":"left the round","interrupted":"race interrupted"}
		outcome += " · "+str(Timing.RETIRE_REASONS.get(row.retirement,special.get(row.retirement,row.retirement)))
	return "P%d grid → %s" % [row.grid_position,outcome]
