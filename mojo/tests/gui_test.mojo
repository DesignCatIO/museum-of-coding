from std.ffi import external_call
from std.sys import argv


def close_window(window: UInt64) raises:
    # Send WM_DELETE_WINDOW directly as these Xvfb tests run without a WM.
    # Xlib.h on Linux x86-64 defines XEvent as 24 longs. XClientMessageEvent
    # pads each int to the next 8-byte field boundary.
    var display = external_call["XOpenDisplay", UInt64](UInt64(0))
    if not display:
        raise Error("Private X server unavailable")
    var protocols = String("WM_PROTOCOLS\0")
    var delete = String("WM_DELETE_WINDOW\0")
    var event = List[UInt64](length=24, fill=0)
    event[0] = 33
    event[3] = display
    event[4] = window
    event[5] = external_call["XInternAtom", UInt64](
        display, protocols.unsafe_ptr(), Int32(0)
    )
    event[6] = 32
    event[7] = external_call["XInternAtom", UInt64](
        display, delete.unsafe_ptr(), Int32(0)
    )
    var sent = external_call["XSendEvent", Int32](
        display, window, Int32(0), Int64(0), event.unsafe_ptr()
    )
    _ = external_call["XCloseDisplay", Int32](display)
    if not sent:
        raise Error("WM_DELETE_WINDOW failed")


def command(text: String) raises:
    # Commands contain only test constants and integers (including the XID).
    var terminated = String(text, "\0")
    if external_call["system", Int32](terminated.unsafe_ptr()) != 0:
        raise Error(String("GUI check failed: ", text))


def keys(window: UInt64, names: String) raises:
    command(
        String(
            "test $(xdotool getwindowfocus) = ",
            window,
            " && xdotool key --delay 90 ",
            names,
        )
    )


def click(window: UInt64, x: Int, y: Int) raises:
    command(
        String(
            "xdotool mousemove --window ",
            window,
            " ",
            x,
            " ",
            y,
            " sleep .08 mousedown 1 sleep .12 mouseup 1 sleep .10",
        )
    )


def expect(window: UInt64, mode: String, state: String) raises:
    command(
        String(
            "sleep .15 && xdotool getwindowname ",
            window,
            " | grep -Fx 'Mantissa  |  ",
            mode,
            "  |  ",
            state,
            "'",
        )
    )


def main() raises:
    var window = UInt64(Int(argv()[1]))
    command(
        String(
            "xdotool windowmove ", window, " 10 10 windowfocus --sync ", window
        )
    )
    command(String("xdotool getwindowgeometry ", window, " | grep -F 772x666"))
    expect(window, "DEG", "0")
    keys(window, "2 plus 3 asterisk 4 Return")
    expect(window, "DEG", "14")
    keys(window, "1 slash 7 Return")
    expect(window, "DEG", "0.142857142857")
    keys(window, "asterisk 7 Return")
    expect(window, "DEG", "1")
    click(window, 69, 283)  # sin
    keys(window, "3 0 parenright Return")
    expect(window, "DEG", "0.5")
    click(window, 175, 595)  # RAD
    keys(window, "c o s parenleft p i parenright Return")
    expect(window, "RAD", "-1")
    keys(window, "1 slash 0 Return")
    expect(window, "RAD", "Division by zero")
    keys(window, "BackSpace 2 Return")
    expect(window, "RAD", "0.5")
    keys(window, "1 e 3 0 9 Return")
    expect(window, "RAD", "Overflow")
    keys(window, "Escape a n s Return")
    expect(window, "RAD", "0.5")
    close_window(window)
