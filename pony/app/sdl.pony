use "lib:SDL2"
use "lib:SDL2_ttf"

use @SDL_Init[I32](flags: U32)
use @SDL_GetError[Pointer[U8]]()
use @SDL_ThreadID[ULong]()
use @SDL_CreateWindow[Handle](title: Pointer[U8] tag, x: I32, y: I32,
  width: I32, height: I32, flags: U32)
use @SDL_SetWindowTitle[None](window: Handle, title: Pointer[U8] tag)
use @SDL_CreateRenderer[Handle](window: Handle, index: I32, flags: U32)
use @SDL_PollEvent[I32](event: Event)
use @SDL_SetRenderDrawColor[I32](renderer: Handle, r: U8, g: U8, b: U8, a: U8)
use @SDL_RenderFillRect[I32](renderer: Handle, rect: Rect)
use @SDL_RenderPresent[None](renderer: Handle)
use @SDL_CreateTextureFromSurface[Handle](renderer: Handle, surface: Handle)
use @SDL_QueryTexture[I32](tex: Handle, fmt: Pointer[U32], access: Pointer[I32],
  w: Pointer[I32], h: Pointer[I32])
use @SDL_RenderCopy[I32](renderer: Handle, tex: Handle, src: Pointer[None], dst: Rect)
use @SDL_FreeSurface[None](surface: Handle)
use @SDL_DestroyTexture[None](tex: Handle)
use @SDL_DestroyRenderer[None](renderer: Handle)
use @SDL_DestroyWindow[None](window: Handle)
use @SDL_Quit[None]()
use @TTF_Init[I32]()
use @TTF_OpenFont[Handle](path: Pointer[U8] tag, size: I32)
use @TTF_GlyphIsProvided32[I32](font: Handle, code: U32)
// On SysV x86-64 SDL_Color is a four-byte RGBA aggregate passed in one register.
use @TTF_RenderUTF8_Blended[Handle](font: Handle, text: Pointer[U8] tag, rgba: U32)
use @TTF_CloseFont[None](font: Handle)
use @TTF_Quit[None]()

type Handle is Pointer[None]

struct Event
  """56-byte SDL_Event union with the SDL2 keyboard and mouse fields overlaid."""
  var kind: U32 = 0
  var timestamp: U32 = 0
  var window: U32 = 0
  var detail: U8 = 0  // SDL_WindowEvent.event or SDL_KeyboardEvent.state
  var repeated: U8 = 0
  var pad: U16 = 0
  var scan: U32 = 0  // low byte is SDL_MouseButtonEvent.button
  var x: I32 = 0      // also SDL_Keysym.sym
  var y: I32 = 0      // low 16 bits are SDL_Keysym.mod
  var reserved: U32 = 0
  var tail1: U64 = 0
  var tail2: U64 = 0
  var tail3: U64 = 0

struct Rect
  let x: I32
  let y: I32
  let w: I32
  let h: I32

  new create(x': I32, y': I32, w': I32, h': I32) =>
    x = x'
    y = y'
    w = w'
    h = h'

  fun contains(px: I32, py: I32): Bool =>
    (px >= x) and (px < (x + w)) and (py >= y) and (py < (y + h))

class Screen
  var _window: Handle = Handle
  var _renderer: Handle = Handle
  var _ttf: Bool = false
  let _fonts: Array[Handle] = Array[Handle]
  var small: Handle = Handle
  var mono: Handle = Handle
  var label: Handle = Handle
  var key: Handle = Handle
  var large: Handle = Handle
  var readout: Handle = Handle
  var compact: Handle = Handle
  var problem: String = ""

  fun ref open() ? =>
    if @SDL_Init(0x20) != 0 then error end
    if @TTF_Init() != 0 then error end
    _ttf = true
    _window = @SDL_CreateWindow("Relay".cstring(), 0x2fff0000, 0x2fff0000,
      880, 610, 4)
    if _window.is_null() then error end
    _renderer = @SDL_CreateRenderer(_window, -1, 1)
    if _renderer.is_null() then error end
    small = _font("DejaVuSansMono-Bold", 14)?
    mono = _font("DejaVuSansMono", 15)?
    label = _font("DejaVuSans-Bold", 15)?
    key = _font("DejaVuSans", 21)?
    large = _font("DejaVuSans-Bold", 25)?
    readout = _font("DejaVuSansMono", 52)?
    compact = _font("DejaVuSansMono", 39)?

  fun ref _font(name: String, size: I32): Handle ? =>
    let path = "/usr/share/fonts/TTF/" + name + ".ttf"
    let f = @TTF_OpenFont(path.cstring(), size)
    if f.is_null() then error end
    _fonts.push(f)
    f

  fun ref close() =>
    for f in _fonts.values() do @TTF_CloseFont(f) end
    if not _renderer.is_null() then @SDL_DestroyRenderer(_renderer) end
    if not _window.is_null() then @SDL_DestroyWindow(_window) end
    if _ttf then @TTF_Quit() end
    @SDL_Quit()

  fun diagnostic(): String =>
    if problem != "" then return problem end
    recover val String.copy_cstring(@SDL_GetError()) end

  fun ref present(title: String) =>
    @SDL_RenderPresent(_renderer)
    @SDL_SetWindowTitle(_window, title.cstring())

  fun poll(event: Event): Bool => @SDL_PollEvent(event) == 1

  fun ref fill(x: I32, y: I32, w: I32, h: I32, rgb: U32) =>
    @SDL_SetRenderDrawColor(_renderer, (rgb >> 16).u8(), (rgb >> 8).u8(),
      rgb.u8(), 255)
    if @SDL_RenderFillRect(_renderer, Rect(x, y, w, h)) != 0 then
      problem = diagnostic()
    end

  fun ref text(s: String, font: Handle, rgb: U32,
    x: I32, y: I32, width: I32, align: I32 = 0)
  =>
    """Centered vertically on y. align is -1 for left, 0 for center, 1 for right."""
    if s == "" then return end
    for rune in s.runes() do
      if @TTF_GlyphIsProvided32(font, rune) == 0 then
        problem = "Missing glyph in " + s
        return
      end
    end
    let rgba = 0xff000000 or ((rgb and 255) << 16) or
      (rgb and 0xff00) or (rgb >> 16)
    let surface = @TTF_RenderUTF8_Blended(font, s.cstring(), rgba)
    if surface.is_null() then problem = diagnostic(); return end
    let tex = @SDL_CreateTextureFromSurface(_renderer, surface)
    @SDL_FreeSurface(surface)
    if tex.is_null() then problem = diagnostic(); return end
    var w: I32 = 0
    var h: I32 = 0
    if @SDL_QueryTexture(tex, Pointer[U32], Pointer[I32],
      addressof w, addressof h) != 0
    then
      problem = diagnostic()
    elseif w > width then
      problem = "Text too wide (" + w.string() + "px) for " + s
    else
      let offset = ((width - w) * (align + 1)) / 2
      let dst = Rect(x + offset, y - (h / 2), w, h)
      if @SDL_RenderCopy(_renderer, tex, Pointer[None], dst) != 0 then
        problem = diagnostic()
      end
    end
    @SDL_DestroyTexture(tex)
