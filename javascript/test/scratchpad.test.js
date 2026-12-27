import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Scratchpad } from '../scratchpad.js';

function commit(pad, text) {
  pad.edit(text);
  pad.calculate();
}

test('operators reuse the full result, new digits replace, duplicate Enter is inert', () => {
  const pad = new Scratchpad();
  commit(pad, '1/3');
  pad.calculate();
  assert.equal(pad.tape.length, 1);
  assert.deepEqual(pad.insertion('8', 3, 3), { text: '8', start: 0, end: 3 });
  assert.deepEqual(pad.insertion('×', 3, 3), { text: 'Ans×', start: 0, end: 3 });
  commit(pad, pad.insertion('*3', 3, 3).text);
  assert.equal(pad.ans, 1);
  pad.edit('2+3');
  assert.deepEqual(pad.insertion('4', 2, 3), { text: '4', start: 2, end: 3 });
});

test('two steps back and forward restore a draft and angle mode', () => {
  const pad = new Scratchpad();
  commit(pad, '2+3');
  commit(pad, 'sin(30)');
  pad.setMode('RAD');
  commit(pad, 'cos(pi)');
  pad.edit('sqrt(');
  pad.step(-1);
  assert.equal(pad.text, 'cos(pi)');
  pad.step(-1);
  assert.equal(pad.entry.line, 2);
  assert.equal(pad.mode, 'DEG');
  pad.step(1);
  pad.step(1);
  assert.equal(pad.mode, 'RAD');
  assert.equal(pad.text, 'sqrt(');
  assert.equal(pad.selected, -1);
  assert.equal(pad.ans, -1);
  pad.edit('');
  pad.step(-1);
  assert.equal(pad.text, 'cos(pi)');
  pad.step(1);
  assert.equal(pad.text, '');
});

test('errors stay editable, never change Ans and never enter the tape', () => {
  const pad = new Scratchpad();
  commit(pad, '40');
  for (const bad of ['1/0', 'sqrt(-4)', '1e308*10', '<script>alert(1)</script>']) {
    commit(pad, bad);
    assert.equal(pad.text, bad);
    assert.ok(pad.error);
    assert.equal(pad.committed, false);
    assert.equal(pad.ans, 40);
    assert.equal(pad.tape.length, 1);
    pad.step(-1);
    pad.step(1);
    assert.ok(pad.error);
  }
  commit(pad, 'Ans+2');
  assert.equal(pad.ans, 42);
  assert.equal(pad.error, '');
});

test('browse limits and edits leave the original tape intact', () => {
  const pad = new Scratchpad();
  pad.step(-1);
  for (let i = 1; i <= 101; i++) commit(pad, String(i));
  assert.equal(pad.tape.length, 100);
  pad.browse(0);
  pad.step(-1);
  assert.equal(pad.entry.line, 2);
  pad.edit('4');
  assert.equal(pad.tape[0].text, '2');
  assert.equal(pad.draft, undefined);
});
