import assert from "node:assert/strict";
import { test } from "node:test";
import { initial, operand, primary, secondary, transition, type State } from "../src/state.ts";

function calculate(text: string, state: State = initial) {
  const clear = transition(state, { type: "clear" });
  const edited = transition(clear, { type: "insert", text });
  return transition(edited, { type: "calculate" });
}

test("precision and angle controls preserve Ans, operators continue and digits reset", () => {
  let state = calculate("1/3");
  state = transition(state, { type: "places", places: 2 });
  assert.equal(secondary(state.ans, state), "3.33e-1");
  state = transition(state, { type: "format", format: "fixed" });
  assert.equal(secondary(state.ans, state), "0.33");
  state = transition(state, { type: "angle", angle: "RAD" });
  assert.equal(state.ans, 1/3);
  state = transition(state, { type: "insert", text: "*" });
  assert.equal(state.text, "Ans*");
  state = transition(state, { type: "insert", text: "3" });
  state = transition(state, { type: "calculate" });
  assert.equal(state.ans, 1);
  assert.equal(transition(state, { type: "insert", text: "7" }).text, "7");
  assert.equal(secondary(-0.0001, state), "0.00");
  assert.equal(secondary(1e21, state), "1000000000000000000000.00");
  assert.notEqual(primary(Number.MAX_VALUE), "Infinity");
});

test("errors keep the failed input and let the user recover with Ans", () => {
  let state = calculate("2+3");
  for (const text of ["ln(-3)", "1/0", "1e499", "tan(90)"]) {
    state = calculate(text, state);
    assert.equal(state.text, text);
    assert.equal(state.status.kind, "error");
    assert.equal(state.ans, 5);
  }
  assert.equal(calculate("Ans*2", state).ans, 10);
});

test("replace a selected invalid character and correct an incomplete expression", () => {
  const bad = transition(calculate("12@3"), { type: "locate" });
  assert.deepEqual(bad.selection, { start: 2, end: 3 });
  const fixed = transition(bad, { type: "insert", text: "+" });
  assert.equal(fixed.text, "12+3");
  assert.equal(transition(fixed, { type: "calculate" }).ans, 15);
  assert.equal(transition(fixed, { type: "backspace" }).text, "123");
  const missing = transition(calculate("1+"), { type: "locate" });
  assert.deepEqual(missing.selection, { start: 2, end: 2 });
});

test("current operand follows caret, signed exponents and complete groups", () => {
  for (const [text, value] of [["1+2e-3", .002], ["3*-2", -2], ["3-sqrt(9)", 3],
    ["1+3!", 6], ["1+", undefined]] as const) {
    const end = text.length;
    assert.equal(operand(transition(initial, { type: "edit", text: text+"5", selection: { start: end, end } })), value);
  }
});
