# Preloaded by Qode. Test the very same tree of Qt objects as a normal launch.
assert = require 'node:assert/strict'
{execFileSync} = require 'node:child_process'
wait = -> new Promise (resolve) -> setTimeout resolve, 80

test = ->
  {QFontMetrics, QApplication} = require '@nodegui/nodegui'
  {window, readout, status, operator, keys, list, brand} = global.demitasse
  assert.equal QApplication.platformName(), 'xcb'
  id = String window.winId()
  xdo = (args...) -> execFileSync 'xdotool', args, timeout: 3000
  type = (args...) ->
    xdo 'key', '--window', id, ...args
    await wait()
  click = (names...) ->
    for name in names
      assert.ok keys[name].isVisible(), name
      keys[name].click()
  expect = (s) -> assert.equal readout.text(), s
  layout = ->
    widgets = [brand, readout, status, operator, list, ...Object.values keys]
    for w in widgets when w.isVisible()
      rect = w.geometry()
      assert.ok rect.left() >= 0 and rect.left() + w.width() <= window.width()
      assert.ok rect.top() >= 0 and rect.top() + w.height() <= window.height()
      if w.text?
        metrics = new QFontMetrics w.font()
        assert.ok metrics.horizontalAdvance(w.text()) + 6 <= w.width(), w.text()
        assert.ok metrics.height() <= w.height(), w.text()
    console.log "Layout #{window.width()} × #{window.height()} passed"

  xdo 'windowfocus', '--sync', id
  await wait()
  assert.ok keys['0'].hasFocus()
  expect '0'
  layout()
  click '1', 'store', '2', 'store'
  list.setCurrentRow 0
  for hide in [false, true]
    if hide
      click 'memory'
      await wait()
      assert.ok not list.isVisible()
    click 'AC', '3', '0', 'trig0'
    expect '0.5'
    click 'inverse'
    assert.deepEqual (keys["trig#{i}"].text() for i in [0..2]), ['asin', 'acos', 'atan']
    click 'trig0'
    expect '30'
    click 'inverse'
    for digit in '0123456789'
      click 'AC', digit
      expect digit
    assert.ok window.isVisible()
  click 'memory'
  await wait()
  assert.equal list.currentRow(), 0
  click 'recall'
  expect '1'
  click 'remove'
  assert.equal list.count(), 1
  console.log 'Memory, clicks, digits, DEG and inverse bank passed'

  click 'AC', '1', '7', '0', 'factorial'
  assert.match readout.text(), /e\+306$/
  window.resize 1, 1
  await wait()
  layout()
  await type 'Escape', '2', 'plus', '3', 'asterisk', '4', 'Return'
  expect '20'
  await type 'Escape', '3', '0', 's'
  expect '0.5'
  await type 'i', 's'
  expect '0.5'
  await type 'shift+s'
  expect '30'
  await type 'i', 'd', 'p', 'c'
  assert.equal keys.angle.text(), 'RAD'
  expect '-1'
  await type 'Escape', '7', 'slash', '0', 'Return'
  assert.match status.text(), /Division by zero/
  assert.equal operator.text(), '÷'
  await type 'Delete', '2', '1', 'BackSpace', 'Return'
  expect '3.5'
  readout.setFocus()
  await wait()
  assert.ok readout.hasFocus()
  await type 'ctrl+a'
  assert.equal readout.selectedText(), '3.5'
  await type '8', 'period', '2'
  expect '8.2'
  await type 'Escape', '2', 'asciicircum', '3', 'Return'
  expect '8'
  await type 'Escape', '5', 'exclam'
  expect '120'
  list.setFocus()
  await wait()
  await type 'Escape', '2', 'plus', '2', 'Return'
  expect '4'
  console.log 'Keyboard, angle changes, recovery and Qt selection passed'
  window.close()
  assert.ok not window.isVisible()
  console.log 'Window closed'

setTimeout (->
  test().catch (error) ->
    console.error error
    process.exit 1
), 500
