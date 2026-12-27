from std.ffi import external_call
from panel import Panel, WIDTH, HEIGHT, COUNT, PITCH, hit
from face import draw, width
from bench import decimal


def caption(p: Panel) -> String:
    var state = p.bench.error.copy()
    if state == "":
        state = decimal(p.bench.answer, False)
    return String("Mantissa  |  ", p.bench.mode(), "  |  ", state, "\0")


def run() raises:
    var panel = Panel()
    var title = caption(panel)
    external_call["InitWindow", NoneType](
        Int32(WIDTH), Int32(HEIGHT), title.unsafe_ptr()
    )
    if not external_call["IsWindowReady", Bool]():
        raise Error("Could not initialize raylib")
    for i in range(COUNT):
        var label = panel.label(i)
        if width(label, 30 if label.byte_length() == 1 else 20) > PITCH - 12:
            raise Error(String("Oversized key label ", label))
    external_call["SetExitKey", NoneType](Int32(0))
    external_call["SetTargetFPS", NoneType](Int32(60))
    while not external_call["WindowShouldClose", Bool]():
        var now = external_call["GetTime", Float64]()
        var hover = hit(
            Int(external_call["GetMouseX", Int32]()),
            Int(external_call["GetMouseY", Int32]()),
        )
        panel.pointer(
            hover,
            external_call["IsMouseButtonPressed", Bool](Int32(0)),
            external_call["IsMouseButtonReleased", Bool](Int32(0)),
            now,
        )
        # Printable characters come only from the layout-aware character queue.
        var code = Int(external_call["GetCharPressed", Int32]())
        while code != 0:
            panel.character(code, now)
            code = Int(external_call["GetCharPressed", Int32]())
        var reverse = external_call["IsKeyDown", Bool](
            Int32(340)
        ) or external_call["IsKeyDown", Bool](Int32(344))
        code = Int(external_call["GetKeyPressed", Int32]())
        while code != 0:
            panel.control(code, reverse, now)
            code = Int(external_call["GetKeyPressed", Int32]())
        for key in [259, 261, 262, 263]:
            if external_call["IsKeyPressedRepeat", Bool](Int32(key)):
                panel.control(key, False, now)
        var next_title = caption(panel)
        if title != next_title:
            title = next_title^
            external_call["SetWindowTitle", NoneType](title.unsafe_ptr())
        draw(panel, hover, now)


def main() raises:
    try:
        run()
    finally:
        external_call["CloseWindow", NoneType]()
