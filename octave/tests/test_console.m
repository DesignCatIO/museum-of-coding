function test_console ()
  s = console_step ([], "start");
  s = console_step (s, "edit", "1/3");
  s = console_step (s, "submit");
  assert (s.committed);
  s = console_step (s, "insert", "*");
  assert (s.entry, "Ans*");
  s = console_step (s, "insert", "3");
  s = console_step (s, "submit");
  assert (s.answer, 1);
  s = console_step (s, "insert", "7");
  assert (s.entry, "7");
  s = console_step (s, "submit");
  for bad = {"sqrt(-1)", "7/0", "1e999", "1+"}
    s = console_step (s, "edit", bad{1});
    s = console_step (s, "submit");
    assert (! isempty (s.problem) && ! s.committed);
    assert (s.answer, 7);
    assert (s.entry, bad{1});
    s = console_step (s, "clear");
    assert (isempty (s.problem) && isempty (s.entry));
    s = console_step (s, "edit", "Ans*1");
    s = console_step (s, "submit");
    assert (s.answer, 7);
  endfor
  s = console_step (s, "edit", "cos(60)π");
  s = console_step (s, "erase");
  s = console_step (s, "submit");
  assert (s.trace.x, 60);
  s = console_step (s, "RAD");
  assert (s.trace.x, pi / 3, 1e-12);
  assert (s.answer, .5, 1e-12);
  s = console_step (s, "edit", "cos(pi/3)");
  s = console_step (s, "submit");
  assert (s.trace.y, .5, 1e-12);
  s = console_step (s, "DEG");
  assert (s.trace.x, 60, 1e-12);
  disp ("Console tests passed");
endfunction
