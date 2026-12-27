"""raylib 6.2, Linux x86-64 System V. Color occupies one integer register."""
from std.ffi import external_call
from bench import decimal, engineering, Bench
from panel import Panel, COUNT, WIDTH, PITCH, STEP, left, top

# The four consecutive RGBA bytes read as 0xAABBGGRR on little-endian x86.
comptime CASE = UInt32(0xFFCBD1D6)
comptime INK = UInt32(0xFF363126)
comptime GLASS = UInt32(0xFF292316)
comptime MINT = UInt32(0xFFBFF2B7)
comptime DIM = UInt32(0xFFBEB89A)
comptime AMBER = UInt32(0xFF78BAFF)
comptime ORANGE = UInt32(0xFF3776F9)
comptime PAPER = UInt32(0xFFEEF3F4)
comptime BLUE = UInt32(0xFF805522)


def box(x: Int, y: Int, w: Int, h: Int, color: UInt32):
    external_call["DrawRectangle", NoneType](
        Int32(x), Int32(y), Int32(w), Int32(h), color
    )


def width(text: String, size: Int) -> Int:
    var terminated = String(text, "\0")
    return Int(
        external_call["MeasureText", Int32](
            terminated.unsafe_ptr(), Int32(size)
        )
    )


def write(text: String, x: Int, y: Int, size: Int, color: UInt32):
    var terminated = String(text, "\0")
    external_call["DrawText", NoneType](
        terminated.unsafe_ptr(), Int32(x), Int32(y), Int32(size), color
    )


def digit(x: Int, y: Int, mask: Int):
    # Seven bars, clockwise from the top, then the centre stroke.
    if mask & 1:
        box(x + 4, y, 20, 4, MINT)
    if mask & 2:
        box(x + 24, y + 4, 4, 18, MINT)
    if mask & 4:
        box(x + 24, y + 26, 4, 18, MINT)
    if mask & 8:
        box(x + 4, y + 44, 20, 4, MINT)
    if mask & 16:
        box(x, y + 26, 4, 18, MINT)
    if mask & 32:
        box(x, y + 4, 4, 18, MINT)
    if mask & 64:
        box(x + 4, y + 22, 20, 4, MINT)


def readout(value: Float64) raises:
    var fixed = decimal(value, False)
    var shown = decimal(value, True) if fixed.byte_length() > 16 else fixed^
    var parts = shown.split("e")
    var masks = [63, 6, 91, 79, 102, 109, 125, 7, 127, 111]
    var x = 617
    for i in range(parts[0].byte_length() - 1, -1, -1):
        var ch = parts[0][byte = i : i + 1]
        if ch == ".":
            x -= 11
            box(x + 1, 154, 5, 5, MINT)
        else:
            x -= 36
            var mask = 64 if ch == "-" else masks[Int(ch)]
            digit(x, 111, mask)
    box(631, 104, 1, 64, INK)
    write("x10", 654, 142, 20, DIM)
    var exponent = String(parts[1]) if len(parts) == 2 else String("0")
    write(exponent, 725 - width(exponent, 20), 109, 20, AMBER)


def display(b: Bench) raises:
    box(19, 44, 734, 174, INK)
    box(22, 47, 728, 168, GLASS)
    write("IN", 36, 61, 20, DIM)
    # Clip the edit line, scrolling its insertion point into view.
    external_call["BeginScissorMode", NoneType](
        Int32(84), Int32(55), Int32(645), Int32(32)
    )
    var advance = width(String(b.line[byte = : b.cursor]), 20)
    var x = min(88, 718 - advance)
    write(b.line, x, 61, 20, PAPER)
    if not b.committed:
        box(x + advance + 1, 59, 2, 24, AMBER)
    external_call["EndScissorMode", NoneType]()
    box(36, 93, 698, 1, INK)
    if b.error != "":
        write("ERROR", 36, 109, 20, AMBER)
        write(b.error, 36, 139, 20, PAPER)
        write(String("Ans held   ", decimal(b.answer, False)), 36, 181, 20, DIM)
    else:
        readout(b.answer)
        write("ENG", 36, 181, 20, DIM)
        write(engineering(b.answer), 96, 181, 20, MINT)
        var label = String("RESULT") if b.committed else String("LAST ANS")
        write(label, 727 - width(label, 20), 181, 20, DIM)


def draw(p: Panel, hover: Int, now: Float64) raises:
    external_call["BeginDrawing", NoneType]()
    external_call["ClearBackground", NoneType](CASE)
    for i in range(3):
        box(22 + i * 8, 24 - i * 5, 5, 9 + i * 5, BLUE)
    write("MANTISSA", 55, 13, 20, INK)
    write("MOJO   /   F64", 261, 14, 20, BLUE)
    box(663, 8, 84, 30, INK)
    write(p.bench.mode(), 683, 13, 20, MINT)
    display(p.bench)
    write("SCIENCE", 22, 227, 20, BLUE)
    write("ENTRY", 342, 227, 20, INK)
    for j in range(25):
        box(493 + j * 10, 239, 1, 9 if j % 5 == 0 else 4, INK)
    for i in range(COUNT):
        var x = left(i)
        var y = top(i)
        var science = i % 7 < 3
        var bg = UInt32(0xFFDADFDC) if science else PAPER
        var fg = BLUE if science else INK
        if i % 7 == 6 or i in [3, 4, 5, 38, 39, 40]:
            bg = UInt32(0xFF595448)
            fg = PAPER
        if i == 6 or i == 41:
            bg = ORANGE
            fg = GLASS
        if p.keys[i] == p.bench.mode():
            bg = BLUE
            fg = PAPER
        if hover == i:
            bg = UInt32(0xFFC9EAFD)
            fg = INK
        if p.focus == i:
            box(x, y, PITCH - 3, STEP - 3, GLASS)
            box(x + 2, y + 2, PITCH - 7, STEP - 7, AMBER)
        var pressed = (p.held == i and hover == i) or (
            p.focus == i and now < p.flash
        )
        var pad = 4 if p.focus == i else 0
        if pressed:
            bg = GLASS
            fg = MINT
        box(x + pad, y + pad, PITCH - 3 - 2 * pad, STEP - 3 - 2 * pad, bg)
        var label = p.label(i)
        var size = 30 if label.byte_length() == 1 else 20
        write(
            label,
            x + (PITCH - 3 - width(label, size)) // 2,
            y + (STEP - 3 - size) // 2 + 2 * Int(pressed),
            size,
            fg,
        )
    write("TAB   focus      SPACE   press", 22, 635, 20, INK)
    write("ESC   clear", WIDTH - 153, 635, 20, INK)
    external_call["EndDrawing", NoneType]()
