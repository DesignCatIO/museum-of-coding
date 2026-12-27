import { evaluate, maxLength, type Angle, type Outcome, type Span } from "./engine.ts";

export type Format = "fixed" | "scientific";
export interface State {
  text: string;
  selection: Span;
  angle: Angle;
  ans: number;
  format: Format;
  places: number;
  status: { kind: "editing" } | Outcome;
}

export type Action =
  | { type: "edit"; text: string; selection: Span }
  | { type: "insert"; text: string }
  | { type: "backspace" }
  | { type: "clear" }
  | { type: "calculate" }
  | { type: "locate" }
  | { type: "angle"; angle: Angle }
  | { type: "format"; format: Format }
  | { type: "places"; places: number };

export const initial: State = {
  text: "", selection: { start: 0, end: 0 }, status: { kind: "editing" },
  angle: "DEG", ans: 0, format: "scientific", places: 6,
};

function replace(state: State, input: string): State {
  let { text, selection: { start, end } } = state;
  if (state.status.kind === "value" && input) {
    text = /^[+−*/^×÷!\-]/.test(input) ? "Ans" : "";
    start = end = text.length;
  }
  if (!input && start === end) start = Math.max(0, start - 1);
  const caret = start + input.length;
  return {
    ...state, text: text.slice(0, start) + input + text.slice(end),
    selection: { start: caret, end: caret }, status: { kind: "editing" },
  };
}

export function transition(state: State, action: Action): State {
  switch (action.type) {
    case "edit":
      return { ...state, text: action.text, selection: action.selection, status: { kind: "editing" } };
    case "insert": return replace(state, action.text);
    case "backspace": return replace(state, "");
    case "clear": return { ...state, text: "", selection: initial.selection, status: { kind: "editing" } };
    case "locate":
      return state.status.kind === "error" ? { ...state, selection: state.status.span } : state;
    case "calculate": {
      const status = evaluate(state.text, state.angle, state.ans);
      switch (status.kind) {
        case "error": return { ...state, status };
        case "value": {
          const end = state.text.length;
          return { ...state, status, ans: status.value, selection: { start: end, end } };
        }
        default: return status satisfies never;
      }
    }
    case "angle": return { ...state, angle: action.angle };
    case "format": return { ...state, format: action.format };
    case "places": return { ...state, places: Math.min(12, Math.max(0, action.places)) };
    default: return action satisfies never;
  }
}

export function primary(value: number): string {
  const rounded = Number(value.toPrecision(13));
  // A rounded maximum double can itself exceed the finite range.
  return Number.isFinite(rounded) ? String(rounded) : value.toExponential(12);
}

export function secondary(value: number, { format, places }: State): string {
  if (format === "scientific") return value.toExponential(places);
  if (Math.abs(value) >= 1e21) {
    return value.toLocaleString("en-US", { useGrouping: false, minimumFractionDigits: places, maximumFractionDigits: places });
  }
  const fixed = value.toFixed(places);
  return Number(fixed) === 0 ? fixed.replace(/^-/, "") : fixed;
}

// Inspect the operand immediately to the left of the caret, including closed calls.
export function operand(state: State): number | undefined {
  if (state.text.length > maxLength) return;
  if (state.status.kind === "value") return state.ans;
  const source = state.text.slice(0, state.selection.end).trimEnd();
  const body = source.replace(/!+$/, "");
  let start: number | undefined;
  if (body.endsWith(")")) {
    let depth = 0;
    for (let i = body.length - 1; i >= 0; --i) {
      if (body[i] === ")") depth++;
      if (body[i] === "(" && --depth === 0) {
        start = i - (body.slice(0, i).match(/[a-z]+\d*\s*$/i)?.[0].length ?? 0);
        break;
      }
    }
  } else {
    start = body.match(/(?:\d+\.?\d*|\.\d+)(?:e[+−-]?\d+)?$|[a-z]+\d*$|π$/i)?.index;
  }
  if (start === undefined) return;
  const unary = source.slice(0, start).match(/(?:^|[(+*/^×÷−-])\s*([−-]\s*)$/);
  if (unary) start -= unary[1]!.length;
  const result = evaluate(source.slice(start), state.angle, state.ans);
  return result.kind === "value" ? result.value : undefined;
}
