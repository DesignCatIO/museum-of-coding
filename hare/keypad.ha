use calc::{key};

def MIN_WIDTH = 380;
def MIN_HEIGHT = 536;
def COLS = 5;
def ROWS = 8;

const grid: [COLS * ROWS]key = [
	key::SIN, key::COS, key::TAN, key::LN, key::LOG,
	key::ASIN, key::ACOS, key::ATAN, key::PI, key::E,
	key::SQUARE, key::ROOT, key::RECIP, key::FACT, key::EXP,
	key::STORE, key::RECALL, key::SWAP, key::CE, key::AC,
	key::POW, key::SEVEN, key::EIGHT, key::NINE, key::DIV,
	key::SIGN, key::FOUR, key::FIVE, key::SIX, key::MUL,
	key::BACK, key::ONE, key::TWO, key::THREE, key::SUB,
	key::MODE, key::ZERO, key::DOT, key::EQ, key::ADD,
];

// Indexed by key, independently of the visual grid.
const legends: [key::NONE: size]str = [
	"0", "1", "2", "3", "4", "5", "6", "7", "8", "9",
	".", "±", "⌫", "CE", "AC", "=", "+", "−", "×", "÷", "xʸ",
	"x²", "√x", "1/x", "n!", "π", "e", "ln", "log", "eˣ",
	"sin", "cos", "tan", "asin", "acos", "atan", "DEG", "STO", "RCL", "X↔M",
];

type box = struct { x: int, y: int, w: int, h: int };

fn contains(b: box, x: int, y: int) bool =
	x >= b.x && x < b.x + b.w && y >= b.y && y < b.y + b.h;

fn pad(w: int, h: int) box = {
	const margin = w / 32;
	const top = h / 4;
	return box { x = margin, y = top, w = w - 2 * margin, h = h - top - h / 44 };
};

// Integer boundaries distribute the remaining pixels across the grid.
fn cell(p: box, i: size) box = {
	const col = i: int % COLS, row = i: int / COLS;
	const x = p.w * col / COLS, y = p.h * row / ROWS;
	return box {
		x = p.x + x + 1, y = p.y + y + 1,
		w = p.w * (col + 1) / COLS - x - 2,
		h = p.h * (row + 1) / ROWS - y - 2,
	};
};

fn hit(p: box, x: int, y: int) key = {
	for (let i = 0z; i < len(grid); i += 1) {
		if (contains(cell(p, i), x, y)) return grid[i];
	};
	return key::NONE;
};

fn index(k: key) size = {
	for (let i = 0z; i < len(grid); i += 1) {
		if (grid[i] == k) return i;
	};
	abort();
};

// raylib KeyboardKey codes, using a single queue for printable and control
// keys. Arrow keys wrap within each row or column.
fn shortcut(code: int, shift: bool, focus: *key) key = {
	if (code >= 320 && code <= 329) return (code - 320): key;
	if (shift) {
		switch (code) {
		case '6' => return key::POW;
		case '8' => return key::MUL;
		case '=' => return key::ADD;
		case '1' => return key::FACT;
		case => void;
		};
	};
	if (code >= '0' && code <= '9') return (code - '0'): key;
	const i = index(*focus);
	switch (code) {
	case 258 => *focus = grid[(i + (if (shift) len(grid) - 1 else 1z)) % len(grid)];
	case 262 => *focus = grid[i / COLS * COLS + (i + 1) % COLS];
	case 263 => *focus = grid[i / COLS * COLS + (i + COLS - 1) % COLS];
	case 264 => *focus = grid[(i + COLS) % len(grid)];
	case 265 => *focus = grid[(i + len(grid) - COLS) % len(grid)];
	case ' ' => return *focus;
	case '=', 257, 335, 336 => return key::EQ;
	case '.', ',', 330 => return key::DOT;
	case '/', 331 => return key::DIV;
	case 332 => return key::MUL;
	case '-', 333 => return key::SUB;
	case 334 => return key::ADD;
	case 259 => return key::BACK;
	case 261 => return key::CE;
	case 256 => return key::AC;
	case 'N' => return key::SIGN;
	case 'P' => return key::PI;
	case 'E' => return key::E;
	case 'S' => return if (shift) key::ASIN else key::SIN;
	case 'C' => return if (shift) key::ACOS else key::COS;
	case 'T' => return if (shift) key::ATAN else key::TAN;
	case 'D' => return key::MODE;
	case 'M' => return key::STORE;
	case 'R' => return key::RECALL;
	case 'X' => return key::SWAP;
	case => void;
	};
	return key::NONE;
};

@test fn rectangles() void = {
	for (let p .. [pad(MIN_WIDTH, MIN_HEIGHT), pad(637, 797)]) {
		for (let i = 0z; i < len(grid); i += 1) {
			const b = cell(p, i);
			assert(index(grid[i]) == i);
			assert(hit(p, b.x, b.y) == grid[i]);
			assert(hit(p, b.x+b.w-1, b.y+b.h-1) == grid[i]);
			assert(hit(p, b.x+b.w, b.y) == key::NONE);
		};
	};
};

@test fn keyboard() void = {
	let focus = key::ADD;
	assert(shortcut(262, false, &focus) == key::NONE);
	assert(shortcut(' ', false, &focus) == key::MODE);
	assert(shortcut(264, false, &focus) == key::NONE && focus == key::SIN);
	assert(shortcut(258, true, &focus) == key::NONE && focus == key::ADD);
	assert(shortcut('8', true, &focus) == key::MUL);
	assert(shortcut(328, false, &focus) == key::EIGHT);
	assert(shortcut('=', true, &focus) == key::ADD);
	assert(shortcut('X', false, &focus) == key::SWAP);
};
