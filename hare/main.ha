use calc;
use calc::{key};
use fmt;
use types::c;

type panel = struct {
	s: calc::state,
	focus: key,
	hover: key,
	pressed: key,
	until: f64,
};

fn mode(s: *calc::state) str = if (s.rad) "RAD" else "DEG";

fn activate(p: *panel, k: key) void = {
	if (k == key::NONE) return;
	p.focus = k;
	p.pressed = k;
	p.until = now() + 0.13;
	calc::press(&p.s, k);

	// Mirror the readout for desktop window lists.
	let value: [32]u8 = [0...], title: [192]u8 = [0...];
	let buf: [192]c::char = [0...];
	const caption = fmt::bsprintf(title, "Hare 24  |  {} {}  |  M {:.12g}  {}",
		calc::display(&p.s, value), mode(&p.s), p.s.memory,
		calc::message(p.s.err))!;
	window_title(c::fromstr_buf(caption, buf)!);
};

fn input(p: *panel, bounds: box) void = {
	p.hover = hit(bounds, mouse_x(), mouse_y());
	if (clicked(0)) activate(p, p.hover);
	let shift = down(340) || down(344);
	for (let code = next_key(); code != 0; code = next_key()) {
		// Shift can arrive and be released between successive frames.
		if (code == 340 || code == 344) shift = true;
		activate(p, shortcut(code, shift, &p.focus));
	};
	if (now() >= p.until) p.pressed = key::NONE;
};

fn face(path: str) font = {
	const extra: [_]int = ['±', '⌫', '−', '×', '÷', 'ʸ', '²', '√', 'π', 'ˣ', '↔'];
	let codes: [128]int = [0...];
	for (let i = 0; i < 95; i += 1) codes[i] = 32 + i;
	codes[95..95 + len(extra)] = extra[..];
	const f = load(c::nulstr(path), 80, &codes[0], 95 + len(extra): int);
	assert(f.base == 80 && f.atlas.id != 0, "Install ttf-dejavu");
	filter(f.atlas, 1); // TEXTURE_FILTER_BILINEAR
	return f;
};

export fn main() void = {
	log_level(4); // LOG_WARNING
	flags(4); // FLAG_WINDOW_RESIZABLE
	open_window(520, 724, c::nulstr("Hare 24  |  0 DEG  |  M 0\0"));
	assert(ready(), "raylib could not open a window");
	defer close_window();
	minimum(MIN_WIDTH, MIN_HEIGHT);
	exit_key('Q');
	target_fps(60);
	const bold = face("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf\0");
	defer unload(bold);
	const mono = face("/usr/share/fonts/TTF/DejaVuSansMono.ttf\0");
	defer unload(mono);

	let p = panel { s = calc::init(), focus = key::ZERO, ... };
	for (!finished()) {
		const bounds = pad(width(), height());
		input(&p, bounds);
		begin();
		paint(&p, bounds, bold, mono);
		end();
	};
};
