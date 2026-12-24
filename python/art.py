"""Small, resolution-independent drawings for the Tk canvas."""

from functools import lru_cache
from math import pi, sin

from PIL import Image, ImageDraw, ImageTk

INK = "#101d32"
BODY = "#edf2f8"
GOLD = "#ffda57"
BLUE = "#2567cf"


def finish(image, width, height):
    return ImageTk.PhotoImage(image.resize((width, height), Image.Resampling.LANCZOS))


@lru_cache(maxsize=128)
def tile(width, height, radius, fill, shadow=None):
    """Render a rounded face and a shallow lower edge at four times its size."""
    w, h = width * 4, height * 4
    image = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(image)
    if shadow:
        draw.rounded_rectangle((0, 4, w - 1, h - 1), radius * 4, shadow)
        h -= 6
    draw.rounded_rectangle((0, 0, w - 1, h - 1), radius * 4, fill)
    return finish(image, width, height)


@lru_cache(maxsize=48)
def icon(name, size, color="#d9e6f8"):
    image = Image.new("RGBA", (120, 120))
    draw = ImageDraw.Draw(image)

    def stroke(*points):
        draw.line(points, fill=color, width=9, joint="curve")

    match name:
        case "snakes":
            for fill in ("#529fff", GOLD):
                draw.rounded_rectangle((30, 2, 89, 57), 17, fill)
                draw.rounded_rectangle((2, 32, 63, 88), 19, fill)
                draw.rectangle((26, 32, 65, 54), fill)
                draw.rectangle((29, 27, 60, 31), (0, 0, 0, 0))
                draw.rounded_rectangle((25, 58, 66, 89), 15, (0, 0, 0, 0))
                draw.rectangle((25, 75, 56, 90), (0, 0, 0, 0))
                draw.ellipse((43, 11, 52, 20), INK)
                image = image.transpose(Image.Transpose.ROTATE_180)
                draw = ImageDraw.Draw(image)
        case "copy":
            draw.rounded_rectangle((40, 39, 103, 108), 13, outline=color, width=9)
            stroke((25, 80), (19, 76), (16, 69), (16, 25), (20, 17),
                   (28, 14), (70, 14), (77, 17), (81, 24))
        case "history":
            draw.arc((12, 12, 108, 108), 192, 502, fill=color, width=9)
            stroke((9, 22), (10, 51), (39, 49))
            stroke((60, 31), (60, 61), (79, 74))
        case "back":
            stroke((7, 60), (39, 23), (101, 23), (110, 32), (110, 88),
                   (101, 97), (39, 97), (7, 60))
            stroke((55, 44), (86, 76))
            stroke((55, 76), (86, 44))
        case "check":
            stroke((15, 62), (47, 91), (104, 28))
        case "close":
            stroke((27, 27), (93, 93))
            stroke((27, 93), (93, 27))
    return finish(image, size, size)


@lru_cache(maxsize=8)
def wave(width, height):
    """Sample a family of sine curves. The gold point sits on the leading trace."""
    w, h = 3 * width, 3 * height
    image = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(image)

    def y(t, line):
        envelope = sin(pi * t) ** 1.35
        phase = 3.9 * pi * t - 0.48 + line * 0.115
        return h * (0.52 - 0.41 * envelope * sin(phase))

    for line in reversed(range(10)):
        color = (84, 172, 255, 255) if not line else (64, 147, 255, 145 - 10 * line)
        draw.line([(x, y(x / w, line)) for x in range(w)], color, 6 if not line else 3)
    x = w * .67
    cy = y(.67, 0)
    for r, fill in ((25, "#514939"), (13, GOLD)):
        draw.ellipse((x - r, cy - r, x + r, cy + r), fill)
    return finish(image, width, height)
