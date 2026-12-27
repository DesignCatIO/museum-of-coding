import openfl.display.Graphics;
import openfl.display.Sprite;
import openfl.geom.Point;
import openfl.text.TextField;
import openfl.text.TextFormat;

class Pocket extends Sprite {
    public static inline var W = 480;
    public static inline var H = 680;
    public static final keys = [
        "inv", "sin", "cos", "tan", "mode",
        "square", "root", "^", "recip", "fact",
        "pi", "e", "ln", "log", "exp",
        "7", "8", "9", "CE", "AC",
        "4", "5", "6", "*", "/",
        "1", "2", "3", "+", "-",
        "sign", "0", ".", "back", "="
    ];

    static inline var INK = 0x192947;
    static inline var SUN = 0xFFCF54;
    static inline var MINT = 0x85EBD5;
    static inline var LCD = 0xDBFAD2;
    static inline var DIGIT = 0x163C3B;

    final caps:Array<Sprite> = [];
    final legends:Array<TextField> = [];
    final light = new Sprite();
    final ring = new Sprite();
    final mode:TextField;
    final notice:TextField;
    final readout:TextField;
    final pending:TextField;

    static function box(g:Graphics, color:Int, x:Float, y:Float, w:Float, h:Float, r:Float) {
        g.beginFill(color);
        g.drawRoundRect(x, y, w, h, r * 2);
        g.endFill();
    }

    static function glint(g:Graphics, color:Int, x:Float, y:Float, radius:Float) {
        g.beginFill(color);
        g.moveTo(x, y - radius);
        for (p in [new Point(radius, 0), new Point(0, radius), new Point(-radius, 0), new Point(0, -radius)])
            g.curveTo(x, y, x + p.x, y + p.y);
        g.endFill();
    }

    static function field(parent:Sprite, size:Int, color:Int, mono = false):TextField {
        var f = new TextField();
        f.defaultTextFormat = new TextFormat(mono ? "DejaVu Sans Mono" : "DejaVu Sans", size, color, true);
        f.autoSize = LEFT;
        f.selectable = false;
        f.mouseEnabled = false;
        parent.addChild(f);
        return f;
    }

    static function place(f:TextField, text:String, x:Float, y:Float, width:Float, right = false) {
        f.text = text;
        f.scaleX = f.scaleY = 1;
        if (f.width > width) f.scaleX = f.scaleY = width / f.width;
        f.x = x - f.width * (right ? 1 : 0.5);
        f.y = y - f.height * 0.5;
    }

    public function new() {
        super();
        mouseChildren = false;
        box(graphics, 0x91BCC6, 14, 18, 456, 656, 41);
        box(graphics, 0x111D36, 12, 8, 456, 659, 40);
        box(graphics, 0x41597D, 12, 7, 456, 648, 40);
        box(graphics, 0x273B60, 13, 11, 454, 649, 39);
        glint(graphics, SUN, 50, 34, 15);
        glint(graphics, MINT, 64, 25, 6);
        place(field(this, 24, 0xFFFFFF), "PIP", 96, 33, 56);
        place(field(this, 14, MINT, true), "35", 138, 36, 24);
        place(field(this, 12, 0xBDD8EF), "SCIENTIFIC", 389, 35, 111, true);
        for (i in 0...5) box(graphics, i < 3 ? MINT : SUN, 399 + 9 * i, 28, 5, 14, 2.5);

        box(graphics, INK, 31, 55, 418, 126, 22);
        box(graphics, 0x7BB5A4, 35, 59, 410, 117, 18);
        box(graphics, LCD, 35, 64, 410, 112, 17);
        box(graphics, DIGIT, 49, 74, 56, 24, 7);
        mode = field(this, 14, LCD);
        notice = field(this, 15, 0xA72B28);
        pending = field(this, 16, DIGIT, true);
        readout = field(this, 49, DIGIT, true);
        addChild(light);
        glint(light.graphics, 0xB35114, 120, 86, 10);
        place(field(light, 14, 0x8B3811), "INV", 148, 86, 34);

        box(graphics, INK, 25, 384, 430, 266, 24);
        addChild(ring);
        box(ring.graphics, SUN, -4, -4, 80, 64, 17);
        for (i in 0...keys.length) {
            var cap = new Sprite();
            cap.x = 36 + (i % 5) * 84;
            cap.y = 192 + Math.floor(i / 5) * 64 + (i >= 15 ? 2 : 0);
            caps.push(cap);
            addChild(cap);
            var size = i < 5 || i == 18 || i == 19 ? 18 : i < 15 ? 21 : 27;
            legends.push(field(cap, size, INK));
        }
    }

    public function hit(stageX:Float, stageY:Float):Int {
        var p = globalToLocal(new Point(stageX, stageY));
        for (i in 0...caps.length) {
            var cap = caps[i];
            if (p.x >= cap.x && p.x < cap.x + 72 && p.y >= cap.y && p.y < cap.y + 56) return i;
        }
        return -1;
    }

    public function render(model:Calculator, focus:Int, held:Int, hover:Int) {
        var problem = model.error != "";
        place(mode, model.degrees ? "DEG" : "RAD", 77, 86, 52);
        light.visible = model.inverse;
        place(notice, model.error, 427, 86, 248, true);
        place(pending, problem ? "" : symbols(model.context()), 427, 86, 248, true);
        place(readout, symbols(model.display()), 430, 135, 380, true);
        ring.visible = focus >= 0;
        if (focus >= 0) {
            ring.x = caps[focus].x;
            ring.y = caps[focus].y;
        }
        for (i in 0...keys.length) {
            var key = keys[i];
            var active = (model.inverse && i < 4) || model.pending == key;
            var colors = switch key {
                case "AC", "=": [0xFF906D, 0xBD4B43];
                case "CE", "back": [SUN, 0xBF8134];
                case "+", "-", "*", "/", "inv", "mode": [MINT, 0x35A7A3];
                default: i < 15 ? [0xBDCBFF, 0x778AD0] : [0xFFF8E7, 0xB4C2D7];
            }
            var down = held == i;
            var dy = down ? 5 : 0;
            var g = caps[i].graphics;
            g.clear();
            box(g, colors[1], 0, 5, 72, 51, 13);
            box(g, active ? SUN : colors[0], 0, dy, 72, 50, 13);
            if (hover == i && !down) {
                g.beginFill(0xFFFFFF, .24);
                g.drawRoundRect(0, 0, 72, 50, 26);
                g.endFill();
            }
            if (down || active) glint(g, INK, 60, dy + 10, 6);
            var label = switch key {
                case "inv": "INV";
                case "mode": "D/R";
                case "sin", "cos", "tan": model.inverse ? "a" + key : key;
                case "^": "xʸ";
                case "square": "x²";
                case "root": "√x";
                case "recip": "1/x";
                case "fact": "x!";
                case "pi": "π";
                case "exp": "eˣ";
                case "back": "←";
                case "sign": "±";
                default: symbols(key);
            }
            place(legends[i], label, 36, dy + 25, 62);
        }
    }

    static function symbols(text:String):String {
        return StringTools.replace(StringTools.replace(StringTools.replace(text, "-", "−"), "*", "×"), "/", "÷");
    }
}
