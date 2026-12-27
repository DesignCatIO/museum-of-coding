const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    _ = b.systemIntegrationOption("sdl3", .{ .default = true });
    const ui = b.dependency("dvui", .{
        .target = target,
        .optimize = optimize,
        .backend = .sdl3,
        .freetype = false,
        .@"tree-sitter" = false,
        .@"tiny-file-dialogs" = false,
        .tvg = false,
    });
    const exe = b.addExecutable(.{
        .name = "calc-gui",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    exe.root_module.addImport("dvui", ui.module("dvui_sdl3"));
    b.installArtifact(exe);
    const tests = b.addTest(.{ .root_module = b.createModule(.{
        .root_source_file = b.path("src/session.zig"),
        .target = target,
        .optimize = .Debug,
    }) });
    b.step("test", "Run calculator tests with leak checks").dependOn(&b.addRunArtifact(tests).step);
    const ui_tests = b.addTest(.{ .root_module = exe.root_module });
    b.step("test-ui", "Run DVUI interaction tests inside a private display").dependOn(&b.addRunArtifact(ui_tests).step);
}
