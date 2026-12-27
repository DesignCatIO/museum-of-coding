extends BaseButton

const WELL := Color("121121")
const FOCUS := Color("9affef")

var legend: String
var ink := Color("fbf3ee")
var surface := Color("48455f")
var font_size := 18
var travel := 0.0:
	set(distance):
		travel = distance
		queue_redraw()

var _motion: Tween
var _well := StyleBoxFlat.new()
var _cap := StyleBoxFlat.new()


func _init(text: String, hint: String, row: int) -> void:
	legend = {"xʸ": "x^y", "eˣ": "exp", "⌫": "BKSP"}.get(text, text)
	tooltip_text = hint
	accessibility_name = hint if hint else legend
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(54, 43 if row == 0 else 49)
	if row == 0:
		surface = Color("353448")
		ink = Color("ffd387") if legend == "ANG" else Color("c7baf7")
		font_size = 16
	elif legend in ["AC", "CE", "BKSP"]:
		surface = Color("c24863")
		if legend == "BKSP":
			font_size = 14
	elif legend in ["÷", "×", "−", "+", "="]:
		surface = Color("71f2cb") if legend == "=" else Color("ffbf64")
		ink = WELL
		font_size = 25
	elif legend.is_valid_int() or legend in [".", "±"]:
		surface = Color("f1eae0")
		ink = WELL
		font_size = 24
	elif legend.begins_with("a"):
		ink = Color("9affef")
	_well.bg_color = WELL
	_well.set_corner_radius_all(10)
	_cap.set_corner_radius_all(7)
	_cap.border_width_top = 2
	_cap.border_color = Color(1, 1, 1, 0.23)
	button_down.connect(depress)
	button_up.connect(release)


func depress() -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween()
	_motion.tween_property(self, "travel", 4.0, 0.045)


func release() -> void:
	if _motion:
		_motion.kill()
	# Even an instantaneous tap gets a visible return stroke.
	travel = 4.0
	_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(self, "travel", 0.0, 0.12)


func _draw() -> void:
	_well.bg_color = FOCUS if has_focus() else WELL
	draw_style_box(_well, Rect2(Vector2.ZERO, size))
	var cap := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	_cap.bg_color = surface.darkened(0.45)
	draw_style_box(_cap, cap)
	cap.position.y += roundf(travel)
	cap.size.y -= 5
	_cap.bg_color = surface.lightened(0.14) if is_hovered() else surface
	draw_style_box(_cap, cap)
	var font := ThemeDB.fallback_font
	var origin := cap.position
	origin.y += roundf((cap.size.y - font.get_height(font_size)) / 2 + font.get_ascent(font_size))
	draw_string(font, origin, legend, HORIZONTAL_ALIGNMENT_CENTER, cap.size.x, font_size, ink)
