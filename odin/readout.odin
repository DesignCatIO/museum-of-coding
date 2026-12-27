package main

import "core:fmt"
import rl "vendor:raylib"
import s "state"

names := #partial [s.Key]string{
	.D0="0", .D1="1", .D2="2", .D3="3", .D4="4",
	.D5="5", .D6="6", .D7="7", .D8="8", .D9="9",
	.Point=".", .Sign="±", .Back="⌫", .CE="CE", .AC="AC",
	.Add="+", .Sub="−", .Mul="×", .Div="÷", .Pow="xʸ", .Equal="=",
	.Sin="sin", .Cos="cos", .Tan="tan", .Asin="sin⁻¹", .Acos="cos⁻¹", .Atan="tan⁻¹",
	.Square="x²", .Root="√x", .Recip="1/x", .Fact="x!", .Ln="ln", .Log="log",
	.Exp="eˣ", .Pi="π", .Euler="e",
	.MC="MC", .MR="MR", .MS="MS", .MSub="M−", .MAdd="M+",
}

faults := #partial [s.Fault]string{
	.Divide="Division by zero", .Domain="Outside real domain",
	.Pole="Tangent undefined", .Factorial="Use an integer from 0 to 166",
	.Range="Numeric range exceeded", .Angle="Angle too large", .Full="14 digits maximum",
}

op :: proc(k: s.Key) -> string {
	if k == .Pow { return "^" }
	return names[k]
}

status :: proc(c: ^s.Calc) -> string {
	if c.fault != .OK { return faults[c.fault] }
	if c.pending != .None { return fmt.tprintf("%s  %s", s.number(c.left), op(c.pending)) }
	t := c.last
	if t.key == .None { return "" }
	if t.key >= .Add && t.key <= .Pow {
		return fmt.tprintf("%s %s %s =", s.number(t.a), op(t.key), s.number(t.b))
	}
	angle := ""
	if t.key >= .Sin && t.key <= .Tan {
		angle = "°" if t.mode == .DEG else " rad"
	}
	x := s.number(t.a)
	#partial switch t.key {
	case .Root: return fmt.tprintf("√(%s)", x)
	case .Square: return fmt.tprintf("(%s)²", x)
	case .Recip: return fmt.tprintf("1 / (%s)", x)
	case .Fact: return fmt.tprintf("%s!", x)
	case .Exp: return fmt.tprintf("exp(%s)", x)
	case .Asin, .Acos, .Atan: return fmt.tprintf("%s(%s)  %v", names[t.key], x, t.mode)
	}
	return fmt.tprintf("%s(%s%s)", names[t.key], x, angle)
}

// Seven bars, clockwise from the top and finishing with the middle bar.
// An extra stroke makes the exponent sign distinct from a digit.
masks := [10]u16{0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f}
bars := [8][2]s.Point{
	{{3, 0}, {23, 0}}, {{26, 3}, {26, 25}},
	{{26, 31}, {26, 53}}, {{23, 56}, {3, 56}},
	{{0, 53}, {0, 31}}, {{0, 25}, {0, 3}},
	{{3, 28}, {23, 28}}, {{13, 17}, {13, 39}},
}

light := rl.Color{255, 190, 88, 255}
glow := rl.Color{255, 118, 29, 38}

cell :: proc(ch: byte, at: s.Point, scale: f32) {
	mask: u16
	switch ch {
	case '0' ..= '9': mask = masks[ch-'0']
	case '-': mask = 0x40
	case '+': mask = 0xc0
	case 'e': mask = 0x79
	}
	for bar, i in bars {
		lit := mask & (1 << uint(i)) != 0
		if !lit && i == 7 { continue }
		a, b := at + bar[0]*scale, at + bar[1]*scale
		if lit {
			rl.DrawLineEx(a, b, 13*scale, glow)
			rl.DrawLineEx(a, b, 8*scale, glow)
			rl.DrawLineEx(a, b, 5*scale, light)
		} else {
			rl.DrawLineEx(a, b, 5*scale, {48, 41, 31, 255})
		}
	}
}

readout :: proc(font: rl.Font, c: ^s.Calc) {
	box(29, 75, 466, 154, 13, {255, 251, 234, 255})
	box(29, 74, 466, 153, 13, {90, 91, 82, 255})
	box(31, 76, 462, 149, 12, ink)
	box(38, 83, 448, 135, 7, {9, 13, 15, 255})
	box(41, 86, 442, 129, 5, {26, 26, 22, 255})
	box(42, 87, 440, 35, 4, {35, 34, 27, 255})

	caption := status(c)
	color := light
	if c.fault != .OK {
		color = {255, 121, 77, 255}
		caption = fmt.tprintf("ERR   %s", faults[c.fault])
	}
	label(font, caption, 56, 104, 21, 340, color, 0)
	label(font, "DEG" if c.mode == .DEG else "RAD", 442, 104, 19, 56, light, 0.5, 1)
	value := s.display(c)
	count := 0
	for ch in value {
		if ch != '.' { count += 1 }
	}
	slots := max(count, 10)
	scale := 409.0 / (41 * f32(slots))
	y := 166 - 28 * scale
	index := 0
	for i in 0 ..< slots {
		x := 61 + 41 * f32(i)*scale
		ch: byte
		if i >= slots-count {
			ch = value[index]
			index += 1
		}
		cell(ch, {x,y}, scale)
		if index < len(value) && value[index] == '.' {
			p := s.Point{x+33.5*scale,y+55*scale}
			rl.DrawCircleV(p, 6*scale, glow)
			rl.DrawCircleV(p, 3*scale, light)
			index += 1
		}
	}
}
