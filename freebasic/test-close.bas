' Private Xvfb has no window manager. Send the normal close protocol directly.
#include "X11/Xlib.bi"
#inclib "X11"
dim target as culong = valuint(command(1))
if target = 0 then end 1
dim conn as Display ptr = XOpenDisplay(0)
if conn = 0 then end 1
dim msg as XEvent
with msg.xclient
    .type = ClientMessage
    .window = target
    .message_type = XInternAtom(conn, "WM_PROTOCOLS", 0)
    .format = 32
    .data.l(0) = XInternAtom(conn, "WM_DELETE_WINDOW", 0)
end with
if XSendEvent(conn, target, 0, 0, @msg) = 0 then end 1
XCloseDisplay(conn)
