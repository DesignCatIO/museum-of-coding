extends SceneTree

var console
var checks := 0
var failures := 0


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func _initialize() -> void:
	console = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(console)
	run.call_deferred()


func tap(code: Key, character := "") -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.unicode = character.unicode_at(0) if character else 0
		event.pressed = down
		root.push_input(event)


func click(legend: String) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = console.keys[legend].get_global_rect().get_center()
		root.push_input(event)


func geometry() -> void:
	var bounds := Rect2(Vector2.ZERO, root.size)
	var panel: Rect2 = console.matrix.get_global_rect()
	check(bounds.encloses(panel), "Display in bounds")
	var font := ThemeDB.fallback_font
	var occupied := [panel]
	for legend in console.keys:
		var cap = console.keys[legend]
		var box: Rect2 = cap.get_global_rect()
		check(bounds.encloses(box) and cap.is_visible_in_tree(), "Visible " + legend)
		var text := font.get_string_size(cap.legend, HORIZONTAL_ALIGNMENT_LEFT, -1, cap.font_size)
		check(text.x <= box.size.x - 6 and text.y <= box.size.y - 11, "Fits " + legend)
		for ch in cap.legend:
			check(font.has_char(ch.unicode_at(0)), "Missing glyph " + ch)
		for previous in occupied:
			check(not previous.intersects(box), "Overlap at " + legend)
		occupied.append(box)
	var readout: String = console.matrix.readout
	check(console.matrix.pitch() * 6 * readout.length() <= panel.size.x - 28, "Readout fits")
	check(console.matrix.pitch() >= 3, "Dot pitch")


func run() -> void:
	await process_frame
	await process_frame
	check(console.keys.size() == 42, "Full keyboard")
	check(root.gui_get_focus_owner() == console.keys["0"], "Initial focus")
	geometry()
	# No frame passes between these taps.
	click("1")
	click("2")
	click("3")
	check(console.matrix.readout == "123" and console.keys["1"].travel > 0, "Rapid presses")
	tap(KEY_BACKSPACE)
	click("x²")
	check(console.matrix.readout == "144", "Square 12")
	for i in 5:
		tap(KEY_RIGHT)
	tap(KEY_DOWN)
	check(root.gui_get_focus_owner() == console.keys["AC"], "Arrow navigation")
	var confirmations := [0]
	console.keys["AC"].pressed.connect(func(): confirmations[0] += 1)
	tap(KEY_SPACE)
	check(console.matrix.readout == "0" and confirmations[0] == 1, "Single Space confirmation")
	tap(KEY_4)
	tap(KEY_KP_DIVIDE)
	check(console.matrix.operation == "4  ÷", "Pending operation")
	tap(KEY_KP_0)
	tap(KEY_ENTER)
	check(console.matrix.warning == "Division by zero", "Division error")
	tap(KEY_DELETE)
	tap(KEY_KP_2)
	tap(KEY_KP_ENTER)
	check(console.matrix.readout == "2" and confirmations[0] == 1, "Keypad recovery and Enter")
	tap(KEY_EQUAL, "+")
	tap(KEY_3)
	tap(KEY_8, "*")
	tap(KEY_4)
	tap(KEY_ENTER)
	check(console.matrix.readout == "20", "Shifted keys and immediate execution")
	tap(KEY_ESCAPE)
	click("ANG")
	check(not console.matrix.degrees, "RAD lamp")
	click("π")
	click("cos")
	check(console.matrix.readout == "-1", "Cosine in radians")
	tap(KEY_D)
	check(console.matrix.degrees, "DEG lamp")
	click("MS")
	check(console.matrix.stored, "Memory lamp")
	for i in 12:
		tap(KEY_0 + (i+1) % 10)
	tap(KEY_F9)
	click("eˣ")
	check(console.matrix.warning == "Underflow", "Underflow diagnostic")
	click("CE")
	click("π")
	click("±")
	click("÷")
	click("1")
	for i in 13:
		click("0")
	tap(KEY_ENTER)
	check(console.matrix.readout == "-3.14159265359E-13", "Long scientific result")
	var focused := root.gui_get_focus_owner()
	for dimensions in [root.min_size, Vector2i(684, 750)]:
		root.size = dimensions
		for i in 5:
			await process_frame
		check(root.size == dimensions, "Requested size " + str(dimensions))
		check(root.gui_get_focus_owner() == focused and focused.has_focus(), "Resize preserves focus")
		geometry()
	print("Keyboard and layout: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
