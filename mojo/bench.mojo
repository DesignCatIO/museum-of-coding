"""Editable line, answer register and decimal readout."""
from engine import evaluate, MAX_INPUT
from std.ffi import external_call


def decimal(x: Float64, scientific: Bool) -> String:
    # strfromd(char *, size_t, const char *, double). Both formats fit in
    # 32 bytes, including a sign, a three-digit exponent and a terminator.
    var fmt = String("%.11e\0") if scientific else String("%.12g\0")
    var buffer = String(" ") * 32
    var n = Int(
        external_call["strfromd", Int32](
            buffer.unsafe_ptr(), UInt(32), fmt.unsafe_ptr(), x
        )
    )
    if n < 1 or n >= 32:
        return "Format error"
    return String(buffer[byte=:n])


def engineering(x: Float64) raises -> String:
    # Move the point in a rounded digit string. Scaling by 10^-324 would
    # underflow, even though the original subnormal value is representable.
    var parts = decimal(abs(x), True).split("e")
    var exponent = Int(parts[1])
    var offset = ((exponent % 3) + 3) % 3
    var digits = String(parts[0]).replace(".", "")
    var sign = String("-") if x < 0 else String()
    return String(
        sign,
        digits[byte = : offset + 1],
        ".",
        digits[byte = offset + 1 :],
        " E",
        exponent - offset,
    )


struct Bench:
    var line: String
    var cursor: Int
    var degrees: Bool
    var answer: Float64
    var committed: Bool
    var error: String
    var limited: Bool

    def __init__(out self):
        self.line = ""
        self.cursor = 0
        self.degrees = True
        self.answer = 0
        self.committed = False
        self.error = ""
        self.limited = False

    def mode(self) -> String:
        return String("DEG") if self.degrees else String("RAD")

    def move(mut self, pos: Int):
        self.cursor = min(max(0, pos), self.line.byte_length())
        self.committed = False
        if not self.limited:
            self.error = ""

    def erase(mut self, start: Int):
        if start >= 0 and start < self.line.byte_length():
            var edited = String(
                self.line[byte=:start], self.line[byte = start + 1 :]
            )
            self.line = edited^
            self.limited = False
            self.move(start)

    def submit(mut self):
        if self.committed or self.limited:
            return
        try:
            var value = evaluate(self.line, self.answer, self.degrees)
            self.answer = value
            self.committed = True
            self.error = ""
        except err:
            self.error = String(err)

    def press(mut self, key: String):
        if key == "=":
            self.submit()
        elif key == "DEG" or key == "RAD":
            self.degrees = key == "DEG"
        elif key == "AC":
            self.line = ""
            self.limited = False
            self.move(0)
        elif key == "DEL":
            self.erase(self.cursor - 1)
        elif key == "Delete":
            self.erase(self.cursor)
        elif key == "<":
            self.move(self.cursor - 1)
        elif key == ">":
            self.move(self.cursor + 1)
        elif key == "Home":
            self.move(0)
        elif key == "End":
            self.move(self.line.byte_length())
        else:
            if self.committed:
                self.line = "Ans" if key in String("+-*/^!") else ""
                self.move(self.line.byte_length())
            if self.line.byte_length() + key.byte_length() > MAX_INPUT:
                self.error = "Input limit is 256. Delete to continue."
                self.limited = True
                return
            if not self.limited:
                var edited = String(
                    self.line[byte = : self.cursor],
                    key,
                    self.line[byte = self.cursor :],
                )
                self.line = edited^
                self.move(self.cursor + key.byte_length())
