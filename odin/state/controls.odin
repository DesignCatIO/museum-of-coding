package state

Width :: 680
Height :: 744
Dial_X :: 578
Dial_Y :: 163

Point :: [2]f32
Box :: struct { x, y, w, h: f32 }
View :: struct { origin: Point, scale: f32 }

// raylib's GetMousePosition and GetScreenWidth/Height use screen coordinates.
// Keep them in that same space even when the framebuffer is twice as dense.
view :: proc(w, h: f32) -> View {
	s := min(w/Width, h/Height)
	return {{(w - Width*s)/2, (h - Height*s)/2}, s}
}

local_point :: proc(v: View, p: Point) -> Point {
	return (p - v.origin) / v.scale
}

Order := [?]Key{
	.Dial, .MC, .MR, .MS, .MSub, .MAdd,
	.Sin, .Cos, .Tan, .Back, .CE, .AC,
	.Asin, .Acos, .Atan, .Pow, .Recip, .Root,
	.Ln, .Log, .D7, .D8, .D9, .Div,
	.Exp, .Square, .D4, .D5, .D6, .Mul,
	.Pi, .Fact, .D1, .D2, .D3, .Sub,
	.Euler, .Sign, .D0, .Point, .Equal, .Add,
}

bounds :: proc(index: int) -> Box {
	if index == 0 { return {506, 76, 144, 150} }
	x := 33 + 104 * f32(index % 6)
	if index < 6 { return {x, 252, 94, 41} }
	return {x, 317 + 66*f32(index/6-1), 94, 56}
}

hit :: proc(p: Point) -> Key {
	for key, i in Order {
		b := bounds(i)
		if p.x >= b.x && p.x < b.x+b.w && p.y >= b.y && p.y < b.y+b.h {
			return key
		}
	}
	return .None
}

dial_target :: proc(p: Point, mode: Mode) -> Mode {
	if p.x < Dial_X-8 { return .DEG }
	if p.x > Dial_X+8 { return .RAD }
	return .RAD if mode == .DEG else .DEG
}

Controls :: struct {
	calc:               Calc,
	held, hover, focus: Key,
}

release :: proc(ui: ^Controls, p: Point) {
	held := ui.held
	ui.held = .None
	if held == .None || held != hit(p) { return }
	if held == .Dial && dial_target(p, ui.calc.mode) == ui.calc.mode { return }
	apply(&ui.calc, held)
}

move_focus :: proc(ui: ^Controls, delta: int) {
	for key, i in Order {
		if key == ui.focus {
			ui.focus = Order[(i+delta) %% len(Order)]
			return
		}
	}
	ui.focus = Order[0]
}
