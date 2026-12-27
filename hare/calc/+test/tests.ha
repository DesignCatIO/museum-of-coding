use math;

fn enter(s: *state, keys: key...) void = {
	for (let action .. keys) press(s, action);
};

fn near(got: f64, want: f64) void = {
	assert(math::absf64(got - want) < 1e-12);
};

@test fn execution() void = {
	let s = init();
	enter(&s, key::TWO, key::ADD, key::THREE, key::MUL, key::FOUR, key::EQ);
	assert(s.value == 20f64 && s.pending == key::NONE);
	enter(&s, key::EQ, key::SUB, key::FIVE, key::EQ);
	assert(s.value == 15f64);
	enter(&s, key::TWO, key::DIV, key::POW, key::THREE, key::EQ);
	assert(s.value == 8f64);
	enter(&s, key::NINE, key::ADD, key::TWO, key::CE);
	assert(s.pending == key::ADD && s.left == 9f64 && s.value == 0f64);
	enter(&s, key::FOUR, key::ROOT, key::EQ);
	assert(s.value == 11f64);
};

@test fn decimal_editing() void = {
	let s = init();
	let buf: [32]u8 = [0...];
	enter(&s, key::ZERO, key::DOT, key::DOT, key::FIVE, key::DOT, key::SIGN);
	assert(s.value == -0.5 && display(&s, buf) == "-0.5");
	enter(&s, key::BACK, key::FIVE, key::ZERO);
	assert(display(&s, buf) == "0.50");
	enter(&s, key::CE, key::ZERO, key::SIGN);
	assert(display(&s, buf) == "0");
	press(&s, key::AC);
	for (let i = 0; i < 16; i += 1) press(&s, key::ONE);
	assert(s.err == fault::INPUT_FULL && s.used == 15);
	enter(&s, key::BACK, key::TWO);
	assert(display(&s, buf) == "111111111111112");
};

@test fn precision() void = {
	let s = init();
	let buf: [32]u8 = [0...];
	enter(&s, key::ONE, key::DIV, key::THREE, key::EQ);
	assert(display(&s, buf) == "0.333333333333");
	enter(&s, key::MUL, key::THREE, key::EQ);
	assert(s.value == 1f64);
	enter(&s, key::ONE, key::SEVEN, key::ZERO, key::FACT);
	assert(s.value > 7.0e306 && len(display(&s, buf)) <= 20);
};

@test fn angles() void = {
	let s = init();
	enter(&s, key::THREE, key::ZERO, key::SIN);
	near(s.value, 0.5);
	enter(&s, key::DOT, key::FIVE, key::ASIN);
	near(s.value, 30f64);
	enter(&s, key::ZERO, key::ACOS);
	near(s.value, 90f64);
	enter(&s, key::ONE, key::ATAN);
	near(s.value, 45f64);
	enter(&s, key::MODE, key::PI, key::COS);
	near(s.value, -1f64);
	enter(&s, key::DOT, key::FIVE, key::ASIN);
	near(s.value, math::PI / 6f64);
	enter(&s, key::ONE, key::ATAN, key::TAN);
	near(s.value, 1f64);
	enter(&s, key::PI, key::DIV, key::TWO, key::EQ, key::TAN);
	assert(s.err == fault::POLE);
	enter(&s, key::MODE, key::AC, key::TWO, key::SEVEN, key::ZERO, key::SIGN, key::TAN);
	assert(s.err == fault::POLE && s.value == -270f64);
};

@test fn scientific() void = {
	let s = init();
	enter(&s, key::ONE, key::ZERO, key::ZERO, key::ZERO, key::LOG);
	near(s.value, 3f64);
	enter(&s, key::E, key::LN);
	near(s.value, 1f64);
	press(&s, key::EXP);
	near(s.value, math::E);
	enter(&s, key::ZERO, key::FACT);
	assert(s.value == 1f64);
	enter(&s, key::FIVE, key::FACT);
	assert(s.value == 120f64);
	enter(&s, key::FIVE, key::SQUARE, key::RECIP);
	near(s.value, 0.04);
};

@test fn correction() void = {
	let s = init();
	enter(&s, key::EIGHT, key::DIV, key::ZERO, key::EQ);
	assert(s.err == fault::DIV_ZERO && s.left == 8f64 && s.pending == key::DIV);
	enter(&s, key::TWO, key::EQ);
	assert(s.err == fault::NONE && s.value == 4f64);
	enter(&s, key::SIGN, key::ROOT);
	assert(s.err == fault::DOMAIN && s.value == -4f64);
	enter(&s, key::SIGN, key::ROOT);
	assert(s.value == 2f64 && s.err == fault::NONE);
	enter(&s, key::NINE, key::NINE, key::NINE, key::EXP);
	assert(s.err == fault::RANGE && s.value == 999f64);
	enter(&s, key::BACK, key::BACK, key::SQUARE);
	assert(s.err == fault::NONE && s.value == 81f64);
	enter(&s, key::ONE, key::ZERO, key::POW, key::THREE, key::ZERO, key::NINE, key::EQ);
	assert(s.err == fault::RANGE && s.left == 10f64);
	enter(&s, key::TWO, key::EQ);
	assert(s.value == 100f64);
};

@test fn rejected() void = {
	assert(unary(key::FACT, -1f64, false) is !fault);
	assert(unary(key::FACT, 2.5, false) is !fault);
	assert(unary(key::FACT, 171f64, false) is !fault);
	assert(unary(key::ASIN, -2f64, false) is !fault);
	assert(unary(key::ACOS, 2f64, false) is !fault);
	assert(unary(key::LN, 0f64, false) is !fault);
	assert(unary(key::LOG, -1f64, false) is !fault);
	assert(unary(key::RECIP, 0f64, false) is !fault);
	assert(binary(key::POW, -2f64, 0.5) is !fault);
	assert(binary(key::POW, 0f64, 0f64) is !fault);
};

@test fn exchange() void = {
	let s = init();
	enter(&s, key::SEVEN, key::STORE, key::AC, key::FOUR, key::SIGN, key::SWAP);
	assert(s.value == 7f64 && s.memory == -4f64);
	press(&s, key::SWAP);
	assert(s.value == -4f64 && s.memory == 7f64);
	enter(&s, key::ADD, key::RECALL, key::EQ);
	assert(s.value == 3f64);
};

@test fn numeric_bounds() void = {
	assert(binary(key::MUL, 1.0e-200, 1.0e-200) is !fault);
	assert(binary(key::DIV, 1.0e-200, 1.0e110) is !fault);
	assert(unary(key::SQUARE, 1.0e200, false) is !fault);
	assert(unary(key::EXP, -1000f64, false) is !fault);
	assert(binary(key::POW, -2f64, 3f64)! == -8f64);
	assert(binary(key::MUL, 0f64, 1.0e-200)! == 0f64);
	assert(binary(key::POW, 0f64, 0.5)! == 0f64);
};
