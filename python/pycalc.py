"""PyCalc, a keyboard-friendly scientific calculator for Tk."""

import re
import tkinter as tk
from dataclasses import dataclass
from tkinter import font

from art import BLUE, BODY, GOLD, INK, icon, tile, wave
from engine import CalculationError, Number, display, evaluate

KEYS = (
    ("2nd", "sin", "cos", "tan", "log"),
    ("π", "√x", "x²", "xʸ", "ln"),
    ("AC", "(", ")", "back", "÷"),
    ("e", "7", "8", "9", "×"),
    ("x!", "4", "5", "6", "−"),
    ("%", "1", "2", "3", "+"),
    ("Ans", "±", "0", ".", "="),
)
SECOND = {"sin": "sin⁻¹", "cos": "cos⁻¹", "tan": "tan⁻¹", "log": "10ˣ",
          "√x": "abs", "x²": "x³", "xʸ": "1/x", "ln": "eˣ"}
PREFIX = {"sin⁻¹": "asin", "cos⁻¹": "acos", "tan⁻¹": "atan", "√x": "sqrt",
          "10ˣ": "10**", "eˣ": "exp", "1/x": "1÷", "abs": "abs",
          **{name: name for name in ("sin", "cos", "tan", "log", "ln")}}
INSERT = {"x²": "²", "x³": "³", "xʸ": "**", "x!": "!"}
# Each face has a resting color, hover color, lower edge and text color.
PALETTE = {
    "digit": ("#ffffff", "#f8fcff", "#cfd9e8", INK),
    "math": ("#e0e8f3", "#d6e2f2", "#cbd7e6", "#2f4662"),
    "op": ("#d2e5ff", "#bfd9ff", "#b9d1ef", BLUE),
    "clear": ("#ffe1df", "#ffd5d1", "#f3c8c5", "#bd403e"),
    "equal": (GOLD, "#ffcf2e", "#e5b634", INK),
    "active": (BLUE, "#1b55ac", "#164da4", "white"),
}


@dataclass
class Record:
    expression: str
    degrees: bool
    previous: Number
    result: Number


class Calculator(tk.Canvas):
    def __init__(self, root):
        super().__init__(root, bg=BODY, highlightthickness=0)
        self.pack(fill="both", expand=True)
        self.degrees = True
        self.second = self.committed = self.copied = False
        self.history = []
        self.offset = None
        self.answer = self.previous = 0
        self.value = 0
        self.error = ""
        self.images = []
        self.bindings = []
        self.scale = 1
        families = set(font.families())
        self.sans = next((f for f in ("Adwaita Sans", "Noto Sans", "DejaVu Sans")
                          if f in families), "sans")
        self.mono = "DejaVu Sans Mono" if "DejaVu Sans Mono" in families else "monospace"
        self.source = tk.StringVar()
        self.source.trace_add("write", self.changed)
        self.entry = tk.Entry(self, textvariable=self.source, justify="right",
                              bg=INK, fg="#c5d6ec", insertbackground=GOLD,
                              selectbackground=BLUE, selectforeground="white",
                              borderwidth=0, highlightthickness=0)
        self.entry.bind("<KeyPress>", self.keypress)
        self.entry.bind("<Control-a>", self.select_all)
        self.entry.bind("<Control-h>", lambda e: self.action("history"))
        self.entry.bind("<Control-Shift-C>", lambda e: self.action("copy"))
        self.entry.bind("<<Paste>>", self.paste)
        self.entry.bind("<Button-1>", lambda e: self.edit())
        self.bind("<Configure>", self.layout)
        for event in ("<Button-4>", "<Button-5>", "<MouseWheel>"):
            self.bind(event, self.scroll)
        self.entry.focus_set()

    def px(self, n):
        return round(n * self.scale)

    def face(self, size, bold=False, mono=False):
        return (self.mono if mono else self.sans, -self.px(size),
                "bold" if bold else "normal")

    def picture(self, x, y, image, **options):
        self.images.append(image)
        return self.create_image(x, y, image=image, **options)

    def bind_item(self, tag, sequence, callback):
        handle = self.tag_bind(tag, sequence, callback)
        self.bindings.append((tag, sequence, handle))

    def button(self, x, y, w, h, name, label, colors, size, radius, bold=True):
        base, over, edge, ink = colors
        tag = f"button{len(self.bindings)}"
        normal, hover, pressed = [
            tile(w, h, self.px(radius), color, shadow)
            for color, shadow in ((base, edge), (over, edge), (edge or over, None))
        ]
        self.images.extend((normal, hover, pressed))
        background = self.create_image(x, y, image=normal, tags=tag)
        if label in ("history", "copy", "back", "close", "check"):
            self.picture(x, y, icon(label, self.px(size), ink), tags=tag)
        else:
            self.create_text(x, y - 1, text=label, fill=ink,
                             font=self.face(size, bold), tags=tag)

        def point(image, cursor):
            self.configure(cursor=cursor)
            self.itemconfigure(background, image=image)

        def release(event):
            point(normal, "")
            if abs(event.x-x) <= w/2 and abs(event.y-y) <= h/2:
                self.action(name)

        self.bind_item(tag, "<Enter>", lambda e: point(hover, "hand2"))
        self.bind_item(tag, "<Leave>", lambda e: point(normal, ""))
        self.bind_item(tag, "<Button-1>", lambda e: point(pressed, "hand2"))
        self.bind_item(tag, "<ButtonRelease-1>", release)

    def layout(self, event=None):
        w, h = self.winfo_width(), self.winfo_height()
        if w < 100:
            return
        self.scale = min(w / 480, h / 710)
        p = self.px
        for binding in self.bindings:
            self.tag_unbind(*binding)
        self.bindings.clear()
        self.delete("all")
        self.images.clear()
        self.create_rectangle(0, 0, w, p(208), fill=INK, outline="")
        self.picture(p(37), p(37), icon("snakes", p(32)))
        self.create_text(p(62), p(37), text="PyCalc", font=self.face(22, True),
                         fill="white", anchor="w")
        self.picture(w-p(176), p(37), tile(p(116), p(36), p(18), "#20324b"))
        for mode, offset, active in (("DEG", 203, self.degrees), ("RAD", 149, not self.degrees)):
            colors = (("#327de0", "#3d87ea", None, "white") if active else
                      ("#20324b", "#2c4362", None, "#b9cbe2"))
            self.button(w-p(offset), p(37), p(54), p(30), mode, mode, colors, 12, 15)
        for name, offset in (("history", 82), ("copy", 37)):
            label = "check" if name == "copy" and self.copied else name
            color = GOLD if label == "check" or (name == "history" and self.offset is not None) else "#d1dff2"
            self.button(w-p(offset), p(37), p(38), p(38), name, label,
                        (INK, "#20324b", None, color), 23, 12)
        self.create_text(p(23), p(93), anchor="w", text=">>>", fill=GOLD,
                         font=self.face(19, True, True))
        self.entry.configure(font=self.face(20, mono=True))
        self.entry.place(x=p(72), y=p(74), width=w-p(96), height=p(38))
        self.draw_result()
        if self.offset is not None:
            self.draw_history(w, h)
            return
        gap = p(10)
        margin = p(18)
        top = p(228)
        dx = (w - 2*margin + gap) / 5
        dy = (h - top - margin + gap) / 7
        for row, keys in enumerate(KEYS):
            for col, name in enumerate(keys):
                label = SECOND.get(name, name) if self.second else name
                style, size = "math", 18
                if name.isdigit() or name in (".", "±"):
                    style, size = "digit", 26
                elif name in ("+", "−", "×", "÷", "="):
                    style, size = ("equal" if name == "=" else "op"), 29
                elif name == "AC":
                    style = "clear"
                elif name == "2nd" and self.second:
                    style = "active"
                elif name in ("back", "(", ")", "π", "e", "%"):
                    size = 23
                x = margin + round(dx * (col + .5) - gap / 2)
                y = top + round(dy * (row + .5) - gap / 2)
                self.button(x, y, round(dx)-gap, round(dy)-gap, name, label,
                            PALETTE[style], size, 14, style != "digit" or name == "±")

    def draw_result(self):
        self.delete("answer")
        p = self.px
        w = self.winfo_width()
        text = self.error or ("…" if self.value is None else display(self.value))
        size = 18 if self.error else 60
        item = self.create_text(w-p(22), p(154), text=text, anchor="e", tags="answer",
                                font=self.face(size, True),
                                fill="#ffb9b5" if self.error else "white")
        if w < 100:
            return
        if self.bbox(item)[0] < p(18) and len(text) > 22 and not self.error:
            self.itemconfigure(item, text=format(self.value, ".14e"))
        while self.bbox(item)[0] < p(18) and size > 12:
            size -= 2
            self.itemconfigure(item, font=self.face(size, True))
        width = min(p(192), self.bbox(item)[0]-p(38))
        if width >= p(88):
            self.trace_image = wave(width, p(80))
            self.create_image(p(20), p(158), anchor="w", image=self.trace_image, tags="answer")

    def draw_history(self, w, h):
        p = self.px
        self.create_text(p(24), p(245), text="History", fill=INK,
                         anchor="w", font=self.face(22, True))
        for label, offset, width in (("Clear", 104, 76), ("close", 38, 36)):
            self.button(w-p(offset), p(245), p(width), p(36), label, label,
                        (BODY, "#dce6f4", None, BLUE), 22 if label == "close" else 16, 10)
        if not self.history:
            self.picture(w//2, h//2+p(75), icon("history", p(42), "#8194ac"))
            self.create_text(w//2, h//2+p(123), text="No calculations yet",
                             font=self.face(17), fill="#536986")
            return
        count = max(1, (h - p(284)) // p(76))
        self.offset = max(0, min(self.offset, len(self.history) - count))
        for i, record in enumerate(self.history[self.offset:self.offset+count]):
            y = p(314 + 76*i)
            number = self.offset+i
            tag = f"row{number}"
            image = tile(w-p(40), p(68), p(13), "white")
            over = tile(w-p(40), p(68), p(13), "#dceaff")
            self.images.append(over)
            self.picture(w//2, y, image, activeimage=over, tags=tag)
            for text, dy, color, bold in (
                (record.expression, -14, "#50647e", False),
                (display(record.result), 13, INK, True),
            ):
                face = font.Font(font=self.face(17, bold))
                if face.measure(text) > w-p(126):
                    text = text[:40]
                    while face.measure(text + "…") > w-p(126):
                        text = text[:-1]
                    text += "…"
                self.create_text(w-p(36), y+p(dy), text=text, anchor="e",
                                 font=self.face(17, bold), fill=color, tags=tag)
            self.create_text(p(36), y, anchor="w", font=self.face(12, True), fill=BLUE,
                             text="DEG" if record.degrees else "RAD", tags=tag)
            self.bind_item(tag, "<Button-1>", lambda e, n=number: self.recall(n))
        if len(self.history) > count:
            track = h-p(284)
            start = p(276) + track*self.offset/len(self.history)
            self.create_line(w-p(10), start, w-p(10), start+track*count/len(self.history),
                             fill="#b1bfd2", width=p(4), capstyle="round")

    def scroll(self, event):
        if self.offset is not None:
            self.offset += -1 if event.num == 4 or event.delta > 0 else 1
            self.layout()

    def recall(self, index):
        record = self.history[index]
        self.degrees, self.previous = record.degrees, record.previous
        self.offset = None
        self.replace(record.expression)
        self.layout()
        self.entry.focus_set()

    def changed(self, *_):
        self.error = ""
        self.committed = False
        self.entry.configure(insertbackground=GOLD)
        text = self.source.get().strip()
        try:
            self.value = evaluate(text, self.degrees, self.previous) if text else 0
        except CalculationError:
            self.value = None
        self.draw_result()

    def replace(self, text):
        self.source.set(text)
        self.entry.selection_clear()
        self.entry.icursor("end")
        self.entry.xview("end")

    def edit(self):
        self.committed = False
        self.entry.configure(insertbackground=GOLD)
        self.hide_history()

    def commit(self):
        if self.committed or not self.source.get().strip():
            return
        text = self.source.get().strip()
        text += ")" * (text.count("(") - text.count(")"))
        try:
            value = evaluate(text, self.degrees, self.previous)
        except CalculationError as exc:
            self.error = str(exc)
            self.draw_result()
            return
        self.replace(text)
        self.answer = value
        self.history.insert(0, Record(text, self.degrees, self.previous, value))
        del self.history[100:]
        self.committed = True
        self.entry.configure(insertbackground=INK)

    def select_all(self, event):
        self.entry.selection_range(0, "end")
        self.entry.icursor("end")
        return "break"

    def paste(self, event):
        try:
            self.insert(self.clipboard_get().strip().replace("\n", " "))
        except tk.TclError:
            self.bell()
        return "break"

    def keypress(self, event):
        if event.keysym in ("Return", "KP_Enter") or event.char == "=":
            return self.action("=")
        if event.keysym == "Escape":
            return self.action("close" if self.offset is not None else "AC")
        if event.char and event.char.isprintable() and not event.state & 4:
            self.insert(event.char)
            return "break"
        if event.keysym in ("Left", "Right", "Home", "End", "BackSpace", "Delete"):
            self.edit()

    def insert(self, key, keypad=False):
        self.hide_history()
        if self.committed:
            self.previous = self.answer
            chain = key in PREFIX or key in INSERT or key in ("±", "%", "!")
            if not self.entry.selection_present():
                self.replace("Ans" if chain or key.startswith(tuple("+-*/^×÷−")) else "")
        text = self.source.get()
        start = end = self.entry.index("insert")
        if self.entry.selection_present():
            start, end = self.entry.index("sel.first"), self.entry.index("sel.last")
        token = INSERT.get(key, key)
        if keypad and key in ("e", "π", "Ans", "(") and start and text[start-1] in "0123456789)π!²³%":
            token = "×" + token
        if key in PREFIX or key == "±":
            if start == end:
                start = operand_start(text[:end])
            arg = text[start:end]
            if key == "±":
                token = f"(-{arg})" if arg else "-"
            else:
                token = PREFIX[key] + "(" + arg + (")" if arg else "")
        self.entry.delete(start, end)
        self.entry.insert(start, token)
        self.entry.icursor(start + len(token))
        self.entry.xview("insert")

    def hide_history(self):
        if self.offset is not None:
            self.offset = None
            self.layout()

    def action(self, name):
        self.entry.focus_set()
        if name == "history":
            self.offset = 0 if self.offset is None else None
        elif name == "close":
            self.offset = None
        elif name == "Clear":
            self.history.clear()
        elif name == "copy":
            if self.value is not None:
                self.clipboard_clear()
                self.clipboard_append(display(self.value))
                self.copied = True
                self.after(1000, self.finish_copy)
        elif name == "2nd":
            self.second = not self.second
        elif name in ("DEG", "RAD"):
            self.degrees = name == "DEG"
            self.changed()
        elif name == "AC":
            self.previous = self.answer
            self.replace("")
            self.second = False
        elif name == "back":
            self.edit()
            self.entry.event_generate("<BackSpace>")
            return "break"
        elif name == "=":
            self.hide_history()
            self.commit()
            return "break"
        else:
            self.insert(SECOND.get(name, name) if self.second else name, keypad=True)
            return "break"
        self.layout()
        return "break"

    def finish_copy(self):
        self.copied = False
        self.layout()


def operand_start(text):
    """Find the preceding atom so that 30 followed by sin becomes sin(30)."""
    if text.endswith(")"):
        depth = 0
        for index in range(len(text)-1, -1, -1):
            depth += (text[index] == ")") - (text[index] == "(")
            if depth == 0:
                func = re.search(r"[a-zA-Z]+$", text[:index])
                return func.start() if func else index
    match = re.search(r"(?:[0-9.]+(?:[Ee][+-]?[0-9]+)?|[A-Za-z]+|π)[²³!%]*$", text)
    return match.start() if match else len(text)


if __name__ == "__main__":
    root = tk.Tk()
    root.title("PyCalc")
    root.iconphoto(True, icon("snakes", 64))
    root.geometry("480x710")
    root.minsize(370, 550)
    Calculator(root)
    root.mainloop()
