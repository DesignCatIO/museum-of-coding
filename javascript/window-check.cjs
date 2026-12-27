// Entry point for check-window.sh only. Observe the production window without
// adding a test interface or relaxing renderer isolation in the app itself.
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const { setTimeout: wait } = require('node:timers/promises');
const { app, clipboard } = require('electron');

async function check(window) {
  const page = window.webContents;
  const run = code => page.executeJavaScript(code);
  const id = String(window.getNativeWindowHandle().readUInt32LE());
  function key(...keys) {
    execFileSync('xdotool', ['key', '--window', id, ...keys]);
  }
  const click = selector => run('document.querySelector(' + JSON.stringify(selector) + ').click()');

  async function expect(expression, result, count) {
    const expected = [expression, result, count];
    let actual;
    for (let attempt = 0; attempt < 40; attempt++) {
      actual = await run('[expression.value, result.textContent, tape.children.length]');
      if (expected.every((value, index) => actual[index] === value)) return;
      await wait(30);
    }
    assert.deepEqual(actual, expected);
  }

  async function layout() {
    await wait(200);
    const clipped = await run(`[...document.querySelectorAll('.keys button, .mode button, input, output, aside header, footer')]
      .filter(element => {
        const rect = element.getBoundingClientRect();
        return rect.left < 0 || rect.top < 0 || rect.right > innerWidth || rect.bottom > innerHeight ||
          element.clientHeight + 1 < element.scrollHeight || element.clientWidth + 1 < element.scrollWidth;
      }).map(element => element.id || element.textContent)`);
    assert.deepEqual(clipped, []);
    assert.deepEqual(await run('[innerWidth, innerHeight]'), window.getContentSize());
  }

  window.focus();
  await layout();
  assert.equal(await run('navigator.onLine'), false);
  assert.equal(await run('typeof require'), 'undefined');
  assert.equal(await run('document.activeElement === expression'), true);
  key('2', 'plus', '3', 'asterisk', '4', 'Return');
  await expect('2+3*4', '14', 1);
  key('asterisk', '2', 'Return');
  await expect('Ans*2', '28', 2);
  for (const text of ['sin(', '3', '0', ')']) await click('[data-insert="' + text + '"]');
  await click('#equals');
  await expect('sin(30)', '0.5', 3);
  await page.insertText('sqrt(');
  key('Up', 'Up');
  await expect('Ans*2', '28', 3);
  key('Down', 'Down');
  await expect('sqrt(', '…', 3);
  key('Escape');
  await expect('', '0', 3);
  await click('[data-mode="RAD"]');
  await page.insertText('cos(pi)');
  key('Return');
  await expect('cos(pi)', '-1', 4);
  key('1', 'slash', '0', 'Return');
  await expect('1/0', 'Division by zero', 4);
  key('BackSpace', '2', 'Return');
  await expect('1/2', '0.5', 5);
  key('Escape');
  await expect('', '0', 5);
  const markup = '<img src=x onerror=alert(1)>';
  clipboard.writeText(markup);
  page.paste();
  await expect(markup, '…', 5);
  key('Return');
  await expect(markup, 'Expected a value at 1', 5);
  assert.equal(await run('document.querySelector("img") === null'), true);
  key('Escape');
  await expect('', '0', 5);
  await run(`document.querySelector('[data-insert="7"]').focus()`);
  key('Return');
  await expect('7', '7', 5);
  key('Return');
  await expect('7', '7', 6);
  await page.insertText('170!');
  key('Return');
  await expect('170!', '7.25741561531e+306', 7);
  await layout();
  window.setSize(736, 504);
  await layout();
  console.log('Offline window checks passed');
  window.close();
}

app.once('browser-window-created', (_, window) => {
  window.webContents.once('did-finish-load', () => {
    check(window).catch(error => {
      console.error(error);
      app.exit(1);
    });
  });
});
require('./main.cjs');
