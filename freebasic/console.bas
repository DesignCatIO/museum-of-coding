#include "fbgfx.bi"
#include "engine.bi"
#include "panel.bi"

function keyIndex(byref ev as fb.event, byval focus as integer) as integer
    dim as string action
    select case ev.ascii
    case 48 to 57,43,45,42,47,94,46,61
        action = chr(ev.ascii)
    case 32
        return focus
    case else
        select case ev.scancode
        case fb.SC_ESCAPE
            action = "AC"
        case fb.SC_ENTER
            action = "="
        case fb.SC_BACKSPACE
            action = "DEL"
        case fb.SC_DELETE
            action = "CE"
        case fb.SC_F1
            action = "2ND"
        case fb.SC_F2
            action = "MODE"
        case fb.SC_F9
            action = "NEG"
        end select
    end select
    for i as integer = 1 to 35
        if action = caps(i).action then return i
    next
    return 0
end function

function navigate(byval focus as integer, byval sc as integer) as integer
    dim as integer delta
    select case sc
    case fb.SC_TAB, fb.SC_RIGHT
        delta = 1
    case fb.SC_LEFT
        delta = -1
    case fb.SC_UP
        delta = -7
    case fb.SC_DOWN
        delta = 7
    end select
    return 1 + (focus - 1 + delta + 35) mod 35
end function

if environ("VECTOR_SCALE") = "3" then zoom = 3
screencontrol fb.SET_DRIVER_NAME, "X11"
screenres panelWidth*zoom,panelHeight*zoom,32,,fb.GFX_WINDOWED
if screenptr = 0 then
    print "Cannot open GfxLib X11 window. Check DISPLAY."
    end 1
end if
setup()

dim as Calculator machine
dim as fb.event ev
dim as integer focus = 33, hover, clicked, held, heldScan
dim as boolean dirty = true

do
    while screenevent(@ev)
        select case ev.type
        case fb.EVENT_WINDOW_CLOSE
            end
        case fb.EVENT_KEY_PRESS
            if ev.scancode = fb.SC_F10 then end
            dim as integer idx = keyIndex(ev,focus)
            if idx then
                focus = idx
                held = idx
                heldScan = ev.scancode
                press(machine,caps(idx).action)
            else
                focus = navigate(focus,ev.scancode)
            end if
        case fb.EVENT_KEY_RELEASE
            if ev.scancode = heldScan then held = 0
        case fb.EVENT_MOUSE_ENTER, fb.EVENT_WINDOW_GOT_FOCUS
            dim as integer mx, my
            if getmouse(mx,my) = 0 then hover = keyAt(mx\zoom, my\zoom)
        case fb.EVENT_MOUSE_MOVE
            hover = keyAt(ev.x\zoom, ev.y\zoom)
            if clicked <> hover then clicked = 0
        case fb.EVENT_MOUSE_BUTTON_PRESS, fb.EVENT_MOUSE_DOUBLE_CLICK
            ' On X11, GfxLib substitutes a double-click event for the second press.
            if ev.button = fb.BUTTON_LEFT then
                clicked = hover
                if clicked then focus = clicked
            end if
        case fb.EVENT_MOUSE_BUTTON_RELEASE
            if ev.button = fb.BUTTON_LEFT then
                if clicked andalso clicked = hover then press(machine,caps(clicked).action)
                clicked = 0
            end if
        case fb.EVENT_MOUSE_EXIT, fb.EVENT_WINDOW_LOST_FOCUS
            clicked = 0
            hover = 0
            held = 0
        case else
            continue while
        end select
        dirty = true
    wend
    if dirty then
        renderPanel(machine,focus,hover,iif(clicked,clicked,held))
        dirty = false
    end if
    sleep 15,1
loop
