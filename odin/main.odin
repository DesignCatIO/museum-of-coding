package main

import "core:fmt"
import "core:os"
import rl "vendor:raylib"
import s "state"

character :: proc(ch: rune) -> s.Key {
	switch ch {
	case '0' ..= '9': return s.Key(int(s.Key.D0) + int(ch-'0'))
	case '.', ',': return .Point
	case '+': return .Add
	case '-': return .Sub
	case '*': return .Mul
	case '/': return .Div
	case '^': return .Pow
	case '=': return .Equal
	case '!': return .Fact
	case 'p', 'P': return .Pi
	case 'e', 'E': return .Euler
	case 'c', 'C': return .AC
	case 'r', 'R': return .Dial
	case 'n', 'N': return .Sign
	}
	return .None
}

keyboard :: proc(ui: ^s.Controls) {
	// Keep ordering between printable and control keys when several arrive
	// during the same frame. Only the character queue produces digits.
	for k := rl.GetKeyPressed(); k != .KEY_NULL; k = rl.GetKeyPressed() {
		key: s.Key
		#partial switch k {
		case .ENTER, .KP_ENTER: key = .Equal
		case .ESCAPE: key = .AC
		case .BACKSPACE: key = .Back
		case .DELETE: key = .CE
		case .F9: key = .Sign
		case .TAB:
			reverse := rl.IsKeyDown(.LEFT_SHIFT) || rl.IsKeyDown(.RIGHT_SHIFT)
			s.move_focus(ui, -1 if reverse else 1)
		case .LEFT, .RIGHT:
			if ui.focus == .Dial {
				target: s.Mode = .DEG if k == .LEFT else .RAD
				if ui.calc.mode != target { key = .Dial }
			} else {
				s.move_focus(ui, -1 if k == .LEFT else 1)
			}
		case .UP, .DOWN: s.move_focus(ui, -6 if k == .UP else 6)
		case .SPACE:
			_ = rl.GetCharPressed()
			key = ui.focus
		case .APOSTROPHE ..= .GRAVE, .KP_0 ..= .KP_ADD, .KP_EQUAL:
			key = character(rl.GetCharPressed())
		}
		if key != .None {
			ui.focus = key
			s.apply(&ui.calc, key)
		}
	}
	for ch := rl.GetCharPressed(); ch != 0; ch = rl.GetCharPressed() {
		if key := character(ch); key != .None {
			ui.focus = key
			s.apply(&ui.calc, key)
		}
	}
	if rl.IsKeyPressedRepeat(.BACKSPACE) { s.apply(&ui.calc, .Back) }
}

input :: proc(ui: ^s.Controls, p: s.Point) {
	if !rl.IsWindowFocused() {
		ui.hover, ui.held = .None, .None
		return
	}
	hover := s.hit(p)
	if hover != ui.hover {
		rl.SetMouseCursor(.DEFAULT if hover == .None else .POINTING_HAND)
		ui.hover = hover
	}
	if rl.IsMouseButtonPressed(.LEFT) { ui.held, ui.focus = hover, .None }
	if rl.IsMouseButtonReleased(.LEFT) { s.release(ui, p) }
	keyboard(ui)
}

main :: proc() {
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .WINDOW_HIGHDPI, .MSAA_4X_HINT})
	rl.InitWindow(s.Width, s.Height, "Odin SC-26")
	if !rl.IsWindowReady() {
		fmt.eprintln("Unable to open the calculator window")
		os.exit(1)
	}
	defer rl.CloseWindow()
	rl.SetExitKey(.Q)
	rl.SetWindowMinSize(544, 596)
	rl.SetTargetFPS(60)
	font := load_font()
	defer rl.UnloadFont(font)

	ui: s.Controls
	first := true
	for !rl.WindowShouldClose() {
		defer free_all(context.temp_allocator)
		v := s.view(f32(rl.GetScreenWidth()), f32(rl.GetScreenHeight()))
		if v.scale <= 0 { continue }
		p := s.local_point(v, rl.GetMousePosition())
		before := ui.calc
		input(&ui, p)
		if first || ui.calc != before {
			c := &ui.calc
			rl.SetWindowTitle(fmt.ctprintf("Odin SC-26 | %v | %s | %s", c.mode, s.display(c), status(c)))
			first = false
		}
		rl.BeginDrawing()
		rl.ClearBackground(ink)
		rl.BeginMode2D({offset = v.origin, zoom = v.scale})
		panel(font, &ui, p)
		rl.EndMode2D()
		rl.EndDrawing()
	}
}
