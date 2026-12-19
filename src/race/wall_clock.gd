extends CanvasLayer
# The time of day on the computer, in a small tab hanging from the top-right edge, over the
# race and the menus alike. It reads the time once a second and redraws only when the minute
# changes.

const Display := preload("res://src/race/race_display.gd")
# Over the menu (layer 4), under the circuit loading screen (layer 10).
const LAYER := 5
# Right edge matches the HUD cards (x 1256); the tab ends 2 px above them (y 22).
const RECT := Rect2(1190,0,66,20)

var enabled := true:
	set(value):
		enabled = value
		_show()
# Set while a picture is taken, so saved pictures carry no clock.
var picture_hold := false:
	set(value):
		picture_hold = value
		_show()
var tab := Panel.new()
var time_label := Label.new()
var wait := 0.0

func _init() -> void:
	layer = LAYER
	# The menus pause the tree; the clock keeps going.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hide_in_pictures")
	# Opaque, with no shadow or border: the still behind the pause menu holds the tab as it
	# was, and the live tab covers it exactly even after the minute changes.
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Display.INK,1.0)
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	tab.add_theme_stylebox_override("panel",style)
	tab.position = RECT.position
	tab.size = RECT.size
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tab)
	time_label.size = RECT.size
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size",14)
	time_label.add_theme_color_override("font_color",Display.CREAM)
	time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.add_child(time_label)
	refresh()

func _process(delta: float) -> void:
	if not visible: return
	wait -= delta
	if wait>0.0: return
	wait = 1.0
	refresh()

func refresh() -> void:
	var now := Time.get_time_dict_from_system()
	var text := "%02d:%02d" % [int(now.hour),int(now.minute)]
	if time_label.text!=text: time_label.text = text

func _show() -> void:
	visible = enabled and not picture_hold
	if visible:
		wait = 1.0
		refresh()
