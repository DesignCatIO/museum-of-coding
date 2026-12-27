## Keep the displayed expression and the working-precision answer independent.
function s = console_step (s, action, text)
  switch (action)
    case "start"
      s = struct ("mode", "DEG", "answer", 0, "entry", "", ...
                  "committed", false, "problem", "", ...
                  "trace", struct ("name", "sin", "x", 0, "y", 0));
      return;
    case {"DEG", "RAD"}
      if (! strcmp (s.mode, action))
        if (strcmp (action, "DEG"))
          s.trace.x = rad2deg (s.trace.x);
        else
          s.trace.x = deg2rad (s.trace.x);
        endif
        s.mode = action;
        if (s.committed)
          s.entry = "";
        endif
      endif
      return;
    case "submit"
      if (s.committed)
        return;
      endif
      try
        [value, trace] = scalar (s.entry, s.mode, s.answer);
        s.answer = value;
        if (! isempty (trace))
          s.trace = trace;
        endif
        s.committed = true;
        s.problem = "";
      catch err
        s.problem = err.message;
      end_try_catch
      return;
    case "edit"
      s.entry = text;
    case "clear"
      s.entry = "";
    case "erase"
      ## Octave indexes UTF-8 strings by byte. Drop one entire character.
      s.entry = regexprep (s.entry, '.$', '');
    case "insert"
      if (s.committed)
        if (any (strcmp (text, {"+", "-", "*", "/", "^", "!", "^2"})))
          s.entry = "Ans";
        else
          s.entry = "";
        endif
      endif
      s.entry = [s.entry, text];
  endswitch
  s.problem = "";
  s.committed = false;
endfunction
