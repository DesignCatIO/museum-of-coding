import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;

class Main extends Sprite {
    final pocket = new Pocket();
    final model = new Calculator();
    var focus = -1;
    var hover = -1;
    var pointer = -1;
    var held = -1;
    var pressed:Map<Int, Bool> = [];
    final verify = Sys.getEnv("PIP_VERIFY_WINDOW") == "1";

    public function new() {
        super();
        addChild(pocket);
        stage.scaleMode = NO_SCALE;
        stage.align = TOP_LEFT;
        stage.window.setMinSize(360, 510);
        stage.addEventListener(Event.RESIZE, layout);
        stage.addEventListener(MouseEvent.MOUSE_DOWN, down);
        stage.addEventListener(MouseEvent.MOUSE_UP, up);
        stage.addEventListener(MouseEvent.MOUSE_MOVE, move);
        stage.window.onKeyDown.add(keyDown);
        stage.window.onKeyUp.add(keyUp);
        stage.window.onLeave.add(cancelPointer);
        stage.window.onFocusOut.add(function() {
            pressed.clear();
            held = focus = -1;
            cancelPointer();
        });
        layout(null);
    }

    function layout(_:Event) {
        var scale = Math.min(stage.stageWidth / Pocket.W, stage.stageHeight / Pocket.H);
        pocket.scaleX = pocket.scaleY = scale;
        pocket.x = (stage.stageWidth - Pocket.W * scale) / 2;
        pocket.y = (stage.stageHeight - Pocket.H * scale) / 2;
        cancelPointer();
    }

    function render() {
        var depressed = pointer >= 0 && pointer == hover ? pointer : held >= 0 ? focus : -1;
        pocket.render(model, focus, depressed, hover);
        if (verify) WindowChecks.observe(pocket, focus, depressed);
    }

    function cancelPointer() {
        pointer = hover = -1;
        render();
    }

    function down(event:MouseEvent) {
        pointer = hover = focus = pocket.hit(event.stageX, event.stageY);
        render();
    }

    function up(event:MouseEvent) {
        hover = pocket.hit(event.stageX, event.stageY);
        if (pointer >= 0 && hover == pointer) model.press(Pocket.keys[pointer]);
        pointer = -1;
        render();
    }

    function move(event:MouseEvent) {
        var index = pocket.hit(event.stageX, event.stageY);
        if (index == hover) return;
        hover = index;
        render();
    }

    function keyUp(code:KeyCode, _:KeyModifier) {
        pressed.remove(code);
        if (held == code) {
            held = -1;
            render();
        }
    }

    function keyDown(code:KeyCode, mods:KeyModifier) {
        if (mods.ctrlKey && code == Q) {
            stage.window.close();
            return;
        }
        if (mods.ctrlKey || mods.altKey || mods.metaKey || pressed.exists(code)) return;
        pressed.set(code, true);
        var step = switch code {
            case LEFT: -1;
            case RIGHT: 1;
            case UP: -5;
            case DOWN: 5;
            case TAB: mods.shiftKey ? -1 : 1;
            default: 0;
        }
        if (step != 0) {
            var count = Pocket.keys.length;
            focus = focus < 0 ? (step > 0 ? 0 : count - 1) : (focus + step + count) % count;
            render();
            return;
        }
        var action = switch code {
            case SPACE: focus < 0 ? "" : Pocket.keys[focus];
            case ESCAPE: "AC";
            case DELETE, NUMPAD_CLEAR_ENTRY: "CE";
            case BACKSPACE, NUMPAD_BACKSPACE: "back";
            case RETURN, NUMPAD_ENTER, NUMPAD_EQUALS: "=";
            case EQUALS: mods.shiftKey ? "+" : "=";
            case PLUS, NUMPAD_PLUS: "+";
            case MINUS, NUMPAD_MINUS: "-";
            case ASTERISK, NUMPAD_MULTIPLY, X: "*";
            case SLASH, NUMPAD_DIVIDE: "/";
            case PERIOD, COMMA, NUMPAD_PERIOD, NUMPAD_COMMA: ".";
            case CARET: "^";
            case NUMBER_6 if (mods.shiftKey): "^";
            case NUMBER_8 if (mods.shiftKey): "*";
            case NUMBER_1 if (mods.shiftKey): "fact";
            case F9, N: "sign";
            case I: "inv";
            case D: "mode";
            case S: "sin";
            case C: "cos";
            case T: "tan";
            case R: "root";
            case Q: "square";
            case F, EXCLAMATION: "fact";
            case U: "recip";
            case P: "pi";
            case E: "e";
            case L: "ln";
            case G: "log";
            case B: "exp";
            case NUMPAD_0: "0";
            default:
                if (code >= NUMBER_0 && code <= NUMBER_9) String.fromCharCode(code);
                else if (code >= NUMPAD_1 && code <= NUMPAD_9) Std.string(code - NUMPAD_1 + 1);
                else "";
        }
        if (action == "") return;
        held = code;
        focus = Pocket.keys.indexOf(action);
        model.press(action);
        render();
    }
}
