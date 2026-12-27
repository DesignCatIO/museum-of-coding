## Parse one real expression. The last completed sine/cosine supplies plot data.
function [value, trace] = scalar (source, mode, previous)
  if (numel (source) > 384)
    error ("Input exceeds 384 bytes");
  endif
  source = strrep (strrep (source, "−", "-"), "×", "*");
  source = lower (strrep (strrep (source, "÷", "/"), "π", "pi"));
  cursor = 1;
  trace = [];
  value = expression (0, 0);
  if (cursor <= length (source))
    error ("Unexpected input at position %d", cursor);
  endif

  function skip_spaces ()
    while (cursor <= length (source) && isspace (source(cursor)))
      cursor++;
    endwhile
  endfunction

  function parenthesized = group (depth)
    skip_spaces ();
    if (cursor > length (source) || source(cursor) != '(')
      error ("Expected ( at position %d", cursor);
    endif
    cursor++;
    parenthesized = expression (0, depth + 1);
    if (cursor > length (source) || source(cursor) != ')')
      error ("Missing closing parenthesis");
    endif
    cursor++;
  endfunction

  ## Binding levels: sum 1, product 2, sign 3, power 4, factorial 5.
  function x = expression (minimum, depth)
    if (depth > 40)
      error ("Expression nested too deeply");
    endif
    skip_spaces ();
    if (cursor > length (source))
      error ("Missing operand");
    endif
    ch = source(cursor);
    if (ch == '(')
      x = group (depth);
    elseif (ch == '-' || ch == '+')
      cursor++;
      x = expression (3, depth + 1);
      if (ch == '-')
        x = -x;
      endif
    elseif (isalpha (ch))
      name = regexp (source(cursor:end), '^[a-z][a-z0-9]*', "match", "once");
      cursor += length (name);
      switch (name)
        case "pi", x = pi;
        case "e", x = exp (1);
        case "ans", x = previous;
        otherwise
          argument = group (depth);
          x = apply_unary (name, argument, mode);
          if (strcmp (name, "sin") || strcmp (name, "cos"))
            trace = struct ("name", name, "x", argument, "y", x);
          endif
      endswitch
    else
      token = regexp (source(cursor:end), ...
                      '^(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:e[+-]?[0-9]+)?', ...
                      "match", "once");
      if (isempty (token))
        error ("Expected a number at position %d", cursor);
      endif
      cursor += length (token);
      x = str2double (token);
    endif

    while (true)
      check_real (x);
      skip_spaces ();
      if (cursor > length (source))
        break;
      endif
      op = source(cursor);
      switch (op)
        case {"+", "-"}, level = 1;
        case {"*", "/"}, level = 2;
        case "^", level = 4;
        case "!", level = 5;
        otherwise, break;
      endswitch
      if (level < minimum)
        break;
      endif
      cursor++;
      if (op == '!')
        x = apply_unary ("factorial", x, mode);
        continue;
      endif
      ## Only powers accept another operator of the same level on the right.
      y = expression (level + (op != '^'), depth + 1);
      switch (op)
        case "+", x += y;
        case "-", x -= y;
        case "*", x *= y;
        case "/"
          if (y == 0)
            error ("Division by zero");
          endif
          x /= y;
        case "^"
          if (x == 0 && y < 0)
            error ("Division by zero");
          endif
          x = x ^ y;
      endswitch
    endwhile
    if (x == 0)
      x = 0;
    endif
  endfunction
endfunction

function check_real (x)
  if (! isreal (x) || isnan (x))
    error ("Outside the real domain");
  elseif (! isfinite (x))
    error ("Overflow");
  endif
endfunction

function y = apply_unary (name, x, mode)
  degrees = strcmp (mode, "DEG");
  switch (name)
    case "square", y = x * x;
    case "sqrt", y = sqrt (x);
    case "inv"
      if (x == 0)
        error ("Division by zero");
      endif
      y = 1 / x;
    case "factorial"
      if (x < 0 || fix (x) != x)
        error ("Factorial needs a nonnegative integer");
      elseif (x > 170)
        error ("Overflow above 170!");
      endif
      y = factorial (x);
    case {"ln", "log10", "log"}
      if (x <= 0)
        error ("Logarithms need positive inputs");
      endif
      if (strcmp (name, "ln"))
        y = log (x);
      else
        y = log10 (x);
      endif
    case "exp", y = exp (x);
    case {"sin", "cos", "tan"}
      if (! degrees)
        x = rad2deg (x);
      endif
      if (abs (x) > 360 * 1e6)
        error ("Angle exceeds one million turns");
      endif
      switch (name)
        case "sin"
          ## Avoid losing small angles when sind shifts by 180 to wrap.
          if (abs (x) < 45)
            y = sin (deg2rad (x));
          else
            y = sind (x);
          endif
        case "cos", y = cosd (x);
        case "tan"
          if (abs (mod (x, 180) - 90) <= 2 * eps (max (90, abs (x))))
            error ("Undefined tangent");
          endif
          y = tand (x);
      endswitch
    case {"asin", "acos", "atan"}
      switch (name)
        case "asin", y = asin (x);
        case "acos", y = acos (x);
        case "atan", y = atan (x);
      endswitch
      if (degrees)
        y = rad2deg (y);
      endif
    otherwise
      error ("Unknown function");
  endswitch
endfunction
