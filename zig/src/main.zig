const dvui = @import("dvui");

pub const main = dvui.App.main;
pub const dvui_app: dvui.App = .{
    .config = .{
        .options = .{
            .size = .{ .w = 628, .h = 770 },
            .min_size = .{ .w = 452, .h = 555 },
            .title = "Prism | Zig Scientific",
        },
    },
    .frameFn = frame,
};

fn frame() !dvui.App.Result {
    for (dvui.events()) |event| {
        if (event.evt == .key) {
            const key = event.evt.key;
            if (key.action == .down and key.code == .q and key.mod.matchBind("ctrl/cmd")) return .close;
        }
    }
    dvui.label(@src(), "Prism", .{}, .{});
    return .ok;
}
