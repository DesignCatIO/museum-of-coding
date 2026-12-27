extends Control

const Calculator := preload("res://calculator.gd")
const Keycap := preload("res://keycap.gd")
const ROWS := [
	["MC", "MR", "MS", "M+", "M−", "ANG"],
	["sin", "cos", "tan", "asin", "acos", "atan"],
	["x²", "√x", "1/x", "x!", "xʸ", "eˣ"],
	["π", "7", "8", "9", "÷", "AC"],
	["e", "4", "5", "6", "×", "CE"],
	["ln", "1", "2", "3", "−", "⌫"],
	["log", "±", "0", ".", "+", "="]
]
const HINTS := {
	"MC": "Clear memory", "MR": "Recall memory", "MS": "Store in memory",
	"M+": "Add to memory", "M−": "Subtract from memory", "ANG": "Switch degrees / radians (D)",
	"sin": "Sine", "cos": "Cosine", "tan": "Tangent",
	"asin": "Inverse sine", "acos": "Inverse cosine", "atan": "Inverse tangent",
	"x²": "Square", "√x": "Square root", "1/x": "Reciprocal", "x!": "Factorial (!)",
	"xʸ": "Raise to a power (^)", "eˣ": "Natural exponential",
	"π": "Pi", "e": "Euler’s number", "ln": "Natural logarithm", "log": "Base 10 logarithm",
	"AC": "All clear (Esc)", "CE": "Clear entry (Delete)", "⌫": "Backspace",
	"±": "Change sign (F9)", "=": "Equals (Enter)"
}
const SHORTCUTS := {
	KEY_ENTER: "=", KEY_KP_ENTER: "=", KEY_EQUAL: "=", KEY_BACKSPACE: "⌫",
	KEY_DELETE: "CE", KEY_ESCAPE: "AC", KEY_F9: "±", KEY_D: "ANG",
	KEY_KP_ADD: "+", KEY_KP_SUBTRACT: "−", KEY_KP_MULTIPLY: "×", KEY_KP_DIVIDE: "÷",
	KEY_KP_PERIOD: ".", KEY_PERIOD: ".", KEY_COMMA: ".", KEY_MINUS: "−", KEY_SLASH: "÷",
	KEY_PLUS: "+", KEY_ASTERISK: "×", KEY_ASCIICIRCUM: "xʸ", KEY_EXCLAM: "x!"
}
const SHIFTED := {"+": "+", "*": "×", "^": "xʸ", "!": "x!"}

var model := Calculator.new()
var keys: Dictionary[String, Keycap] = {}
var actions: Dictionary[String, String] = {}
var held := {}
@onready var matrix := $Panel/Matrix


func _ready() -> void:
	get_window().min_size = Vector2i(426, 568)
	for row in ROWS.size():
		var grid: GridContainer = $Panel/Memory if row == 0 else $Panel/Keypad
		for legend in ROWS[row]:
			var cap := Keycap.new(legend, HINTS.get(legend, ""), row)
			grid.add_child(cap)
			keys[legend] = cap
			cap.pressed.connect(activate.bind(legend))
	for row in ROWS.size():
		for col in 6:
			var cap := keys[ROWS[row][col]]
			for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var step: Vector2i = [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN][side]
				var target: String = ROWS[clampi(row + step.y, 0, 6)][clampi(col + step.x, 0, 5)]
				cap.set_focus_neighbor(side, cap.get_path_to(keys[target]))
	for code in SHORTCUTS:
		_bind(code, SHORTCUTS[code])
	for i in 10:
		_bind(KEY_0 + i, str(i))
		_bind(KEY_KP_0 + i, str(i))
	matrix.refresh(model)
	keys["0"].grab_focus.call_deferred()


func _bind(code: int, legend: String) -> void:
	var action := "pulse_" + str(code)
	var event := InputEventKey.new()
	event.keycode = code
	InputMap.add_action(action)
	InputMap.action_add_event(action, event)
	actions[action] = legend


func activate(legend: String) -> void:
	model.press(legend)
	matrix.refresh(model)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var code: int = event.keycode
	if not event.pressed:
		if held.has(code):
			keys[held[code]].release()
			held.erase(code)
			get_viewport().set_input_as_handled()
		return
	if event.ctrl_pressed and code == KEY_Q:
		get_viewport().set_input_as_handled()
		get_tree().quit()
		return
	if event.ctrl_pressed or event.meta_pressed or event.alt_pressed:
		return
	var legend: String = SHIFTED.get(String.chr(event.unicode), "") if event.unicode else ""
	if not legend:
		for action in actions:
			if event.is_action(action):
				legend = actions[action]
				break
	if not legend:
		return
	# Consume Enter before BaseButton can also deliver ui_accept.
	get_viewport().set_input_as_handled()
	if event.echo and legend != "⌫":
		return
	held[code] = legend
	keys[legend].depress()
	activate(legend)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("272638"))
	var gold := Color("ffbe61")
	draw_polyline(PackedVector2Array([Vector2(17, 23), Vector2(24, 23), Vector2(29, 13),
			Vector2(36, 32), Vector2(41, 23), Vector2(48, 23)]), gold, 3, true)
	draw_string(ThemeDB.fallback_font, Vector2(58, 30), "PULSE  42", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 20, Color("fff5e5"))
	draw_string(ThemeDB.fallback_font, Vector2(174, 29), "SCIENTIFIC", HORIZONTAL_ALIGNMENT_LEFT,
			-1, 13, Color("c1b8db"))
	for i in 9:
		var right := size.x - 18 - 10 * i
		draw_line(Vector2(right, 15), Vector2(right - 7, 31), gold if i < 3 else Color("131221"), 5, true)
