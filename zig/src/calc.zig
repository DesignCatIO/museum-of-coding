const std = @import("std");
const math = std.math;
const ascii = std.ascii;

pub const limit = 256;
pub const Mode = enum { DEG, RAD };
pub const Error = error{
    TooLong,
    TooDeep,
    InvalidNumber,
    ExpectedOperand,
    MissingParenthesis,
    UnexpectedToken,
    UnknownName,
    NoAnswer,
    DivideByZero,
    Domain,
    FactorialDomain,
    TangentPole,
    Overflow,
};

pub fn message(err: Error) []const u8 {
    return switch (err) {
        error.TooLong => "Limit of 256 bytes",
        error.TooDeep => "Nesting limit reached",
        error.InvalidNumber => "Check the number",
        error.ExpectedOperand => "Expected a value",
        error.MissingParenthesis => "Check parentheses",
        error.UnexpectedToken => "Unexpected token",
        error.UnknownName => "Unknown function or constant",
        error.NoAnswer => "No answer saved",
        error.DivideByZero => "Division by zero",
        error.Domain => "Outside the real domain",
        error.FactorialDomain => "Use a whole number ≥ 0",
        error.TangentPole => "Tangent is undefined",
        error.Overflow => "Number too large",
    };
}

pub const Kind = enum {
    number,
    name,
    add,
    sub,
    mul,
    div,
    power,
    factorial,
    open,
    close,
    invalid,
    end,
};

pub const Token = struct {
    kind: Kind,
    text: []const u8,
};

/// Borrow token text from the input so the inspector can use exactly the parser's boundaries.
pub const Lexer = struct {
    input: []const u8,
    pos: usize = 0,

    fn peek(self: Lexer) u8 {
        return if (self.pos == self.input.len) 0 else self.input[self.pos];
    }

    fn digits(self: *Lexer) usize {
        const start = self.pos;
        while (ascii.isDigit(self.peek())) self.pos += 1;
        return self.pos - start;
    }

    fn number(self: *Lexer) Kind {
        var count = self.digits();
        if (self.peek() == '.') {
            self.pos += 1;
            count += self.digits();
        }
        if (count == 0) return .invalid;
        if (ascii.toLower(self.peek()) == 'e') {
            self.pos += 1;
            if (self.peek() == '-' or self.peek() == '+') self.pos += 1;
            if (self.digits() == 0) return .invalid;
        }
        return .number;
    }

    pub fn next(self: *Lexer) Token {
        while (ascii.isWhitespace(self.peek())) self.pos += 1;
        const start = self.pos;
        if (start == self.input.len) return .{ .kind = .end, .text = "" };
        const c = self.peek();
        const kind: Kind = if (ascii.isDigit(c) or c == '.') self.number() else if (ascii.isAlphabetic(c)) name: {
            while (ascii.isAlphanumeric(self.peek())) self.pos += 1;
            break :name .name;
        } else sym: {
            self.pos += 1;
            while (self.peek() & 0xc0 == 0x80) self.pos += 1;
            const symbol = self.input[start..self.pos];
            if (std.mem.eql(u8, symbol, "π")) break :sym .name;
            if (std.mem.eql(u8, symbol, "−")) break :sym .sub;
            if (std.mem.eql(u8, symbol, "×")) break :sym .mul;
            if (std.mem.eql(u8, symbol, "÷")) break :sym .div;
            break :sym switch (c) {
                '+' => .add,
                '-' => .sub,
                '*' => .mul,
                '/' => .div,
                '^' => .power,
                '!' => .factorial,
                '(' => .open,
                ')' => .close,
                else => .invalid,
            };
        };
        return .{ .kind = kind, .text = self.input[start..self.pos] };
    }
};

fn checked(x: f64) Error!f64 {
    if (math.isNan(x)) return error.Domain;
    if (!math.isFinite(x)) return error.Overflow;
    return if (x == 0) 0 else x;
}

fn factorial(x: f64) Error!f64 {
    if (x < 0 or x != @floor(x)) return error.FactorialDomain;
    if (x > 170) return error.Overflow;
    var product: f64 = 1;
    var n: f64 = 2;
    while (n <= x) : (n += 1) product *= n;
    return product;
}

fn divide(x: f64, y: f64) Error!f64 {
    if (y == 0) return error.DivideByZero;
    return checked(x / y);
}

fn call(name: []const u8, x: f64, mode: Mode) Error!f64 {
    const is = ascii.eqlIgnoreCase;
    if (is(name, "sqrt")) return checked(@sqrt(x));
    if (is(name, "sq")) return checked(x * x);
    if (is(name, "inv")) return divide(1, x);
    if (is(name, "fact")) return factorial(x);
    if (is(name, "exp")) return checked(@exp(x));
    if (is(name, "ln") or is(name, "log10") or is(name, "log")) {
        if (x <= 0) return error.Domain;
        return if (is(name, "ln")) @log(x) else @log10(x);
    }
    const factor: f64 = if (mode == .DEG) math.pi / 180.0 else 1;
    if (is(name, "asin")) return checked(math.asin(x) / factor);
    if (is(name, "acos")) return checked(math.acos(x) / factor);
    if (is(name, "atan")) return checked(math.atan(x) / factor);
    const angle = if (mode == .DEG) @rem(x, 360.0) * factor else x;
    if (is(name, "sin")) return checked(@sin(angle));
    if (is(name, "cos")) return checked(@cos(angle));
    if (is(name, "tan")) {
        if (@abs(@cos(angle)) < 1e-14) return error.TangentPole;
        return checked(@tan(angle));
    }
    return error.UnknownName;
}

const Parser = struct {
    lexer: Lexer,
    mode: Mode,
    ans: ?f64,
    token: Token = undefined,

    fn advance(self: *Parser) void {
        self.token = self.lexer.next();
    }

    fn group(self: *Parser, depth: usize) Error!f64 {
        const value = try self.expression(0, depth + 1);
        if (self.token.kind != .close) return error.MissingParenthesis;
        self.advance();
        return value;
    }

    fn expression(self: *Parser, min: u8, depth: usize) Error!f64 {
        if (depth > 48) return error.TooDeep;
        const token = self.token;
        self.advance();
        var value = switch (token.kind) {
            .number => try checked(std.fmt.parseFloat(f64, token.text) catch return error.InvalidNumber),
            .add => try self.expression(3, depth + 1),
            .sub => -try self.expression(3, depth + 1),
            .open => try self.group(depth),
            .name => name: {
                if (ascii.eqlIgnoreCase(token.text, "pi") or std.mem.eql(u8, token.text, "π")) break :name @as(f64, math.pi);
                if (ascii.eqlIgnoreCase(token.text, "e")) break :name @as(f64, math.e);
                if (ascii.eqlIgnoreCase(token.text, "ans")) break :name self.ans orelse return error.NoAnswer;
                if (self.token.kind != .open) return error.UnknownName;
                self.advance();
                break :name try call(token.text, try self.group(depth), self.mode);
            },
            .invalid => return error.InvalidNumber,
            else => return error.ExpectedOperand,
        };
        while (true) {
            const op = self.token.kind;
            const prec: u8 = switch (op) {
                .add, .sub => 1,
                .mul, .div => 2,
                .power => 4,
                .factorial => 5,
                else => break,
            };
            if (prec < min) break;
            self.advance();
            if (op == .factorial) {
                value = try factorial(value);
                continue;
            }
            // Equal precedence on the right is legal only for exponentiation.
            const right = try self.expression(if (op == .power) prec else prec + 1, depth + 1);
            value = try checked(switch (op) {
                .add => value + right,
                .sub => value - right,
                .mul => value * right,
                .div => try divide(value, right),
                .power => if (value == 0 and right <= 0) return error.Domain else math.pow(f64, value, right),
                else => unreachable,
            });
        }
        return value;
    }
};

pub fn calculate(input: []const u8, mode: Mode, ans: ?f64) Error!f64 {
    if (input.len > limit) return error.TooLong;
    var parser: Parser = .{ .lexer = .{ .input = input }, .mode = mode, .ans = ans };
    parser.advance();
    const value = try parser.expression(0, 0);
    if (parser.token.kind != .end) return error.UnexpectedToken;
    return checked(value);
}

const t = std.testing;
fn check(input: []const u8, mode: Mode, expected: f64) !void {
    try t.expectApproxEqAbs(expected, try calculate(input, mode, null), 1e-11);
}

test "precedence and decimal grammar" {
    try check("2+3*4", .DEG, 14);
    try check("(2+3)*4", .DEG, 20);
    try check("2^3^2", .DEG, 512);
    try check("-2^2", .DEG, -4);
    try check("(-2)^2", .DEG, 4);
    try check("2^-2", .DEG, 0.25);
    try check("1e-3*1000", .DEG, 1);
    try check(" +.5E+2 ÷ 5 − 3. × 2", .RAD, 4);
    try check("2*3!^2", .RAD, 72);
}

test "inspection shares lexical boundaries" {
    var lexer: Lexer = .{ .input = "1e-3*1000" };
    try t.expectEqualStrings("1e-3", lexer.next().text);
    try t.expectEqual(Kind.mul, lexer.next().kind);
    try t.expectEqualStrings("1000", lexer.next().text);
    try t.expectEqual(Kind.end, lexer.next().kind);
}

test "scientific operations" {
    try check("sin(30)", .DEG, 0.5);
    try check("cos(π)", .RAD, -1);
    try check("asin(0.5)", .DEG, 30);
    try check("acos(0.5)", .RAD, math.pi / 3.0);
    try check("atan(tan(45))", .DEG, 45);
    try check("log10(1000)", .RAD, 3);
    try check("ln(e)", .DEG, 1);
    try check("sq(sqrt(4)) + exp(0) + inv(4)", .RAD, 5.25);
    try check("0!", .RAD, 1);
    try check("5!", .DEG, 120);
    try t.expectEqual(12, try calculate("Ans*2", .RAD, 6));
}

test "malformed, excessive and nonreal expressions" {
    for ([_][]const u8{ "2+3xyz", "(2", "2)", "2..3", "1.2.3", "1+", ".", "1e-", "2 3", "x(1)", "", "1/0", "inv(0)", "sqrt(-1)", "ln(0)", "log(-1)", "(-1)^.5", "acos(3)", "asin(-2)", "(-2)!", "0.5!", "171!", "exp(1000)", "1e999", "1e308*10", "tan(-270)", "tan(90)", "Ans" }) |input| {
        if (calculate(input, .DEG, null)) |_| return error.ExpectedFailure else |_| {}
    }
    try t.expectError(error.TangentPole, calculate("tan(3*pi/2)", .RAD, null));
    try t.expectError(error.TooLong, calculate(&@as([257]u8, @splat('1')), .RAD, null));
    try t.expectError(error.TooDeep, calculate(&@as([49]u8, @splat('(')), .RAD, null));
    try t.expectError(error.TooDeep, calculate(&@as([49]u8, @splat('-')), .RAD, null));
    const chain: [49][2]u8 = @splat("2^".*);
    try t.expectError(error.TooDeep, calculate(std.mem.asBytes(&chain), .RAD, null));
}
