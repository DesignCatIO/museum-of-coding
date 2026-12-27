extends RefCounted

const DIGIT_LIMIT := 14
const E := 2.718281828459045
const OPERATORS := ["+", "−", "×", "÷", "xʸ"]

var degrees := true
var memory := 0.0
var value := 0.0
var pending := ""
var left := 0.0
var error := ""

# An empty entry means the next digit replaces the displayed value.
var _entry := ""
var _waiting := false


func display() -> String:
	return _entry if _entry else format_number(value)


static func format_number(number: float) -> String:
	if number == 0.0:
		return "0"
	# Normalize before fixed-point formatting, including very small exponents.
	var magnitude := absf(number)
	var exponent := 0
	while magnitude >= 10.0:
		magnitude /= 10.0
		exponent += 1
	while magnitude < 1.0:
		magnitude *= 10.0
		exponent -= 1
	var digits := ("%.11f" % magnitude).replace(".", "")
	if digits.length() > 12:
		exponent += 1
		digits = "1"
	digits = digits.rstrip("0")
	var sign_text := "-" if number < 0 else ""
	if exponent < -4 or exponent >= 12:
		if digits.length() > 1:
			digits = digits.insert(1, ".")
		return sign_text + digits + "E" + str(exponent)
	if exponent < 0:
		return sign_text + "0." + "0".repeat(-1 - exponent) + digits
	if digits.length() > exponent + 1:
		return sign_text + digits.insert(exponent + 1, ".")
	return sign_text + digits + "0".repeat(exponent + 1 - digits.length())


func press(key: String) -> void:
	match key:
		"ANG":
			degrees = not degrees
			return
		"MC":
			memory = 0.0
			return
		"AC", "CE":
			if key == "AC":
				left = 0.0
				pending = ""
			error = ""
			_set_value(0.0)
			return
		"π", "e", "MR":
			error = ""
			_set_value({"π": PI, "e": E, "MR": memory}[key])
			return
		"⌫":
			error = ""
			if _entry:
				_entry = _entry.left(-1)
				if _entry in ["", "-"]:
					_entry = "0"
				value = _entry.to_float()
			else:
				_set_value(0.0)
			return
	if key == "." or (key.length() == 1 and key.is_valid_int()):
		_append(key)
		return
	if error:
		return
	if key in OPERATORS or key == "=":
		_binary(key)
	elif key == "±":
		if _entry:
			_entry = _entry.substr(1) if _entry.begins_with("-") else "-" + _entry
			value = _entry.to_float()
		else:
			_set_value(-value)
	elif key in ["MS", "M+", "M−"]:
		var candidate := value
		if key != "MS":
			candidate = memory + (value if key == "M+" else -value)
		if _valid(candidate):
			memory = candidate
			_entry = ""
	else:
		_set_value(_unary(key))


func _append(key: String) -> void:
	if error or _entry.is_empty():
		_entry = "0"
		error = ""
	_waiting = false
	if key == ".":
		if not _entry.contains("."):
			_entry += "."
	elif _entry in ["0", "-0"]:
		_entry = _entry.left(-1) + key
	elif _entry.replace(".", "").trim_prefix("-").length() < DIGIT_LIMIT:
		_entry += key
	else:
		error = "14 digit limit"
		return
	value = _entry.to_float()


func _valid(candidate: float) -> bool:
	if not is_finite(candidate) or absf(candidate) > 1e300:
		error = "Overflow"
	elif candidate != 0.0 and absf(candidate) < 1e-300:
		error = "Underflow"
	return error.is_empty()


func _set_value(candidate: float) -> void:
	if not error and _valid(candidate):
		value = 0.0 if candidate == 0.0 else candidate
		_entry = ""
		_waiting = false


func _binary(key: String) -> void:
	if _waiting:
		if key != "=":
			pending = key
		return
	var result := value
	match pending:
		"+": result = left + value
		"−": result = left - value
		"×": result = left * value
		"÷":
			if value == 0:
				error = "Division by zero"
				return
			result = left / value
		"xʸ":
			if (left < 0 and value != floor(value)) or (left == 0 and value <= 0):
				error = "Invalid power"
				return
			result = pow(left, value)
	if pending in ["×", "÷", "xʸ"] and left != 0 and value != 0 and result == 0:
		error = "Underflow"
		return
	_set_value(result)
	if not error:
		left = value
		pending = "" if key == "=" else key
		_waiting = not pending.is_empty()


func _unary(key: String) -> float:
	match key:
		"x²":
			if value != 0 and value * value == 0:
				error = "Underflow"
			return value * value
		"√x":
			if value >= 0:
				return sqrt(value)
			error = "Need x >= 0"
		"1/x":
			if value != 0:
				return 1.0 / value
			error = "Division by zero"
		"x!":
			if value < 0 or value != floor(value):
				error = "Need integer >= 0"
			elif value > 166:
				error = "Overflow"
			else:
				var product := 1.0
				for i in range(2, int(value) + 1):
					product *= i
				return product
		"ln", "log":
			if value > 0:
				return log(value) if key == "ln" else log(value) / log(10.0)
			error = "Need x > 0"
		"eˣ":
			if exp(value) == 0:
				error = "Underflow"
			return exp(value)
		"sin", "cos", "tan":
			if absf(value) > 1e9:
				error = "Angle too large"
				return value
			# Preserve exact zeros on the axes. Large multiples of PI can
			# accumulate a few units of floating-point error before division.
			var quarters := value / (90.0 if degrees else PI / 2.0)
			var nearest := roundi(quarters)
			if absf(quarters - nearest) <= absf(quarters) * 5e-16:
				if key == "sin":
					return [0.0, 1.0, 0.0, -1.0][posmod(nearest, 4)]
				if key == "cos":
					return [1.0, 0.0, -1.0, 0.0][posmod(nearest, 4)]
				if nearest % 2:
					error = "Undefined tan"
				return 0.0
			var angle := deg_to_rad(fmod(value, 360.0)) if degrees else value
			if key == "sin":
				return sin(angle)
			if key == "cos":
				return cos(angle)
			if absf(cos(angle)) < 1e-12:
				error = "Undefined tan"
				return value
			return tan(angle)
		"asin", "acos", "atan":
			if key != "atan" and absf(value) > 1.0:
				error = "Need |x| <= 1"
				return value
			var angle := atan(value)
			if key == "asin":
				angle = asin(value)
			elif key == "acos":
				angle = acos(value)
			return rad_to_deg(angle) if degrees else angle
		_:
			error = "Unknown key"
	return value
