const std = @import("std");
const calc = @import("calc.zig");

pub const Session = struct {
    ans: ?f64 = null,
    mode: calc.Mode = .DEG,
    precision: usize = 8,
    inspect: bool = true,
    status: union(enum) {
        editing,
        committed,
        problem: calc.Error,
    } = .editing,

    pub fn commit(self: *Session, expression: []const u8) void {
        // Repeated Enter must not silently feed Ans back into its own expression.
        if (self.status == .committed) return;
        const value = calc.calculate(expression, self.mode, self.ans) catch |err| {
            self.status = .{ .problem = err };
            return;
        };
        self.ans = value;
        self.status = .committed;
    }

    pub fn setMode(self: *Session, mode: calc.Mode) void {
        if (self.mode != mode) self.status = .editing;
        self.mode = mode;
    }

    /// A null prefix preserves the current selection and insertion point.
    pub fn prefix(self: *Session, typed: []const u8) ?[]const u8 {
        const fresh = self.status == .committed;
        self.status = .editing;
        if (!fresh) return null;
        var lexer: calc.Lexer = .{ .input = typed };
        return switch (lexer.next().kind) {
            .add, .sub, .mul, .div, .power, .factorial => "Ans",
            else => "",
        };
    }

    pub fn result(self: Session, buffer: *[64]u8) []const u8 {
        if (self.status == .problem) return calc.message(self.status.problem);
        const x = self.ans orelse return "0";
        if (x == 0) return "0";
        const sci = @abs(x) >= 1e10 or @abs(x) < 1e-4;
        const full = std.fmt.float.render(buffer, x, .{
            .precision = self.precision,
            .mode = if (sci) .scientific else .decimal,
        }) catch unreachable;
        const end = std.mem.findScalar(u8, full, 'e') orelse full.len;
        const digits = std.mem.trimEnd(u8, std.mem.trimEnd(u8, full[0..end], "0"), ".");
        const exponent = full[end..];
        @memmove(buffer[digits.len..][0..exponent.len], exponent);
        return buffer[0 .. digits.len + exponent.len];
    }
};

const t = std.testing;

test "continue at working precision and avoid replaying an Ans expression" {
    var state: Session = .{};
    state.commit("1/3");
    var buffer: [64]u8 = undefined;
    state.precision = 4;
    try t.expectEqualStrings("0.3333", state.result(&buffer));
    try t.expectEqualStrings("Ans", state.prefix("*").?);
    state.commit("Ans*3");
    state.commit("Ans*3");
    try t.expectEqual(1, state.ans.?);
    try t.expectEqualStrings("", state.prefix("5").?);
    try t.expect(state.prefix("+") == null);
    state.commit("5+1");
    state.setMode(.RAD);
    try t.expect(state.status == .editing);
    try t.expectEqual(6, state.ans.?);
}

test "error remains visible until editing and never replaces Ans" {
    var state: Session = .{};
    state.commit("42");
    for ([_][]const u8{ "1/0", "sqrt(-1)", "1e500", "1+", "(-4)!" }) |bad| {
        _ = state.prefix(bad);
        state.commit(bad);
        try t.expect(state.status == .problem);
        try t.expectEqual(42, state.ans.?);
        try t.expect(state.prefix("1") == null);
        state.commit("Ans");
        try t.expect(state.status == .committed);
        try t.expectEqual(42, state.ans.?);
    }
}

test "rounding, scientific notation and negative zero" {
    var buffer: [64]u8 = undefined;
    for ([_][]const u8{ "-0", "1200", "1e30", "-1e-200", "3.141592653589793", "9.9999999999" }, [_][]const u8{ "0", "1200", "1e30", "-1e-200", "3.14159265", "10" }) |input, expected| {
        var state: Session = .{};
        state.commit(input);
        try t.expectEqualStrings(expected, state.result(&buffer));
    }
}

test "repeated inspections of temporary malformed edits preserve the answer" {
    var state: Session = .{};
    state.commit("3");
    for (0..256) |_| {
        const input = try t.allocator.dupe(u8, "1e-3 + sqrt(?! ");
        defer t.allocator.free(input);
        state.inspect = !state.inspect;
        if (state.inspect) {
            var lexer: calc.Lexer = .{ .input = input };
            while (lexer.next().kind != .end) {}
        }
        try t.expectEqual(3, state.ans.?);
        try t.expect(state.status == .committed);
    }
}
