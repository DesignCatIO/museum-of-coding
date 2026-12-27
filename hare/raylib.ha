// Small raylib 6.2 ABI surface for Arch x86-64. Layouts mirror raylib.h.
use types::c;

type color = struct { r: u8, g: u8, b: u8, a: u8 };
type vec = struct { x: f32, y: f32 };
type texture = struct { id: uint, w: int, h: int, mipmaps: int, format: int };
type font = struct {
	base: int,
	count: int,
	padding: int,
	atlas: texture,
	recs: nullable *opaque,
	glyphs: nullable *opaque,
};

@symbol("SetConfigFlags") fn flags(bits: uint) void;
@symbol("SetTraceLogLevel") fn log_level(level: int) void;
@symbol("InitWindow") fn open_window(w: int, h: int, title: *const c::char) void;
@symbol("IsWindowReady") fn ready() bool;
@symbol("SetWindowTitle") fn window_title(title: *const c::char) void;
@symbol("SetWindowMinSize") fn minimum(w: int, h: int) void;
@symbol("SetTargetFPS") fn target_fps(rate: int) void;
@symbol("SetExitKey") fn exit_key(code: int) void;
@symbol("WindowShouldClose") fn finished() bool;
@symbol("CloseWindow") fn close_window() void;
@symbol("GetScreenWidth") fn width() int;
@symbol("GetScreenHeight") fn height() int;
@symbol("GetTime") fn now() f64;

@symbol("GetKeyPressed") fn next_key() int;
@symbol("IsKeyDown") fn down(k: int) bool;
@symbol("IsMouseButtonPressed") fn clicked(button: int) bool;
@symbol("GetMouseX") fn mouse_x() int;
@symbol("GetMouseY") fn mouse_y() int;

@symbol("BeginDrawing") fn begin() void;
@symbol("EndDrawing") fn end() void;
@symbol("ClearBackground") fn background(tint: color) void;
@symbol("DrawRectangle") fn rect(x: int, y: int, w: int, h: int, tint: color) void;
@symbol("LoadFontEx") fn load(path: *const c::char, px: int, codes: *int, count: int) font;
@symbol("UnloadFont") fn unload(f: font) void;
@symbol("SetTextureFilter") fn filter(t: texture, mode: int) void;
@symbol("MeasureTextEx") fn measure(f: font, text: *const c::char, px: f32, gap: f32) vec;
@symbol("DrawTextEx") fn draw(f: font, text: *const c::char, at: vec, px: f32, gap: f32, tint: color) void;
