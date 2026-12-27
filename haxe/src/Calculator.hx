class Calculator {
    public var value(default, null):Float = 0;
    public var pending(default, null) = "";
    public var degrees(default, null) = true;
    public var inverse(default, null) = false;
    public var error(default, null) = "";

    var left:Float = 0;
    var waiting = false;
    var entry = "";

    public function new() {}

    public function display():String {
        return entry == "" ? format(value) : entry;
    }

    public function context():String {
        return pending == "" ? "" : format(left) + " " + pending;
    }

    // The readout has nine significant places. Never parse it back into the register.
    public static function format(number:Float):String {
        if (number == 0) return "0";
        var magnitude = Math.abs(number);
        var exponent = Math.floor(Math.log(magnitude) / Math.log(10));
        var rounded = Math.round(magnitude / Math.pow(10, exponent) * 1e8);
        if (rounded >= 1000000000) {
            rounded = 100000000;
            exponent++;
        }
        var digits = Std.string(rounded);
        var scientific = exponent < -4 || exponent > 8;
        var split = scientific ? 1 : exponent + 1;
        var text = split <= 0 ? "0." + StringTools.lpad(digits, "0", digits.length - split)
            : digits.substr(0, split) + "." + digits.substr(split);
        while (StringTools.endsWith(text, "0")) text = text.substr(0, text.length - 1);
        if (StringTools.endsWith(text, ".")) text = text.substr(0, text.length - 1);
        return (number < 0 ? "-" : "") + text + (scientific ? "e" + exponent : "");
    }

    function edit(text:String) {
        if (text == "" || text == "-") text = "0";
        value = Std.parseFloat(text);
        entry = value == 0 && text.charAt(0) == "-" ? text.substr(1) : text;
        waiting = false;
    }

    function store(result:Float) {
        if (Math.isNaN(result)) throw "Outside real domain";
        if (!Math.isFinite(result) || Math.abs(result) > 1e300) throw "Overflow";
        if (result != 0 && Math.abs(result) < 1e-300) throw "Underflow";
        value = result == 0 ? 0 : result;
        waiting = false;
        entry = "";
    }

    public function press(key:String) {
        var recovering = error != "" && error != "Entry full";
        error = "";
        try {
            switch key {
                case "AC":
                    pending = "";
                    inverse = false;
                    store(0);
                case "CE": store(0);
                case "back":
                    if (entry != "") edit(entry.substr(0, entry.length - 1));
                    else if (!waiting && !recovering) store(0);
                case "mode": degrees = !degrees;
                case "inv": inverse = !inverse;
                case "sign":
                    if (waiting) store(0);
                    else if (entry == "") store(-value);
                    else if (value != 0) edit(entry.charAt(0) == "-" ? entry.substr(1) : "-" + entry);
                case "+", "-", "*", "/", "^", "=":
                    if (pending != "" && !waiting) store(combine());
                    if (key == "=" && waiting) return;
                    left = value;
                    pending = key == "=" ? "" : key;
                    waiting = pending != "";
                    entry = "";
                case ".":
                    if (recovering || entry == "") edit("0.");
                    else if (entry.indexOf(".") < 0) edit(entry + ".");
                case _ if (key.length == 1 && key >= "0" && key <= "9"):
                    var base = recovering || entry == "0" ? "" : entry;
                    var digits = base.length - (base.charAt(0) == "-" ? 1 : 0) - (base.indexOf(".") >= 0 ? 1 : 0);
                    if (digits >= 14) throw "Entry full";
                    edit(base + key);
                default:
                    store(unary(key));
            }
        } catch (message:String) {
            error = message;
        }
    }

    function combine():Float {
        var result = switch pending {
            case "+": return left + value;
            case "-": return left - value;
            case "*": left * value;
            case "/":
                if (value == 0) throw "Division by zero";
                left / value;
            case "^":
                if (left == 0 && value <= 0) throw "Undefined power";
                Math.pow(left, value);
            default: throw "Unknown operation";
        }
        if (result == 0 && left != 0 && value != 0) throw "Underflow";
        return result;
    }

    function unary(key:String):Float {
        var unit = degrees ? Math.PI / 180 : 1.0;
        return switch key {
            case "pi": Math.PI;
            case "e": Math.exp(1);
            case "square":
                var square = value * value;
                if (square == 0 && value != 0) throw "Underflow";
                square;
            case "root":
                if (value < 0) throw "Root needs x >= 0";
                Math.sqrt(value);
            case "recip":
                if (value == 0) throw "Division by zero";
                1 / value;
            case "fact":
                if (value < 0 || value % 1 != 0) throw "Use whole x >= 0";
                if (value > 166) throw "Overflow";
                var product:Float = 1.0;
                for (n in 2...Std.int(value) + 1) product *= n;
                product;
            case "ln", "log":
                if (value <= 0) throw "Log needs x > 0";
                Math.log(value) / (key == "ln" ? 1 : Math.log(10));
            case "exp":
                var result = Math.exp(value);
                if (result == 0) throw "Underflow";
                result;
            case "sin", "cos", "tan":
                if (inverse) {
                    var angle = switch key {
                        case "sin": Math.asin(value);
                        case "cos": Math.acos(value);
                        default: Math.atan(value);
                    }
                    angle / unit;
                } else {
                    if (Math.abs(value) > 1e9) throw "Angle too large";
                    directTrig(key, (degrees ? value % 360 : value) * unit);
                }
            default: throw "Unknown function";
        }
    }

    function directTrig(key:String, radians:Float):Float {
        // Allow for roundoff in products such as 100000.5 * pi. Using a
        // relative bound also preserves nonzero angles very close to zero.
        var turns = radians / (Math.PI / 2);
        var nearest = Math.round(turns);
        if (Math.abs(turns - nearest) <= 4e-16 * Math.abs(turns)) {
            var quadrant = ((nearest % 4) + 4) % 4;
            return switch key {
                case "sin": [0, 1, 0, -1][quadrant];
                case "cos": [1, 0, -1, 0][quadrant];
                default:
                    if (quadrant % 2 == 1) throw "Undefined tangent";
                    0;
            }
        }
        return switch key {
            case "sin": Math.sin(radians);
            case "cos": Math.cos(radians);
            default: Math.tan(radians);
        }
    }
}
