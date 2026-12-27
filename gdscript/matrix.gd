extends Control

# Seven rows of five lamps per glyph, high bit at the left.
const GLYPHS := {
	"0": [14, 17, 19, 21, 25, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 2, 4, 8, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 16, 30, 1, 1, 30],
	"6": [14, 16, 16, 30, 17, 17, 14],
	"7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
	"E": [31, 16, 16, 30, 16, 16, 31],
	"-": [0, 0, 0, 31, 0, 0, 0],
	".": [0, 0, 0, 0, 0, 12, 12]
}
const MINT := Color("79ffcb")
const AMBER := Color("ffc56c")
const DIM := Color("74918d")

var readout: String
var operation: String
var warning: String
var degrees: bool
var stored: bool
var _frame := StyleBoxFlat.new()


func _ready() -> void:
	_frame.bg_color = Color("0b201f")
	_frame.border_color = Color("0a1017")
	_frame.set_border_width_all(5)
	_frame.set_corner_radius_all(12)


func refresh(model) -> void:
	readout = model.display()
	operation = ""
	if model.pending:
		operation = model.format_number(model.left) + "  " + model.pending.replace("xʸ", "^")
	warning = model.error
	degrees = model.degrees
	stored = model.memory != 0.0
	accessibility_name = " ".join([operation, readout, warning])
	queue_redraw()


func _lamp(x: int, title: String, on: bool) -> void:
	var color := MINT if on else DIM
	draw_circle(Vector2(x, 22), 4, color if on else DIM.darkened(0.6))
	draw_string(ThemeDB.fallback_font, Vector2(x + 10, 27), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


func pitch() -> int:
	return maxi(2, floori(minf((size.x - 28) / (6 * maxi(9, readout.length())), (size.y - 62) / 7)))


func _draw() -> void:
	draw_style_box(_frame, Rect2(Vector2.ZERO, size))
	_lamp(20, "DEG", degrees)
	_lamp(81, "RAD", not degrees)
	_lamp(142, "M", stored)
	draw_string(ThemeDB.fallback_font, Vector2(170, 27), operation,
			HORIZONTAL_ALIGNMENT_RIGHT, size.x - 186, 15, AMBER)
	var unit := pitch()
	var slots := floori((size.x - 28) / (unit * 6))
	var start := Vector2(size.x - 12 - slots * 6 * unit, floorf((size.y - 7 * unit) / 2) + 3)
	var padded := readout.lpad(slots)
	for i in slots:
		var glyph: Array = GLYPHS.get(padded[i], [])
		for y in 7:
			for x in 5:
				var lit: bool = not glyph.is_empty() and (glyph[y] & (16 >> x)) != 0
				var point := start + Vector2(i * 6 + x, y) * unit
				draw_rect(Rect2(point, Vector2.ONE * (unit - 1)), MINT if lit else Color("12312d"))
	if warning:
		draw_string(ThemeDB.fallback_font, Vector2(15, size.y - 11), warning + "    /    CE to correct",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ff957f"))
