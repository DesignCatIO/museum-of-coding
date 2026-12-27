use "../engine"
use "time"

class Panel
  let _s: Screen
  let _keys: Array[Command] val = Keys.all()
  let _calc: Calculator = Calculator
  let _tape: Array[(String, String, Bool)] = Array[(String, String, Bool)](12)
  var _lines: USize = 0
  var _focus: USize = 38
  var _hover: USize = 38
  var _lit: USize = 38
  var _until: U64 = 0
  var _dirty: Bool = true

  new create(screen: Screen) => _s = screen

  fun ref handle(e: Event): Bool =>
    match e.kind
    | 0x100 => return false // SDL_QUIT
    | 0x200 =>
      if e.detail == 14 then return false end // close
      if e.detail == 11 then _hover = 38 end // pointer left
      _dirty = true
    | 0x400 => // motion
      let index = Keys.hit(e.x, e.y)
      if _hover != index then
        _dirty = true
        _hover = index
      end
    | 0x401 => // primary button down
      if (e.scan and 255) == 1 then
        let index = Keys.hit(e.x, e.y)
        if index < 38 then _press(index) end
      end
    | 0x300 => // SDL_KEYDOWN only, never consume the matching text event
      if (e.repeated != 0) and (e.x != 8) then return true end
      if ((e.y and 0xc0) != 0) and (e.x == 'q') then return false end
      if (e.y and 0xfc0) != 0 then return true end
      let shift = (e.y and 3) != 0
      match e.x
      | 9 =>
        _focus = if _focus == 38 then
          if shift then 37 else 0 end
        else
          (_focus + (if shift then 37 else 1 end)) % 38
        end
        _dirty = true
      | 32 => if _focus < 38 then _press(_focus) end
      else
        match Keys.shortcut(e.x, shift)
        | let c: Command =>
          for (i, k) in _keys.pairs() do
            if k is c then _press(i); break end
          end
        end
      end
    end
    true

  fun ref _press(index: USize) =>
    try
      let c = _keys(index)?
      _calc.press(c)
      _lit = index
      _until = Time.millis() + 145
      _focus = index
      _dirty = true
      if c is Clear then
        _lines = 0
        _tape.clear()
        return
      end
      let cmd = match c
        | let d: U8 => "IN"
        | Dot => "IN"
        | Back => "DEL"
        else Label(c)
        end
      // A multi-digit entry takes one line on the paper.
      if (cmd == "IN") and (_lines > 0) and (_tape(_tape.size() - 1)?._1 == "IN") then
        _tape.pop()?
      else
        _lines = _lines + 1
      end
      let value = if _calc.fault() == "" then _calc.display() else "ERROR" end
      _tape.push((cmd, value, c is Equals))
      if _tape.size() > 11 then _tape.shift()? end
    end

  fun ref draw() =>
    if (_lit != 38) and (Time.millis() >= _until) then
      _lit = 38
      _dirty = true
    end
    if not _dirty then return end
    _dirty = false
    _s.fill(0, 0, 880, 610, 0x18232c)
    _receipt()
    _readout()
    for (i, c) in _keys.pairs() do _button(i, c) end
    let status = if _calc.fault() == "" then _calc.display() else _calc.fault() end
    let mode = if _calc.degrees() then "DEG" else "RAD" end
    _s.present("Relay  /  " + mode + "  /  " + status)

  fun ref _readout() =>
    // Three stepped signal bars, repeated in the paper footer.
    var bar: I32 = 0
    while bar < 3 do
      _s.fill(330 + (bar * 9), 39 - (bar * 7), 6, 7 + (bar * 7), 0xff8954)
      bar = bar + 1
    end
    _s.text("RELAY", _s.large, 0xf1f2ed, 369, 35, 110, -1)
    _s.text("PONY  /  SCIENTIFIC", _s.small, 0xb6c9d2, 488, 36, 198, -1)
    let failed = _calc.fault() != ""
    let bg: U32 = if failed then 0xffcaa7 else 0xc6f695 end
    _s.fill(327, 65, 531, 124, 0x0d171c)
    _s.fill(330, 68, 525, 118, bg)
    let pending = _calc.pending()
    if failed then
      _s.text(_calc.fault(), _s.label, 0x802b17, 346, 90, 248, -1)
    elseif pending == "" then
      _s.text("OUTPUT", _s.small, 0x395d37, 346, 90, 100, -1)
    end
    _s.text(pending, _s.mono, 0x203325, 597, 90, 241, 1)
    let value = _calc.display()
    let font = if value.size() > 15 then _s.compact else _s.readout end
    _s.text(value, font, 0x192f21, 346, 140, 492, 1)

  fun ref _button(i: USize, c: Command) =>
    let r = Keys.bounds(i)
    let mode = i >= 36
    let number = (i >= 14) and ((i % 6) >= 2) and ((i % 6) <= 4)
    let math = (i >= 11) and ((i % 6) == 5)
    let active = ((c is Degrees) and _calc.degrees()) or
      ((c is Radians) and (not _calc.degrees()))
    let accent = (c is Equals) or (c is Clear)
    let bg: U32 =
      if _lit == i then 0xffedb0
      elseif active then 0xc6f695
      elseif accent then 0xff8954
      elseif number then 0xe6ebeb
      elseif math then 0xa8c9da
      else 0x344753
      end
    let fg: U32 = if bg == 0x344753 then 0xf5f8f6 else 0x18232c end
    if not mode then _s.fill(r.x, r.y + 3, r.w, r.h, 0x0c151b) end
    if (_focus == i) or (_hover == i) then
      let edge: U32 = if _focus == i then 0xc6f695 else 0x86a4b6 end
      _s.fill(r.x - 3, r.y - 3, r.w + 6, r.h + 6, edge)
      _s.fill(r.x - 1, r.y - 1, r.w + 2, r.h + 2, 0x18232c)
    end
    _s.fill(r.x, r.y, r.w, r.h, bg)
    let font = if mode then _s.small
      elseif number or math then _s.large
      else _s.key end
    _s.text(Label(c), font, fg, r.x, r.y + (r.h / 2), r.w - 8)

  fun ref _rule(y: I32) =>
    var x: I32 = 40
    while x < 287 do
      _s.fill(x, y, 5, 1, 0x888c84)
      x = x + 9
    end

  fun ref _receipt() =>
    let ink: U32 = 0x252f33
    let paper: U32 = 0xfff8e6
    _s.fill(17, 19, 294, 14, 0x0c151b)
    _s.fill(24, 26, 280, 553, paper)
    _s.fill(24, 26, 280, 5, 0xd9d0b8)
    // Cut edge of the paper roll.
    var tooth: I32 = 0
    while tooth < 28 do
      var j: I32 = 0
      while j < 5 do
        _s.fill(24 + (tooth * 10) + j, 579 + j, 10 - (j * 2), 1, paper)
        j = j + 1
      end
      tooth = tooth + 1
    end
    _s.text("COMMAND TAPE", _s.label, ink, 40, 59, 190, -1)
    _s.text("FIFO", _s.small, 0x94502b, 231, 59, 57, 1)
    _rule(83)
    var y: I32 = 109
    if _lines == 0 then
      _s.text("Ready for input", _s.mono, 0x555c58, 40, y, 248, -1)
      _s.text("Enter     Evaluate", _s.mono, ink, 40, 386, 248, -1)
      _s.text("F9        Change sign", _s.mono, ink, 40, 421, 248, -1)
      _s.text("Delete    Clear entry", _s.mono, ink, 40, 456, 248, -1)
      _s.text("Esc       Clear tape", _s.mono, ink, 40, 491, 248, -1)
    end
    for (i, line) in _tape.pairs() do
      (let action, let result, let answer) = line
      let seq = ((_lines - _tape.size()) + i) + 1
      let index = if seq < 10 then "0" + seq.string() else (seq % 100).string() end
      if answer then _s.fill(32, y - 17, 264, 34, 0xd8edbe) end
      _s.text(index, _s.small, 0x6a706a, 39, y, 22, -1)
      _s.text(action, _s.label, 0x95442a, 65, y, 46)
      _s.text(result, _s.mono, ink, 113, y, 176, 1)
      y = y + 39
    end
    _rule(524)
    _s.text("LINES   " + _lines.string(), _s.small, ink, 40, 551, 191, -1)
    var bar: I32 = 0
    while bar < 3 do
      _s.fill(264 + (bar * 9), 553 - (bar * 4), 6, 5 + (bar * 4), ink)
      bar = bar + 1
    end
