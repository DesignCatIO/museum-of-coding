import { evaluate } from "./engine.ts";
import { initial, operand, primary, secondary, transition, type Action } from "./state.ts";

const element = (id: string) => document.getElementById(id)!;
const editor = document.querySelector<HTMLInputElement>("#expression")!;
const value = element("value");
const message = element("message");
let state = initial;

function render(): void {
  if (editor.value !== state.text) editor.value = state.text;
  const { status, angle, ans, format, places, text } = state;
  const error = status.kind === "error";
  const result = status.kind === "editing" ? evaluate(text || "0", angle, ans) : status;
  const display = result.kind === "value" ? primary(result.value) : "—";
  value.textContent = display;
  value.classList.toggle("long", display.length > 15);
  element("mode").textContent = angle;
  element("status").textContent = error ? "Error" : status.kind === "value" ? "Result" : "Preview";
  editor.setAttribute("aria-invalid", String(error));
  message.parentElement!.classList.toggle("error", error);
  element("locate").hidden = !error;
  if (status.kind === "error") {
    message.textContent = `${status.message} · column ${status.span.start + 1}`;
  } else {
    message.textContent = status.kind === "value"
      ? "Saved to Ans · Type an operator to continue"
      : "Enter to evaluate · Esc to clear";
  }

  for (const option of ["DEG", "RAD", "scientific", "fixed"]) {
    element(option.toLowerCase()).setAttribute("aria-pressed", String(option === angle || option === format));
  }
  element("places").textContent = String(places);
  (element("less") as HTMLButtonElement).disabled = places === 0;
  (element("more") as HTMLButtonElement).disabled = places === 12;
  const current = operand(state);
  element("operand").textContent = current === undefined ? "—" : primary(current);
  element("answer").textContent = primary(ans);
  element("alternate").textContent = result.kind === "value" ? secondary(result.value, state) : "—";
  document.title = `Precision · ${angle} · ${error ? "Error" : display}`;
}

function dispatch(action: Action, focus = true): void {
  state = transition({
    ...state, selection: { start: editor.selectionStart!, end: editor.selectionEnd! },
  }, action);
  render();
  if (focus) {
    editor.focus();
    editor.setSelectionRange(state.selection.start, state.selection.end);
  }
}

function readEditor(): void {
  dispatch({
    type: "edit", text: editor.value,
    selection: { start: editor.selectionStart!, end: editor.selectionEnd! },
  }, false);
}

editor.addEventListener("input", readEditor);
editor.addEventListener("click", () => {
  if (state.status.kind === "value") readEditor();
});
editor.addEventListener("selectionchange", () => {
  if (editor.selectionStart !== state.selection.start || editor.selectionEnd !== state.selection.end) {
    if (state.status.kind !== "error") readEditor();
  }
});

// Keep native text editing (selection, paste, undo, IME) until a result starts a new entry.
editor.addEventListener("beforeinput", event => {
  if (state.status.kind === "value" && event.inputType === "insertText" && event.data && !event.isComposing) {
    event.preventDefault();
    dispatch({ type: "insert", text: event.data });
  }
});
document.addEventListener("keydown", event => {
  if (event.isComposing || event.metaKey || event.ctrlKey || event.altKey) return;
  const key = event.key;
  const inEditor = event.target === editor;
  if (key === "Escape") dispatch({ type: "clear" });
  else if ((key === "Enter" && inEditor) || key === "=") dispatch({ type: "calculate" });
  else if (!inEditor && key === "Backspace") dispatch({ type: "backspace" });
  else if (!inEditor && /^[0-9a-zπ.+\-*/^()!]$/i.test(key)) dispatch({ type: "insert", text: key });
  else return;
  event.preventDefault();
});

type Key = [label: string, input: string | Action, style?: string, description?: string];

function keypad(id: string, keys: Key[]): void {
  for (const [label, input, style, description] of keys) {
    const button = document.createElement("button");
    button.textContent = label;
    button.className = style ?? "";
    if (description) {
      button.title = description;
      button.setAttribute("aria-label", description);
    }
    button.addEventListener("click", () => dispatch(typeof input === "string" ? { type: "insert", text: input } : input));
    element(id).append(button);
  }
}

keypad("science", [
  ["sin", "sin("], ["cos", "cos("], ["tan", "tan("],
  ["asin", "asin(", "inverse", "Inverse sine"], ["acos", "acos(", "inverse", "Inverse cosine"],
  ["atan", "atan(", "inverse", "Inverse tangent"],
  ["ln", "ln(", "", "Natural logarithm"], ["log", "log10(", "", "Base-10 logarithm"],
  ["exp", "exp(", "", "Exponential"],
  ["√", "sqrt(", "", "Square root"], ["x²", "sq(", "", "Square"], ["xʸ", "^", "", "Power"],
  ["π", "π", "", "Pi"], ["e", "e", "", "Euler's number"], ["x!", "!", "", "Factorial"],
]);
keypad("arithmetic", [
  ["(", "(", "fn"], [")", ")", "fn"], ["Ans", "Ans", "fn", "Stored answer"],
  ["⌫", { type: "backspace" }, "fn", "Backspace"], ["AC", { type: "clear" }, "clear", "Clear expression"],
  ["7", "7"], ["8", "8"], ["9", "9"], ["÷", "÷", "op"], ["1/x", "inv(", "fn", "Reciprocal"],
  ["4", "4"], ["5", "5"], ["6", "6"], ["×", "×", "op"], ["EE", "E", "fn", "Decimal exponent"],
  ["1", "1"], ["2", "2"], ["3", "3"], ["−", "−", "op"], ["=", { type: "calculate" }, "equals", "Evaluate"],
  ["0", "0", "zero"], [".", "."], ["+", "+", "op"],
]);

element("locate").onclick = () => dispatch({ type: "locate" });
for (const angle of ["DEG", "RAD"] as const) {
  element(angle.toLowerCase()).onclick = event => dispatch({ type: "angle", angle }, event.detail > 0);
}
for (const format of ["scientific", "fixed"] as const) {
  element(format).onclick = event => dispatch({ type: "format", format }, event.detail > 0);
}
for (const [id, delta] of [["less", -1], ["more", 1]] as const) {
  element(id).onclick = event => dispatch({ type: "places", places: state.places + delta }, event.detail > 0);
}
render();
editor.focus();
