package main

import "core:math"
import "core:strings"
import rl "vendor:raylib"
import s "state"

ink    := rl.Color{30, 42, 45, 255}
teal   := rl.Color{49, 77, 83, 255}
ivory  := rl.Color{247, 241, 222, 255}
orange := rl.Color{245, 90, 35, 255}
etched := rl.Color{82, 91, 87, 255}

load_font :: proc() -> rl.Font {
	codes: [128]rune
	n := 0
	for ch in ' ' ..= '~' {
		codes[n] = ch
		n += 1
	}
	for ch in "±⌫−×÷ʸ⁻¹²√ˣπ°" {
		codes[n] = ch
		n += 1
	}
	f := rl.LoadFontEx("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", 64, &codes[0], i32(n))
	assert(rl.IsFontValid(f) && f.texture.id != rl.GetFontDefault().texture.id)
	for ch, i in codes[:n] {
		assert(rl.GetGlyphIndex(f, ch) == i32(i))
	}
	rl.SetTextureFilter(f.texture, .BILINEAR)
	return f
}

label :: proc(f: rl.Font, text: string, x, y, size, max_width: f32, color: rl.Color,
              align: f32 = 0.5, spacing: f32 = 0) {
	if text == "" { return }
	c := strings.clone_to_cstring(text, context.temp_allocator)
	h := size
	width := rl.MeasureTextEx(f, c, h, spacing).x
	if width > max_width {
		h *= max_width/width
		width = rl.MeasureTextEx(f, c, h, spacing).x
	}
	rl.DrawTextEx(f, c, {math.round(x-align*width), math.round(y-h/2)}, h, spacing, color)
}

box :: proc(x, y, w, h, radius: f32, color: rl.Color) {
	rl.DrawRectangleRounded({x,y,w,h}, 2*radius/min(w,h), 7, color)
}

bolt :: proc(p: s.Point) {
	rl.DrawCircleV(p+{0,1}, 6.5, ivory)
	rl.DrawCircleV(p, 6.5, etched)
	rl.DrawCircleGradient(p, 5.5, ivory, {164, 159, 142, 255})
	rl.DrawLineEx(p-{3,-3}, p+{3,-3}, 1.6, etched)
}

dial :: proc(f: rl.Font, ui: ^s.Controls, mouse: s.Point) {
	center := s.Point{s.Dial_X, s.Dial_Y}
	mode := ui.calc.mode
	if ui.held == .Dial && ui.hover == .Dial { mode = s.dial_target(mouse, mode) }
	accent := rl.Color{177, 56, 15, 255}
	label(f, "DEG", 533, 86, 18, 47, accent if mode == .DEG else etched)
	label(f, "RAD", 623, 86, 18, 47, accent if mode == .RAD else etched)
	for i in -6 ..= 6 {
		a := f32(i) * math.PI/18
		dir := s.Point{math.sin(a), -math.cos(a)}
		length: f32 = 6
		color := etched
		if abs(i) == 4 {
			length = 13
			if (i < 0) == (mode == .DEG) { color = accent }
		}
		rl.DrawLineEx(center+dir*53, center+dir*(53+length), 2, color)
	}
	rl.DrawCircleV(center+{1,4}, 48, {66, 63, 51, 100})
	rl.DrawCircleV(center, 49, ink)
	rl.DrawCircleV(center, 47, orange if ui.focus == .Dial else etched)
	rl.DrawCircleV(center, 45, ink)
	for i in 0 ..< 56 {
		a := f32(i) * math.TAU/56
		dir := s.Point{math.sin(a), math.cos(a)}
		rl.DrawLineEx(center+dir*39, center+dir*45, 2, {101, 115, 115, 255})
	}
	rl.DrawCircleV(center, 39, {20, 25, 27, 255})
	rl.DrawCircleV(center, 37, {119, 132, 129, 255})
	rl.DrawCircleGradient(center, 36, {77, 92, 94, 255}, ink)
	if ui.hover == .Dial { rl.DrawCircleV(center, 36, {255,255,255,18}) }
	dir := s.Point{0.6428 if mode == .RAD else -0.6428, -0.7660}
	rl.DrawLineEx(center+dir*9, center+dir*38, 9, ink)
	rl.DrawLineEx(center+dir*10, center+dir*38, 5, orange)
}

keycap :: proc(f: rl.Font, key: s.Key, b: s.Box, ui: ^s.Controls) {
	face, text := teal, ivory
	size: f32 = 25
	if key <= .Point {
		face, text, size = ivory, ink, 33
	} else if key >= .MC {
		face, text, size = {184, 194, 185, 255}, ink, 21
	} else if key == .Equal {
		face, text, size = orange, ink, 35
	} else if key >= .Add && key <= .Div {
		face, size = ink, 34
	} else if key == .AC {
		face, size = {174, 56, 21, 255}, 24
	} else if key == .Back || key == .CE {
		face, size = {116, 81, 60, 255}, 24
	} else if key >= .Asin && key <= .Atan {
		text = {174, 229, 216, 255}
	}
	x, y, w, h := b.x, b.y, b.w, b.h
	if ui.focus == key {
		box(x-4, y-4, w+8, h+8, 11, {22, 155, 168, 255})
	}
	box(x-1, y, w+2, h+2, 9, {55, 52, 45, 140})
	box(x, y, w, h, 8, {22, 28, 28, 255})
	depth: f32 = 5
	if key >= .MC { depth = 3 }
	if ui.hover == key && ui.held == key {
		y += depth-1
		h -= depth-1
		depth = 1
	}
	box(x+1, y+1, w-2, h-2, 7, face)
	box(x+1, y+1, w-2, h-2, 7, {0, 0, 0, 90})
	box(x+1, y+1, w-2, h-depth-1, 7, face)
	box(x+1, y+1, w-2, h-depth-1, 7, {255,255,255,82})
	box(x+1, y+3, w-2, h-depth-3, 6, face)
	if ui.hover == key { box(x+1, y+1, w-2, h-depth-1, 7, {255,255,255,28}) }
	label(f, names[key], x+w/2, y+(h-depth)/2, size, w-14, text)
}

panel :: proc(f: rl.Font, ui: ^s.Controls, p: s.Point) {
	// Outer case, inset faceplate and four countersunk fasteners.
	box(0, 0, 680, 744, 22, {122, 121, 108, 255})
	box(2, 1, 676, 735, 20, ivory)
	box(4, 5, 672, 730, 18, {216, 212, 193, 255})
	rl.DrawRectangleGradientV(5, 25, 670, 684, {222, 219, 202, 255}, {205, 202, 184, 255})
	for p0 in ([4]s.Point{{19,20},{661,20},{19,718},{661,718}}) { bolt(p0) }

	for i in 0 ..< 3 {
		x := 41 + f32(i)*10
		rl.DrawLineEx({x,54}, {x+11,29}, 7, orange)
	}
	label(f, "ODIN", 88, 41, 37, 132, ink, 0, 4)
	rl.DrawLineEx({225,29}, {225,54}, 2, etched)
	label(f, "SCIENTIFIC", 245, 42, 19, 166, etched, 0, 2)
	for i in 0 ..< 8 {
		x := 439 + 12*f32(i)
		box(x, 33, 5, 20, 2, ivory)
		box(x, 32, 5, 20, 2, etched)
	}
	label(f, "SC-26", 594, 41, 24, 100, ink, 0.5, 2)

	readout(f, &ui.calc)
	dial(f, ui, p)
	box(28, 243, 624, 61, 11, ivory)
	box(28, 242, 624, 61, 11, {128, 134, 120, 255})
	box(29, 244, 622, 59, 10, {161, 165, 151, 255})
	label(f, "MEM", 94, 273, 18, 64, ink, 0.5, 1)
	rl.DrawCircleV({53,273}, 7, ink)
	rl.DrawCircleV({53,273}, 5, orange if ui.calc.stored else etched)
	for key, i in s.Order {
		if key != .Dial { keycap(f, key, s.bounds(i), ui) }
	}
}
