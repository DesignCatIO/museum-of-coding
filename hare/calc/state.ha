use fmt;
use strconv;
use strings;

// The first ten values match decimal digits.
export type key = enum {
	ZERO, ONE, TWO, THREE, FOUR, FIVE, SIX, SEVEN, EIGHT, NINE,
	DOT, SIGN, BACK, CE, AC, EQ, ADD, SUB, MUL, DIV, POW,
	SQUARE, ROOT, RECIP, FACT, PI, E, LN, LOG, EXP,
	SIN, COS, TAN, ASIN, ACOS, ATAN, MODE, STORE, RECALL, SWAP,
	NONE,
};

export type state = struct {
	value: f64,
	memory: f64,
	rad: bool,
	left: f64,
	pending: key,
	waiting: bool,
	err: fault,
	// Only a live edit has a nonempty decimal buffer.
	entry: [15]u8,
	used: size,
	negative: bool,
	// Last completed calculation, for the strip when nothing is pending.
	last: key,
	a: f64,
	b: f64,
};

export fn init() state = state { pending = key::NONE, last = key::NONE, ... };

fn editing(s: *state) str = strings::fromutf8(s.entry[..s.used])!;

export fn display(s: *state, buf: []u8) str = {
	if (s.used == 0) return fmt::bsprintf(buf, "{:.12g}", s.value)!;
	return fmt::bsprintf(buf, "{}{}", if (s.negative) "-" else "", editing(s))!;
};

fn set(s: *state, x: f64) void = {
	s.used = 0;
	s.negative = false;
	s.waiting = false;
	s.value = x;
};

fn edit(s: *state, k: key) (void | !fault) = {
	switch (k) {
	case key::BACK =>
		if (s.used == 0) return;
		s.used -= 1;
		if (s.used == 0) return set(s, 0f64);
	case key::SIGN =>
		if (s.value != 0f64) s.negative = !s.negative;
	case key::DOT =>
		if (strings::contains(editing(s), ".")) return;
		if (s.used == 0) {
			s.entry[0] = '0';
			s.used += 1;
		};
		if (s.used == len(s.entry)) return fault::INPUT_FULL;
		s.entry[s.used] = '.';
		s.used += 1;
	case =>
		if (s.used == len(s.entry)) return fault::INPUT_FULL;
		if (s.used == 1 && s.entry[0] == '0') s.used = 0;
		s.entry[s.used] = '0' + k: u8;
		s.used += 1;
	};
	const x = strconv::stof64(editing(s))!;
	if (x == 0f64) s.negative = false;
	s.value = if (s.negative) -x else x;
	s.waiting = false;
	s.last = key::NONE;
};

// Evaluate before changing operands. A fault leaves the entire calculation
// available for correction, including any editable digits and pending key.
fn step(s: *state, k: key) (void | !fault) = {
	switch (k) {
	case key::AC =>
		const (rad, memory) = (s.rad, s.memory);
		*s = init();
		s.rad = rad;
		s.memory = memory;
	case key::CE =>
		set(s, 0f64);
		s.last = key::NONE;
	case key::MODE =>
		s.rad = !s.rad;
		// A previous trig result used the old unit.
		if (s.last >= key::SIN && s.last <= key::ATAN) s.last = key::NONE;
	case key::STORE => s.memory = s.value;
	case key::RECALL, key::SWAP =>
		const x = s.value;
		set(s, s.memory);
		if (k == key::SWAP) s.memory = x;
		s.last = key::NONE;
	case key::ZERO, key::ONE, key::TWO, key::THREE, key::FOUR,
		key::FIVE, key::SIX, key::SEVEN, key::EIGHT, key::NINE,
		key::DOT, key::BACK =>
		return edit(s, k);
	case key::ADD, key::SUB, key::MUL, key::DIV, key::POW, key::EQ =>
		if (s.pending != key::NONE && !s.waiting) {
			const result = binary(s.pending, s.left, s.value)?;
			s.last = s.pending;
			s.a = s.left;
			s.b = s.value;
			set(s, result);
		} else if (k == key::EQ && s.waiting) {
			return;
		};
		set(s, s.value);
		s.left = s.value;
		s.pending = if (k == key::EQ) key::NONE else k;
		s.waiting = k != key::EQ;
	case key::NONE => void;
	case =>
		if (k == key::SIGN && s.used != 0) return edit(s, k);
		const result = unary(k, s.value, s.rad)?;
		s.last = k;
		s.a = s.value;
		set(s, result);
	};
};

export fn press(s: *state, k: key) void = {
	if (s.err != fault::NONE && s.err != fault::INPUT_FULL &&
			(k <= key::NINE || k == key::DOT)) {
		set(s, 0f64);
	};
	s.err = match (step(s, k)) {
	case void => yield fault::NONE;
	case let err: !fault => yield err;
	};
};
