use math;

export type fault = enum {
	NONE,
	DIV_ZERO,
	DOMAIN,
	POLE,
	FACTORIAL,
	RANGE,
	INPUT_FULL,
};

export fn message(err: fault) str = {
	switch (err) {
	case fault::NONE => return "";
	case fault::DIV_ZERO => return "Cannot divide by zero";
	case fault::DOMAIN => return "Outside real domain";
	case fault::POLE => return "Tangent undefined";
	case fault::FACTORIAL => return "Use a whole number from 0 to 170";
	case fault::RANGE => return "Outside numeric range";
	case fault::INPUT_FULL => return "Entry full";
	};
};

fn checked(x: f64) (f64 | !fault) = {
	if (math::isnan(x)) return fault::DOMAIN;
	if (math::isinf(x)) return fault::RANGE;
	return if (x == 0f64) 0f64 else x;
};

fn binary(op: key, a: f64, b: f64) (f64 | !fault) = {
	switch (op) {
	case key::ADD => return checked(a + b);
	case key::SUB => return checked(a - b);
	case key::MUL => return checked(a * b);
	case key::DIV =>
		if (b == 0f64) return fault::DIV_ZERO;
		return checked(a / b);
	case key::POW =>
		if (a == 0f64 && b <= 0f64) return fault::DOMAIN;
		if (a < 0f64 && math::truncf64(b) != b) return fault::DOMAIN;
		if (math::absf64(b) > 1024f64) return fault::RANGE;
		const result = math::powf64(a, b);
		if (result == 0f64 && a != 0f64) return fault::RANGE;
		return checked(result);
	case => abort();
	};
};

fn trig(op: key, x: f64, rad: bool) (f64 | !fault) = {
	// Reduce in the original unit so exact quadrants remain recognizable.
	const quarter = if (rad) math::PI / 2f64 else 90f64;
	if (math::absf64(x) > quarter * 1e9f64) return fault::RANGE;
	const angle = math::modf64(x, 4f64 * quarter);
	const magnitude = math::absf64(angle);
	const odd = magnitude == quarter || magnitude == 3f64 * quarter;
	const even = magnitude == 0f64 || magnitude == 2f64 * quarter;
	const r = if (rad) angle else angle * (math::PI / 180f64);
	switch (op) {
	case key::SIN => return if (even) 0f64 else math::sinf64(r);
	case key::COS => return if (odd) 0f64 else math::cosf64(r);
	case key::TAN =>
		if (odd || (rad && math::absf64(math::cosf64(x)) <=
				4f64 * math::F64_EPS * math::absf64(x))) {
			return fault::POLE;
		};
		return if (even) 0f64 else math::tanf64(r);
	case => abort();
	};
};

fn unary(op: key, x: f64, rad: bool) (f64 | !fault) = {
	const scale = if (rad) 1f64 else 180f64 / math::PI;
	switch (op) {
	case key::SIGN => return checked(-x);
	case key::PI => return math::PI;
	case key::E => return math::E;
	case key::SQUARE => return checked(x * x);
	case key::ROOT =>
		if (x < 0f64) return fault::DOMAIN;
		return checked(math::sqrtf64(x));
	case key::RECIP => return binary(key::DIV, 1f64, x);
	case key::FACT =>
		if (x < 0f64 || x > 170f64 || math::truncf64(x) != x) {
			return fault::FACTORIAL;
		};
		let product = 1f64;
		for (let i = 2f64; i <= x; i += 1f64) product *= i;
		return product;
	case key::LN, key::LOG =>
		if (x <= 0f64) return fault::DOMAIN;
		return checked(if (op == key::LN) math::logf64(x)
			else math::log10f64(x));
	case key::EXP =>
		const result = math::expf64(x);
		if (result == 0f64) return fault::RANGE;
		return checked(result);
	case key::SIN, key::COS, key::TAN => return trig(op, x, rad);
	case key::ASIN, key::ACOS =>
		if (math::absf64(x) > 1f64) return fault::DOMAIN;
		return checked(scale * (if (op == key::ASIN) math::asinf64(x)
			else math::acosf64(x)));
	case key::ATAN => return checked(scale * math::atanf64(x));
	case => abort();
	};
};
