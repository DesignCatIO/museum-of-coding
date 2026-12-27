use calc;
use calc::{key};
use fmt;
use types::c;

fn rgb(hex: uint) color = color {
	r = (hex >> 16): u8, g = (hex >> 8): u8, b = hex: u8, a = 255,
};

def INK = 0x193936u;
def PAPER = 0xeee9dcu;
def LIGHT = 0xfffcf2u;
def MINT = 0xc7ded0u;
def TEAL = 0x155d56u;
def AMBER = 0xffb349u;
def RED = 0x9a301bu;

fn smaller(a: int, b: int) int = if (a < b) a else b;

type anchor = enum { LEFT, CENTER, RIGHT };

// Measure at the desired size, then scale down before positioning. Each
// label is bounded by its own text box, including the long numeric readout.
fn label(f: font, s: str, b: box, px: int, side: anchor, ink: uint) void = {
	if (len(s) == 0 || b.w < 1 || b.h < 1) return;
	let buf: [128]c::char = [0...];
	const text = c::fromstr_buf(s, buf)!;
	let em = smaller(px, b.h): f32;
	let span = measure(f, text, em, 0f32).x;
	if (span > b.w: f32) {
		em *= b.w: f32 / span;
		span = measure(f, text, em, 0f32).x;
	};
	const inset = switch (side) {
	case anchor::LEFT => yield 0;
	case anchor::CENTER => yield (b.w - span: int) / 2;
	case anchor::RIGHT => yield b.w - span: int;
	};
	const pos = vec {
		x = (b.x + inset): f32,
		y = (b.y + (b.h - em: int) / 2): f32,
	};
	draw(f, text, pos, em, 0f32, rgb(ink));
};

fn strip(s: *calc::state, buf: []u8) str = {
	if (s.pending != key::NONE) {
		const op = if (s.pending == key::POW) "^" else legends[s.pending];
		if (s.err != calc::fault::NONE) {
			return fmt::bsprintf(buf, "{:.8g}  {}   |   {}",
				s.left, op, calc::message(s.err))!;
		};
		return fmt::bsprintf(buf, "{:.12g}  {}", s.left, op)!;
	};
	if (s.err != calc::fault::NONE) return calc::message(s.err);
	switch (s.last) {
	case key::NONE, key::SIGN, key::E, key::PI => return "";
	case key::ADD, key::SUB, key::MUL, key::DIV, key::POW =>
		const op = if (s.last == key::POW) "^" else legends[s.last];
		return fmt::bsprintf(buf, "{:.10g}  {}  {:.10g}  =", s.a, op, s.b)!;
	case key::SQUARE => return fmt::bsprintf(buf, "({:.12g})²", s.a)!;
	case key::ROOT => return fmt::bsprintf(buf, "√({:.12g})", s.a)!;
	case key::RECIP => return fmt::bsprintf(buf, "1 / ({:.12g})", s.a)!;
	case key::FACT => return fmt::bsprintf(buf, "{:.12g}!", s.a)!;
	case key::EXP => return fmt::bsprintf(buf, "exp({:.12g})", s.a)!;
	case => return fmt::bsprintf(buf, "{}({:.12g})", legends[s.last], s.a)!;
	};
};

@test fn operation_strip() void = {
	let s = calc::init();
	let buf: [96]u8 = [0...];
	calc::press(&s, key::EIGHT);
	calc::press(&s, key::DIV);
	assert(strip(&s, buf) == "8  ÷");
	calc::press(&s, key::ZERO);
	calc::press(&s, key::EQ);
	assert(strip(&s, buf) == "8  ÷   |   Cannot divide by zero");
	calc::press(&s, key::TWO);
	calc::press(&s, key::EQ);
	assert(strip(&s, buf) == "8  ÷  2  =");
	calc::press(&s, key::SIN);
	assert(strip(&s, buf) == "sin(4)");
	calc::press(&s, key::MODE);
	assert(strip(&s, buf) == "");
};

// Pixel mark drawn on the same grid as the header baseline.
fn mark(x: int, y: int, unit: int) void = {
	const rows: [_]uint = [
		0b11000110, 0b11000110, 0b01101100, 0b01101100,
		0b01111110, 0b11111111, 0b11011011, 0b11111111, 0b01111110,
	];
	for (let r = 0; r < len(rows): int; r += 1) {
		for (let c = 0; c < 8; c += 1) {
			if ((rows[r] & (1u << c: uint)) != 0) {
				rect(x + unit * c, y + unit * r, unit, unit, rgb(TEAL));
			};
		};
	};
};

fn readout(s: *calc::state, b: box, bold: font, mono: font) void = {
	let buf: [96]u8 = [0...];
	const head = b.y / 4;
	const u = smaller(head / 14, 4);
	mark(b.x, (head - u * 9) / 2, u);
	const name = box { x = b.x + 10*u, y = 0, w = b.w / 4, h = head };
	label(bold, "HARE / 24", name, 19, anchor::LEFT, INK);
	const mem = box { x = b.x + b.w / 3, y = 0, w = b.w * 2 / 3 - 65, h = head };
	label(mono, fmt::bsprintf(buf, "M  {:.12g}", s.memory)!, mem, 17, anchor::RIGHT, TEAL);
	const angle = box { x = b.x + b.w - 52, y = 0, w = 52, h = head };
	label(bold, mode(s), angle, 19, anchor::RIGHT, TEAL);
	const h = b.y - head - head / 3;
	rect(b.x, head, b.w, h, rgb(INK));
	const note = box { x = b.x + 14, y = head + 4, w = b.w - 28, h = h / 4 };
	label(bold, strip(s, buf), note, 20, anchor::RIGHT,
		if (s.err == calc::fault::NONE) MINT else AMBER);
	const digits = box { x = note.x, y = head + h / 4, w = note.w, h = h * 7 / 10 };
	label(mono, calc::display(s, buf), digits, 88, anchor::RIGHT, LIGHT);
};

fn paint(p: *panel, bounds: box, bold: font, mono: font) void = {
	background(rgb(PAPER));
	readout(&p.s, bounds, bold, mono);
	rect(bounds.x - 1, bounds.y - 1, bounds.w + 2, bounds.h + 2, rgb(INK));
	for (let i = 0z; i < len(grid); i += 1) {
		const b = cell(bounds, i);
		const k = grid[i];
		let paper = 0xe5e1d3u, ink = INK, size_px = 25;
		if (k <= key::DOT) {
			paper = LIGHT;
			size_px = 36;
		} else if (k == key::EQ) {
			paper = AMBER;
			size_px = 40;
		} else if (k >= key::ADD && k <= key::DIV) {
			paper = TEAL;
			ink = LIGHT;
			size_px = 36;
		} else if (k == key::CE || k == key::AC) {
			paper = 0xf5d4beu;
			ink = RED;
		} else if (k >= key::MODE) {
			paper = MINT;
			ink = TEAL;
			size_px = 22;
		} else if (k == key::SIGN || k == key::BACK || k == key::POW) {
			size_px = 30;
		};
		if (p.pressed == k) {
			paper = INK;
			ink = AMBER;
		} else if (p.hover == k) {
			paper = 0xffde9bu;
			ink = INK;
		};
		rect(b.x, b.y, b.w, b.h, rgb(paper));
		if (p.focus == k) {
			rect(b.x+3, b.y+3, b.w-6, b.h-6, rgb(ink));
			rect(b.x+5, b.y+5, b.w-10, b.h-10, rgb(paper));
		};
		const text = if (k == key::MODE) mode(&p.s) else legends[k];
		const slot = box { x = b.x+8, y = b.y+6, w = b.w-16, h = b.h-12 };
		label(bold, text, slot, size_px, anchor::CENTER, ink);
	};
};
