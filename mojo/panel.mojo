"""The same cell map drives drawing, hit testing and keyboard focus."""
from bench import Bench

comptime WIDTH = 772
comptime HEIGHT = 666
comptime TOP = 256
comptime PITCH = 102
comptime STEP = 62
comptime COUNT = 42


def left(index: Int) -> Int:
    var col = index % 7
    return 22 + PITCH * col + (14 if col >= 3 else 0)


def top(index: Int) -> Int:
    return TOP + STEP * (index // 7)


def hit(x: Int, y: Int) -> Int:
    for i in range(COUNT):
        if (
            left(i) <= x < left(i) + PITCH - 3
            and top(i) <= y < top(i) + STEP - 3
        ):
            return i
    return -1


struct Panel:
    var bench: Bench
    var keys: List[String]
    var focus: Int
    var held: Int
    var flash: Float64
    var tabbed: Bool

    def __init__(out self):
        self.bench = Bench()
        self.keys = [
            "sin",
            "cos",
            "tan",
            "(",
            ")",
            "DEL",
            "AC",
            "asin",
            "acos",
            "atan",
            "7",
            "8",
            "9",
            "/",
            "ln",
            "log10",
            "exp",
            "4",
            "5",
            "6",
            "*",
            "sq",
            "sqrt",
            "inv",
            "1",
            "2",
            "3",
            "-",
            "pi",
            "e",
            "!",
            "0",
            ".",
            "Ans",
            "+",
            "DEG",
            "RAD",
            "^",
            "<",
            ">",
            "E",
            "=",
        ]
        self.focus = -1
        self.held = -1
        self.flash = 0
        self.tabbed = False

    def label(self, i: Int) -> String:
        if i == 21:
            return "x^2"
        if i == 23:
            return "1/x"
        if i == 30:
            return "n!"
        return self.keys[i].copy()

    def action(mut self, key: String, now: Float64):
        self.tabbed = False
        self.focus = -1
        for i in range(COUNT):
            if self.keys[i] == key:
                self.focus = i
                self.flash = now + 0.11
                break
        self.bench.press(key)

    def activate(mut self, i: Int, now: Float64):
        if i < 0:
            return
        var key = self.keys[i].copy()
        if i % 7 < 3 and i < 24:
            key += "("
        self.bench.press(key)
        self.focus = i
        self.flash = now + 0.11

    def pointer(mut self, i: Int, down: Bool, up: Bool, now: Float64):
        if down:
            self.tabbed = False
            self.held = i
            self.focus = i
        if up:
            if i == self.held:
                self.activate(i, now)
            self.held = -1

    def character(mut self, code: Int, now: Float64) raises:
        if code == 32 and self.tabbed:
            self.activate(self.focus, now)
        elif code == 215:
            self.action("*", now)
        elif code == 247:
            self.action("/", now)
        elif code == 8722:
            self.action("-", now)
        elif code == 960:
            self.action("pi", now)
        elif 32 <= code <= 126:
            self.action(String(chr(code)), now)

    def control(mut self, code: Int, reverse: Bool, now: Float64):
        if code == 258:
            self.tabbed = True
            if reverse:
                self.focus = COUNT - 1 if self.focus <= 0 else self.focus - 1
            else:
                self.focus = (self.focus + 1) % COUNT
            self.flash = 0
        elif code == 257 or code == 335:
            self.action("=", now)
        elif code == 256:
            self.action("AC", now)
        elif code == 259:
            self.action("DEL", now)
        elif code == 261:
            self.action("Delete", now)
        elif code == 262:
            self.action(">", now)
        elif code == 263:
            self.action("<", now)
        elif code == 268:
            self.action("Home", now)
        elif code == 269:
            self.action("End", now)
