## Inspect graphics handles and Qt text metrics on an isolated display.
function test_figure ()
  f = phase_console ();
  unwind_protect
    h = guidata (f);
    for repeat = 1:8
      press (f, "DEG");
      submit (f, "cos(60)");
      check_sample (f, h, 60, .5);
      press (f, "RAD");
      submit (f, "cos(pi/3)");
      check_sample (f, h, pi/3, .5);
      submit (f, "2*sin(-pi/6)");
      check_sample (f, h, -pi/6, -.5);
      assert (get (h.output, "string"), "-1");
    endfor
    submit (f, "-1.23456789012345e+202");
    check_labels (f);
    submit (f, "2.4!");
    check_labels (f);
    submit (f, "sin(1200000)");
    assert (all (get (h.ax, "xlim") .* [1 -1] < [1200000 -1200000]));
    check_labels (f);
    submit (f, "sin(-1.23456789e-107)");
    check_labels (f);
    press (f, "DEG");
    submit (f, "cos(-360000000)");
    check_sample (f, h, -360000000, 1);
    check_labels (f);
  unwind_protect_cleanup
    close (f);
  end_unwind_protect
  assert (! isgraphics (f));
  disp ("Figure tests passed");
endfunction

function check_labels (f)
  drawnow ();
  for item = findall (f, "type", "uicontrol")'
    box = get (item, "position");
    extent = get (item, "extent");
    assert (all (extent(3:4) <= box(3:4)), ...
            "Text too large for %s", get (item, "string"));
  endfor
endfunction

function check_sample (f, h, x, y)
  assert (findall (f, "type", "axes"), h.ax);
  assert (numel (findall (h.ax, "type", "line")), 3);
  assert (get (h.dot, "xdata"), x, 1e-12);
  assert (get (h.dot, "ydata"), y, 1e-12);
endfunction

function press (f, tag)
  b = findobj (f, "tag", tag);
  callback = get (b, "callback");
  callback (b, []);
endfunction

function submit (f, expression)
  h = guidata (f);
  set (h.edit, "string", expression);
  changed = get (h.edit, "callback");
  changed (h.edit, []);
  press (f, "submit");
endfunction
