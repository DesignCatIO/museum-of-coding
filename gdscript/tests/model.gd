extends SceneTree

const Calculator := preload("res://calculator.gd")
var checks := 0
var failures := 0


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)


func play(keys: String, machine := Calculator.new()) -> Calculator:
	for key in keys.split(" "):
		machine.press(key)
	return machine


func expect(keys: String, expected: float) -> void:
	var machine := play(keys)
	check(machine.error.is_empty() and absf(machine.value - expected) <= 1e-12 * maxf(1, absf(expected)),
			"%s gave %s (%s), wanted %s" % [keys, machine.display(), machine.error, expected])


func _initialize() -> void:
	expect("2 + 3 × 4 =", 20)
	expect("2 xʸ 3 =", 8)
	expect("1 . 2 . 3", 1.23)
	expect("0 . 5 ±", -0.5)
	expect("8 − 6 CE 2 =", 6)
	expect("1 2 ⌫ 0", 10)
	expect("1 + 2 AC 3 =", 3)
	expect("7 + ÷ 2 =", 3.5)
	expect("7 + = 2 = =", 9)
	expect("7 + 2 = + 3 =", 12)
	expect("7 + 2 = 3", 3)
	expect("3 + 1 2 x² =", 147)
	expect("9 √x", 3)
	expect("3 1/x × 3 =", 1)
	expect("3 0 sin", 0.5)
	expect("ANG π cos", -1)
	expect("9 0 ± sin", -1)
	check(play("ANG π sin").display() == "0", "Exact sine at pi")
	check(play("2 7 0 cos").display() == "0", "Exact cosine at 270 degrees")
	check(play("ANG π ÷ 2 × 9 9 9 9 9 9 9 = tan").error == "Undefined tan", "Large odd quarter-turn")
	expect(". 5 asin", 30)
	expect("ANG . 5 asin", PI / 6)
	expect("0 acos", 90)
	expect("1 atan", 45)
	expect("4 5 tan", 1)
	expect("1 0 0 0 log", 3)
	expect("e ln", 1)
	expect("1 eˣ", Calculator.E)
	expect("0 x!", 1)
	expect("5 x!", 120)
	expect("9 MS AC 2 M− 3 M+ MR", 10)
	expect("9 MS MC MR", 0)
	var stored := play("1 0 xʸ 3 0 0 = MS M+")
	check(stored.error == "Overflow" and stored.memory == stored.value, "Memory overflow")
	var full := play("1 2 3 4 5 6 7 8 9 0 1 2 3 4 5")
	check(full.error == "14 digit limit" and full.display() == "12345678901234", "Input bound")
	play("⌫ 5", full)
	check(full.error.is_empty() and full.display() == "12345678901235", "Edit after input limit")
	expect("1 ÷ 3 = × 3 = − 1 =", 0)
	check(play("1 2 x²").display() == "144", "Square 12")
	check(play("2 ± + 2 =").display() == "0", "Zero sign")
	check(play("1 ÷ 3 =").display() == "0.333333333333", "Display precision")
	check(play("1 0 xʸ 3 0 0 =").display() == "1E300", "Large result")
	check(play("1 0 xʸ 3 0 0 ± =").display() == "1E-300", "Tiny result")
	check(play("1 6 6 x!").display().ends_with("E297"), "Factorial boundary")
	check(Calculator.format_number(9.9999999999999) == "10", "Round across decade")
	for keys in ["2 ± √x", "0 log", "2 ± ln", "2 asin", "2 ± acos", "1 ± x!",
			"1 . 5 x!", "1 6 7 x!", "0 1/x", "9 0 tan", "2 7 0 ± tan",
			"ANG π ÷ 2 = tan", "8 0 0 eˣ", "8 0 0 ± eˣ", "1 0 xʸ 2 0 0 = x²"]:
		var machine := play(keys.left(keys.rfind(" ")))
		var saved := machine.value
		machine.press(keys.get_slice(" ", keys.get_slice_count(" ") - 1))
		check(not machine.error.is_empty() and machine.value == saved, keys + " should retain input")
		play("4 √x", machine)
		check(machine.error.is_empty() and machine.value == 2, keys + " recovery")
	for keys in ["4 ÷ 0", "2 ± xʸ . 5", "0 xʸ 0", "1 0 xʸ 4 0 0", "1 0 xʸ 4 0 0 ±"]:
		var machine := play(keys)
		var saved := machine.value
		var left := machine.left
		var op := machine.pending
		machine.press("=")
		check(not machine.error.is_empty() and machine.left == left and machine.value == saved
				and machine.pending == op, keys + " should preserve operands")
		play("CE 2 =", machine)
		check(machine.error.is_empty() and machine.value == (left / 2 if op == "÷" else left * left),
				keys + " recovery")
	print("Calculator: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
