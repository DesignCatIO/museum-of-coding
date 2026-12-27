package state

import "core:testing"

@(test)
coordinates :: proc(t: ^testing.T) {
	for key, i in Order {
		b := bounds(i)
		testing.expect_value(t, hit({b.x, b.y}), key)
		testing.expect_value(t, hit({b.x+b.w, b.y+b.h}), Key.None)
		center := Point{b.x+b.w/2, b.y+b.h/2}
		for size in ([3]Point{{544, 596}, {680, 744}, {1536, 1488}}) {
			v := view(size.x, size.y)
			screen := v.origin + center*v.scale
			testing.expect_value(t, hit(local_point(v, screen)), key)
		}
	}
}

@(test)
gestures :: proc(t: ^testing.T) {
	ui: Controls
	press(&ui.calc, .D6, .D0, .Cos)
	testing.expect(t, abs(ui.calc.value-0.5) < 1e-12)
	ui.held = .Dial
	release(&ui, {620, 120})
	testing.expect_value(t, ui.calc.mode, Mode.RAD)
	press(&ui.calc, .Pi, .Cos)
	ui.held = .AC
	release(&ui, {520, 345})
	testing.expect_value(t, ui.calc.value, -1.0)
	ui.held = .Dial
	release(&ui, {530, 260})
	testing.expect_value(t, ui.calc.mode, Mode.RAD)
	ui.held = .Dial
	release(&ui, {530, 135})
	testing.expect_value(t, ui.calc.mode, Mode.DEG)
	move_focus(&ui, 1)
	move_focus(&ui, -1)
	testing.expect_value(t, ui.focus, Key.Add)
}
