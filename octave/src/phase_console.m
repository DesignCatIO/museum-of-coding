function f = phase_console ()
  graphics_toolkit ("qt");
  ink = [24 43 68] / 255;
  blue = [0 91 166] / 255;
  orange = [217 71 22] / 255;
  paper = [1 1 1];
  base = [232 238 244] / 255;
  f = figure ("visible", "off", "name", "Phase", "numbertitle", "off", ...
              "menubar", "none", "toolbar", "none", "resize", "off", ...
              "color", base, "position", [40 40 640 642], ...
              "windowbuttondownfcn", [], "keypressfcn", @key);
  movegui (f, "center");
  set (f, "defaultuicontrolfontname", "DejaVu Sans", ...
       "defaultuicontrolfontunits", "pixels", "defaultuicontrolfontsize", 16, ...
       "defaultuicontrolforegroundcolor", ink, ...
       "defaultuicontrolinterruptible", "off");

  ## One axes, with persistent line objects for the curve, projection and point.
  h.ax = axes ("parent", f, "units", "pixels", "position", [54 448 532 123], ...
               "fontname", "DejaVu Sans", "fontunits", "pixels", "fontsize", 13, ...
               "box", "on", "tickdir", "out", "ticklength", [.006 .01], ...
               "xcolor", ink, "ycolor", ink, "gridcolor", blue, "gridalpha", .20, ...
               "xgrid", "on", "ygrid", "on", "ylim", [-1.15 1.15], ...
               "ytick", [-1 -.5 0 .5 1], "ticklabelinterpreter", "none");
  h.curve = line (h.ax, "color", blue, "linewidth", 2.3);
  h.guide = line (h.ax, "color", orange, "linestyle", "--", "linewidth", 1.2);
  h.dot = line (h.ax, "marker", "o", "markersize", 9, ...
                "markerfacecolor", orange, "markeredgecolor", paper, "linewidth", 1.4);
  label (f, [20 585 56 40], "plot", ink, base, 18);
  h.sample = label (f, [77 585 390 40], "", blue, base, 16);
  h.deg = button (f, [477 586 69 37], "DEG", "DEG", paper, 15);
  h.rad = button (f, [552 586 68 37], "RAD", "RAD", paper, 15);

  label (f, [0 287 640 120], "", paper, ink, 16);
  label (f, [20 350 50 41], ">>", [1 .71 .34], ink, 25);
  h.edit = uicontrol (f, "style", "edit", "position", [74 350 546 41], ...
                      "fontname", "DejaVu Sans Mono", "fontsize", 21, ...
                      "horizontalalignment", "left", "backgroundcolor", paper, ...
                      "callback", @edited, "keypressfcn", @edit_key, ...
                      "tooltipstring", "Enter to evaluate. Escape to clear.");
  h.status = label (f, [20 295 100 46], "ans =", [.70 .84 1], ink, 19);
  h.output = label (f, [120 295 500 46], "", paper, ink, 31);
  set (h.output, "horizontalalignment", "right");

  names = {
    "sin",  "cos",   "tan", "π",   "C", "DEL", "÷", "×";
    "asin", "acos",  "atan","e",   "7", "8",   "9", "−";
    "x²",   "√x",    "1/x", "x!",  "4", "5",   "6", "+";
    "ln",   "log₁₀", "exp", "xʸ",  "1", "2",   "3", "=";
    "(",    ")",     "EE",  "Ans", "0", "",    ".", ""
  };
  tokens = {
    "sin(", "cos(",   "tan(", "pi", "clear", "erase", "/", "*";
    "asin(","acos(",  "atan(","e",  "7", "8", "9", "-";
    "^2",   "sqrt(",  "inv(", "!",  "4", "5", "6", "+";
    "ln(",  "log10(", "exp(", "^",  "1", "2", "3", "submit";
    "(",    ")",      "E",    "Ans","0", "",  ".", ""
  };
  for r = 1:5
    for c = 1:8
      name = names{r,c};
      if (isempty (name))
        continue;
      endif
      rect = [20 + (c-1)*75 + (c>4)*7, 224 - (r-1)*51, 68, 44];
      size_px = 17;
      if (c < 5)
        color = [.82 .89 .96];
      elseif (r == 1 && c <= 6)
        color = [1 .82 .72];
      elseif (c == 8 || r == 1)
        color = [.67 .82 .96];
        size_px = 24;
      else
        color = paper;
        size_px = 21;
      endif
      if (strcmp (name, "0"))
        rect(3) += 75;
      elseif (strcmp (name, "="))
        rect(2) -= 51;
        rect(4) += 51;
        color = [1 .62 .27];
      endif
      b = button (f, rect, name, tokens{r,c}, color, size_px);
      if (strcmp (name, "="))
        h.equals = b;
      endif
    endfor
  endfor
  h.s = console_step ([], "start");
  h.enter = false;
  guidata (f, h);
  refresh_plot (h);
  show_output (f, h);
  set (f, "visible", "on");
  drawnow ();
  uicontrol (h.edit);
endfunction

function handle = label (f, rect, name, fg, bg, size_px)
  handle = uicontrol (f, "style", "text", "position", rect, "string", name, ...
                      "fontname", "DejaVu Sans Mono", "fontsize", size_px, ...
                      "foregroundcolor", fg, "backgroundcolor", bg, ...
                      "horizontalalignment", "left");
endfunction

function b = button (f, rect, name, token, color, size_px)
  b = uicontrol (f, "style", "pushbutton", "position", rect, "string", name, ...
                 "fontsize", size_px, "backgroundcolor", color, "tag", token, ...
                 "tooltipstring", token, "keypressfcn", @key, ...
                 "callback", @(src, event) dispatch (f, token));
endfunction

function refresh_plot (h)
  t = h.s.trace;
  degrees = strcmp (h.s.mode, "DEG");
  unit = pi / 2;
  if (degrees)
    unit = 90;
  endif
  start = -2;
  if (t.x <= -2 * unit || t.x >= 4 * unit)
    start = round (t.x / unit) - 3;
  endif
  ticks = (start:start+6) * unit;
  x = linspace (ticks(1), ticks(end), 481);
  angle = x;
  if (degrees)
    angle = deg2rad (x);
    labels = arrayfun (@(v) sprintf ("%.0f°", v), ticks, "uniformoutput", false);
  elseif (start == -2)
    labels = {"−π", "−π/2", "0", "π/2", "π", "3π/2", "2π"};
  else
    labels = arrayfun (@(v) sprintf ("%.1f", v), ticks, "uniformoutput", false);
  endif
  if (abs (start) > 10000)
    labels(2:2:6) = {""};
  endif
  if (strcmp (t.name, "cos"))
    y = cos (angle);
  else
    y = sin (angle);
  endif
  set (h.ax, "xlim", ticks([1 end]), "xtick", ticks, "xticklabel", labels);
  set (h.curve, "xdata", x, "ydata", y);
  set (h.guide, "xdata", [t.x t.x], "ydata", [-1.15 t.y]);
  set (h.dot, "xdata", t.x, "ydata", t.y);
  set (h.sample, "string", sprintf ("%s(%.9g) = %.8g", t.name, t.x, t.y));
  modes = [h.rad h.deg];
  set (modes(1+degrees), "fontweight", "bold", "backgroundcolor", [1 .62 .27]);
  set (modes(2-degrees), "fontweight", "normal", "backgroundcolor", [1 1 1]);
endfunction

function show_output (f, h)
  if (isempty (h.s.problem))
    result = sprintf ("%.15g", h.s.answer);
    set (h.status, "string", "ans =");
    set (h.output, "foregroundcolor", [1 1 1], "fontsize", 31);
  else
    result = h.s.problem;
    set (h.status, "string", "error");
    set (h.output, "foregroundcolor", [1 .71 .34], "fontsize", 18);
  endif
  set (h.output, "string", result);
  set (f, "name", sprintf ("Phase  |  %s  |  %s", h.s.mode, result));
endfunction

function dispatch (f, token)
  h = guidata (f);
  switch (token)
    case {"DEG", "RAD", "submit", "clear", "erase"}
      h.s = console_step (h.s, token);
    otherwise
      h.s = console_step (h.s, "insert", token);
  endswitch
  guidata (f, h);
  if (any (strcmp (token, {"submit", "DEG", "RAD"})))
    refresh_plot (h);
  endif
  ## Before focus loss the Octave property can still be empty while Qt
  ## contains new text. Force an update even when Escape clears that line.
  if (strcmp (token, "clear") && isempty (get (h.edit, "string")))
    set (h.edit, "string", " ");
  endif
  set (h.edit, "string", h.s.entry);
  show_output (f, h);
  if (h.s.committed)
    uicontrol (h.equals);
  else
    uicontrol (h.edit);
  endif
endfunction

## Qt commits the line on both Return and focus loss. Only Return evaluates.
function edit_key (src, event)
  f = ancestor (src, "figure");
  if (any (strcmp (event.Key, {"return", "enter"})))
    h = guidata (f);
    h.enter = true;
    guidata (f, h);
  elseif (strcmp (event.Key, "escape"))
    dispatch (f, "clear");
  elseif (strcmp (event.Key, "q") && any (strcmp (event.Modifier, "control")))
    close (f);
  endif
endfunction

function edited (src, event)
  f = ancestor (src, "figure");
  h = guidata (f);
  submit = h.enter;
  h.enter = false;
  h.s = console_step (h.s, "edit", get (src, "string"));
  guidata (f, h);
  if (submit)
    dispatch (f, "submit");
  endif
endfunction

## Away from the editor, start the next expression and give Qt the caret.
function key (src, event)
  f = ancestor (src, "figure");
  if (any (strcmp (event.Modifier, "control")))
    if (strcmp (event.Key, "q"))
      close (f);
    endif
    return;
  endif
  switch (event.Key)
    case "escape", dispatch (f, "clear");
    case "backspace", dispatch (f, "erase");
    case {"return", "enter", "equal"}, dispatch (f, "submit");
    otherwise
      if (! isempty (regexp (event.Character, '^[A-Za-z0-9.+*/^!()\-]$', 'once')))
        dispatch (f, event.Character);
      endif
  endswitch
endfunction
