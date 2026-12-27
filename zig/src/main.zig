const std = @import("std");
const dvui = @import("dvui");
const calc = @import("calc.zig");
const Session = @import("session.zig").Session;

pub const main = dvui.App.main;
pub const panic = dvui.App.panic;
pub const std_options: std.Options = .{ .logFn = dvui.App.logFn, .log_level = .warn };
pub const dvui_app: dvui.App = .{
    .config = .{
        .options = .{
            .size = .{ .w = 628, .h = 770 },
            .min_size = .{ .w = 452, .h = 555 },
            .title = "Prism | Zig Scientific",
            .persist_window_geometry = false,
            .window_init_options = .{ .theme = dvui.Theme.builtin.adwaita_dark },
        },
    },
    .frameFn = frame,
};

const Color = dvui.ColorOrGradient;
const base: Color = .fromHex("111820");
const panel: Color = .fromHex("091116");
const white: Color = .fromHex("F0F6FB");
const muted: Color = .fromHex("A6B6C8");
const gold: Color = .fromHex("FFBC54");
const mint: Color = .fromHex("82E2C8");
const coral: Color = .fromHex("FFA497");
const Style = struct { bg: Color, fg: Color };
const normal: Style = .{ .bg = .fromHex("2B3745"), .fg = white };
const science: Style = .{ .bg = .fromHex("1A2834"), .fg = .fromHex("BED8F3") };
const inverse: Style = .{ .bg = .fromHex("192D30"), .fg = mint };
const operator: Style = .{ .bg = .fromHex("393128"), .fg = gold };
const accent: Style = .{ .bg = gold, .fg = panel };
const erase: Style = .{ .bg = .fromHex("37272C"), .fg = coral };

var state: Session = .{};
var buffer: [calc.limit + 4]u8 = @splat(0);
var title: [100]u8 = @splat(0);
var scale: f32 = 1;

fn rect(x: f32, y: f32, w: f32, h: f32) dvui.Rect {
    return .rect(x * scale, y * scale, w * scale, h * scale);
}

fn font(size: f32, bold: bool) dvui.Font {
    return dvui.Font.theme(.mono).withWeight(if (bold) .bold else .normal).withSize(size * scale);
}

fn label(id: usize, text: []const u8, area: dvui.Rect, size: f32, color: Color, right: bool) void {
    var face = font(size, true);
    while (face.textSize(text).w > area.w and face.size > 7) face.size -= 0.5;
    dvui.labelNoFmt(@src(), text, .{ .align_x = if (right) 1 else 0, .align_y = 0.5 }, .{
        .rect = area,
        .id_extra = id,
        .font = face,
        .padding = .{},
        .color_text = color,
    });
}

fn button(id: usize, text: []const u8, area: dvui.Rect, size: f32, style: Style) bool {
    const face = font(size, true);
    if (@import("builtin").is_test) {
        const bounds = face.textSize(text);
        std.debug.assert(bounds.w <= area.w and bounds.h <= area.h);
    }
    return dvui.button(@src(), text, .{}, .{
        .rect = area,
        .id_extra = id,
        .tag = text,
        .margin = .{},
        .padding = .{},
        .corners = .round(7 * scale),
        .font = face,
        .color_fill = style.bg,
        .color_text = style.fg,
        .color_fill_hover = style.bg.lerp(white, 0.14),
        .color_text_hover = style.fg,
        .color_fill_press = mint,
        .color_text_press = panel,
    });
}

const Key = struct {
    name: []const u8,
    insert: ?[]const u8 = null,
    style: Style = science,
    size: f32 = 13,
};
const scientific = [_]Key{
    .{ .name = "sin", .insert = "sin(" },
    .{ .name = "cos", .insert = "cos(" },
    .{ .name = "tan", .insert = "tan(" },
    .{ .name = "asin", .insert = "asin(", .style = inverse },
    .{ .name = "acos", .insert = "acos(", .style = inverse },
    .{ .name = "atan", .insert = "atan(", .style = inverse },
    .{ .name = "ln", .insert = "ln(" },
    .{ .name = "log10", .insert = "log10(" },
    .{ .name = "exp", .insert = "exp(" },
    .{ .name = "√x", .insert = "sqrt(" },
    .{ .name = "x²", .insert = "sq(" },
    .{ .name = "1/x", .insert = "inv(" },
    .{ .name = "π", .size = 16 },
    .{ .name = "e" },
    .{ .name = "(" },
    .{ .name = ")" },
    .{ .name = "x!", .insert = "!" },
    .{ .name = "x^y", .insert = "^" },
};
const keypad = [_]Key{
    .{ .name = "7", .style = normal, .size = 20 },
    .{ .name = "8", .style = normal, .size = 20 },
    .{ .name = "9", .style = normal, .size = 20 },
    .{ .name = "÷", .style = operator, .size = 21 },
    .{ .name = "AC", .style = erase },
    .{ .name = "4", .style = normal, .size = 20 },
    .{ .name = "5", .style = normal, .size = 20 },
    .{ .name = "6", .style = normal, .size = 20 },
    .{ .name = "×", .style = operator, .size = 21 },
    .{ .name = "DEL", .style = erase },
    .{ .name = "1", .style = normal, .size = 20 },
    .{ .name = "2", .style = normal, .size = 20 },
    .{ .name = "3", .style = normal, .size = 20 },
    .{ .name = "−", .insert = "-", .style = operator, .size = 21 },
    .{ .name = "Ans", .style = inverse },
    .{ .name = "0", .style = normal, .size = 20 },
    .{ .name = ".", .style = normal, .size = 20 },
    .{ .name = "EE", .insert = "E", .style = normal },
    .{ .name = "+", .style = operator, .size = 21 },
    .{ .name = "=", .style = accent, .size = 21 },
};

fn controls(width: f32, height: f32) ?Key {
    var pressed: ?Key = null;
    label(0, "//", rect(22, 18, 34, 36), 17, gold, false);
    label(1, "PRISM", rect(60, 18, 93, 36), 17, white, false);
    label(2, "f64", rect(151, 18, 48, 36), 11, muted, false);
    for ([_]calc.Mode{ .DEG, .RAD }, 0..) |mode, i| {
        const x = width - 407 + 63 * @as(f32, @floatFromInt(i));
        if (button(i, @tagName(mode), rect(x, 18, 59, 36), 11, if (state.mode == mode) accent else science)) {
            state.setMode(mode);
            pressed = .{ .name = "" };
        }
    }
    label(3, "DECIMALS", rect(width - 261, 18, 92, 36), 10, muted, false);
    for ([_]usize{ 4, 8, 12 }, [_][]const u8{ "4 dp", "8 dp", "12 dp" }, 0..) |n, text, i| {
        const x = width - 176 + 52 * @as(f32, @floatFromInt(i));
        if (button(2 + i, text, rect(x, 18, 48, 36), 10, if (state.precision == n) .{ .bg = mint, .fg = panel } else science)) {
            state.precision = n;
            pressed = .{ .name = "" };
        }
    }
    if (button(5, if (state.inspect) "Tokens −" else "Tokens +", rect(22, 238, 108, 36), 11, if (state.inspect) inverse else science)) {
        state.inspect = !state.inspect;
        pressed = .{ .name = "" };
    }
    const available = height - 292 - 22 - 8 * 5 - 16;
    const thin = available * 0.115;
    const tall = (available - thin * 3) / 4;
    for (scientific ++ keypad, 0..) |key, i| {
        const top = i < scientific.len;
        const cols: usize = if (top) 6 else 5;
        const index = if (top) i else i - scientific.len;
        const w = (width - 36) / @as(f32, @floatFromInt(cols));
        const h = if (top) thin else tall;
        const x = 22 + @as(f32, @floatFromInt(index % cols)) * w;
        const y = 292 + @as(f32, @floatFromInt(index / cols)) * (h + 8) + (if (top) 0 else 3 * thin + 32);
        if (button(6 + i, key.name, rect(x, y, w - 8, h), key.size, key.style)) pressed = key;
    }
    return pressed;
}

fn insert(entry: *dvui.TextEntryWidget, text: []const u8, selected: bool) void {
    if (std.mem.eql(u8, text, "=")) return state.commit(entry.textGet());
    if (text.len == 0) return;
    if (text.len > calc.limit) {
        state.status = .{ .problem = error.TooLong };
        return;
    }
    if (state.prefix(text)) |prefix| entry.textSet(prefix, false);
    var clean: [calc.limit]u8 = undefined;
    for (text, 0..) |byte, i| clean[i] = switch (byte) {
        '\r', '\n' => ' ',
        else => byte,
    };
    entry.textTyped(clean[0..text.len], selected);
    if (entry.len > calc.limit) state.status = .{ .problem = error.TooLong };
}

fn editor(width: f32, pressed: ?Key) []const u8 {
    var entry: dvui.TextEntryWidget = undefined;
    entry.init(@src(), .{
        .text = .{ .buffer = &buffer },
        .placeholder = "Enter expression",
    }, .{
        .rect = rect(32, 80, width - 64, 50),
        .tag = "editor",
        .margin = .{},
        .padding = .all(10 * scale),
        .font = font(16, false),
        .color_text = white,
        .color_fill = base,
        .color_border = normal.bg,
        .corners = .round(5 * scale),
    });
    defer entry.deinit();
    const id = entry.data().id;
    if (dvui.focusedWidgetId() == null or pressed != null) dvui.focusWidget(id, null, null);
    if (pressed) |key| {
        if (std.mem.eql(u8, key.name, "AC")) {
            entry.textSet("", false);
            state.status = .editing;
        } else if (std.mem.eql(u8, key.name, "DEL")) {
            var back: dvui.Event = .{ .evt = .{ .key = .{ .code = .backspace, .action = .down, .mod = .none } } };
            entry.processEvent(&back);
            state.status = .editing;
        } else insert(&entry, key.insert orelse key.name, false);
        dvui.refresh(null, @src(), id);
    }
    for (dvui.events()) |*event| {
        if (!entry.matchEvent(event)) continue;
        switch (event.evt) {
            .text => |te| if (te.action == .value) {
                event.handle(@src(), entry.data());
                const value = te.action.value;
                insert(&entry, std.mem.sliceTo(value.txt, 0), value.selected);
                continue;
            },
            .key => |key| if (key.action != .up) {
                switch (key.code) {
                    .escape => {
                        event.handle(@src(), entry.data());
                        entry.textSet("", false);
                        state.status = .editing;
                        continue;
                    },
                    .enter, .kp_enter => {
                        event.handle(@src(), entry.data());
                        if (key.action == .down) state.commit(entry.textGet());
                        continue;
                    },
                    .left, .right, .home, .end => if (state.status == .committed) {
                        state.status = .editing;
                    },
                    else => {},
                }
                if (key.matchBind("paste")) {
                    event.handle(@src(), entry.data());
                    if (key.action == .down) insert(&entry, dvui.clipboardText(), false);
                    continue;
                }
            },
            .mouse => |mouse| if (mouse.action == .press) {
                if (mouse.button == .middle) {
                    event.handle(@src(), entry.data());
                    insert(&entry, dvui.primarySelectionText(), false);
                    continue;
                }
                if (state.status == .committed) state.status = .editing;
            },
            else => {},
        }
        const before = entry.len;
        entry.processEvent(event);
        if (before != entry.len) state.status = .editing;
    }
    entry.draw();
    return entry.textGet();
}

fn tokens(width: f32, expression: []const u8) void {
    if (!state.inspect or expression.len == 0) {
        label(6, if (!state.inspect) "Enter  =  evaluate     Esc  =  clear" else "Token boundaries appear here", rect(149, 238, width - 171, 36), 11, muted, false);
        return;
    }
    var lexer: calc.Lexer = .{ .input = expression };
    const face = font(12, false);
    var x: f32 = 142;
    while (true) {
        const token = lexer.next();
        if (token.kind == .end) break;
        const style: Style = switch (token.kind) {
            .number => inverse,
            .name => science,
            .invalid => erase,
            else => operator,
        };
        const remaining = width - 22 - x;
        const w = @min(remaining, face.textSize(token.text).w / scale + 18);
        if (remaining < 36) {
            label(7, "…", rect(x - 4, 240, remaining + 8, 32), 10, muted, false);
            break;
        }
        dvui.labelNoFmt(@src(), token.text, .{ .align_x = 0.5, .align_y = 0.5 }, .{
            .id_extra = lexer.pos,
            .rect = rect(x, 240, w, 32),
            .padding = .{},
            .font = face,
            .color_text = style.fg,
            .color_fill = style.bg,
            .background = true,
            .corners = .round(4 * scale),
        });
        x += w + 5;
    }
}

fn frame() !dvui.App.Result {
    for (dvui.events()) |event| {
        if (event.evt == .key) {
            const key = event.evt.key;
            if (key.action == .down and key.code == .q and key.mod.matchBind("ctrl/cmd")) return .close;
        }
    }
    const window = dvui.windowRect();
    scale = @min(window.w / 628, window.h / 770);
    if (scale <= 0) return .ok;
    const width = window.w / scale;
    const height = window.h / scale;
    var background = dvui.box(@src(), .{}, .{
        .rect = .cast(window),
        .background = true,
        .color_fill = base,
    });
    defer background.deinit();
    _ = dvui.spacer(@src(), .{
        .rect = rect(22, 70, width - 44, 154),
        .background = true,
        .color_fill = panel,
        .corners = .round(10 * scale),
    });
    const pressed = controls(width, height);
    const expression = editor(width, pressed);
    var output: [64]u8 = undefined;
    const value = if (state.status == .editing and expression.len == 0) "0" else state.result(&output);
    const caption: []const u8 = switch (state.status) {
        .problem => "ERROR",
        .committed => "RESULT",
        .editing => if (expression.len == 0 or state.ans == null) "READY" else "LAST ANS",
    };
    const color = if (state.status == .problem) coral else mint;
    label(4, caption, rect(42, 144, 92, 66), 11, color, false);
    label(5, value, rect(141, 136, width - 184, 80), if (state.status == .problem) 20 else 42, if (state.status == .problem) coral else white, true);
    tokens(width, expression);
    var temp: [100]u8 = undefined;
    const next_title = try std.fmt.bufPrint(&temp, "Prism | {s} | {s} {s}", .{ @tagName(state.mode), caption, value });
    if (!std.mem.eql(u8, std.mem.sliceTo(&title, 0), next_title)) {
        @memcpy(title[0..next_title.len], next_title);
        title[next_title.len] = 0;
        dvui.currentWindow().title(next_title);
    }
    return .ok;
}

const ui_test = dvui.testing;
fn click(tag: []const u8) !void {
    try ui_test.moveTo(tag);
    try ui_test.click(.left);
    try ui_test.settle(frame);
    try ui_test.expectFocused("editor");
}

test "minimum window supports keyboard, correction, precision, inspection and pointer input" {
    var app = try ui_test.init(.{
        .window_size = dvui_app.config.options.min_size.?,
        .window_init_opts = dvui_app.config.options.window_init_options,
    });
    defer app.deinit();
    try ui_test.settle(frame);
    for (scientific ++ keypad) |key| try ui_test.expectVisible(key.name);
    try ui_test.expectFocused("editor");
    try ui_test.writeText("-2^2");
    try ui_test.pressKey(.enter, .none);
    try ui_test.settle(frame);
    try std.testing.expectEqual(-4, state.ans.?);
    try ui_test.writeText("(-2)^2");
    try ui_test.pressKey(.enter, .none);
    try ui_test.settle(frame);
    try std.testing.expectEqual(4, state.ans.?);
    try click("÷");
    try click("0");
    try click("=");
    try std.testing.expectEqual(error.DivideByZero, state.status.problem);
    try std.testing.expectEqual(4, state.ans.?);
    try click("DEL");
    try click("3");
    try click("=");
    try click("4 dp");
    try std.testing.expectEqual(4, state.precision);
    try std.testing.expectEqual(@as(f64, 4.0 / 3.0), state.ans.?);
    try click("RAD");
    try click("AC");
    try click("cos");
    try click("π");
    try click(")");
    try click("=");
    try std.testing.expectEqual(-1, state.ans.?);
    try ui_test.writeText("1e-3+2");
    try ui_test.settle(frame);
    try ui_test.pressKey(.left, .none);
    try ui_test.settle(frame);
    for (0..15) |_| {
        try click("Tokens −");
        try click("Tokens +");
    }
    try ui_test.writeText("4");
    try ui_test.settle(frame);
    try std.testing.expectEqualStrings("1e-3+42", std.mem.sliceTo(&buffer, 0));
    try std.testing.expectEqual(-1, state.ans.?);
    try ui_test.pressKey(.escape, .none);
    try ui_test.settle(frame);
    try std.testing.expectEqualStrings("", std.mem.sliceTo(&buffer, 0));
    try click("1");
    try click("EE");
    try click("−");
    try click("3");
    try click("=");
    try std.testing.expectEqual(0.001, state.ans.?);
}
