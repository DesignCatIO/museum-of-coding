export type Angle = "DEG" | "RAD";
export interface Span { start: number; end: number }
export type Outcome =
  | { kind: "value"; value: number }
  | { kind: "error"; message: string; span: Span };

export const maxLength = 512;
const maxDepth = 48;

interface Token extends Span { text: string }
class Fault extends Error {
  readonly span: Span;
  constructor(message: string, span: Span) {
    super(message);
    this.span = span;
  }
}

function tokenize(source: string): Token[] {
  if (source.length > maxLength) {
    throw new Fault("Limit the expression to 512 characters", { start: maxLength, end: source.length });
  }
  const tokens: Token[] = [];
  const pattern = /\s+|(?:\d+\.?\d*|\.\d+)(?:[eE][+−-]?\d+)?|[a-zA-Z]+\d*|./gu;
  for (const match of source.matchAll(pattern)) {
    if (!match[0].trim()) continue;
    const span = { start: match.index, end: match.index + match[0].length };
    if (!/^[a-zA-Z0-9π.()!+*/^×÷−-]/.test(match[0])) {
      throw new Fault(`Unsupported character “${match[0]}”`, span);
    }
    const text = match[0].toLowerCase().replace("−", "-").replace("×", "*").replace("÷", "/");
    tokens.push({ text, ...span });
  }
  tokens.push({ text: "", start: source.length, end: source.length });
  return tokens;
}

function finite(value: number, at: Token): number {
  if (Number.isNaN(value)) throw new Fault("No real result", at);
  if (!Number.isFinite(value)) throw new Fault("Numeric overflow", at);
  return value === 0 ? 0 : value;
}

function factorial(x: number, at: Token): number {
  if (!Number.isInteger(x) || x < 0) throw new Fault("Factorial needs a nonnegative integer", at);
  if (x > 170) throw new Fault("Factorial overflows above 170", at);
  let product = 1;
  for (let i = 2; i <= x; i++) product *= i;
  return product;
}

function call(fn: Token, x: number, angle: Angle): number {
  const deg = angle === "DEG";
  const radians = deg ? (x % 360) * (Math.PI / 180) : x;
  const output = deg ? 180 / Math.PI : 1;
  switch (fn.text) {
    case "sin": return Math.sin(radians);
    case "cos": return Math.cos(radians);
    case "tan":
      if (Math.abs(Math.cos(radians)) < Math.max(1e-14, Math.abs(radians) * Number.EPSILON))
        throw new Fault("Tangent is undefined near this angle", fn);
      return Math.tan(radians);
    case "asin": case "acos":
      if (Math.abs(x) > 1) throw new Fault("Use an input between −1 and 1", fn);
      return (fn.text === "asin" ? Math.asin(x) : Math.acos(x)) * output;
    case "atan": return Math.atan(x) * output;
    case "ln": case "log": case "log10":
      if (x <= 0) throw new Fault("Logarithms need a positive input", fn);
      return fn.text === "ln" ? Math.log(x) : Math.log10(x);
    case "sqrt":
      if (x < 0) throw new Fault("Square root needs a nonnegative input", fn);
      return Math.sqrt(x);
    case "exp": return Math.exp(x);
    case "sq": return x * x;
    case "inv":
      if (x === 0) throw new Fault("Cannot divide by zero", fn);
      return 1 / x;
    case "fact": return factorial(x, fn);
    default: throw new Fault("Unknown function", fn);
  }
}

const precedence = new Map([["+", 1], ["-", 1], ["*", 2], ["/", 2], ["^", 4]]);

export function evaluate(source: string, angle: Angle, ans: number): Outcome {
  try {
    const tokens = tokenize(source);
    let index = 0;
    const next = () => tokens[index]!;
    const take = () => tokens[index++]!;

    function group(depth: number): number {
      const open = take();
      const value = expression(1, depth + 1);
      if (next().text !== ")") {
        if (next().text) throw new Fault("Expected an operator or )", next());
        throw new Fault("Missing closing parenthesis", open);
      }
      take();
      return value;
    }

    function prefix(depth: number): number {
      const token = next();
      if (token.text === "(") return group(depth);
      if (!token.text) throw new Fault("Enter a number or function", token);
      take();
      switch (token.text) {
        case "+": return expression(3, depth + 1);
        case "-": return -expression(3, depth + 1);
        case "pi": case "π": return Math.PI;
        case "e": return Math.E;
        case "ans": return ans;
      }
      if (/^(?:\d|\.\d)/.test(token.text)) return Number(token.text);
      if (/^[a-z]/.test(token.text)) {
        if (next().text !== "(") throw new Fault("Unknown name or missing (", token);
        return call(token, group(depth), angle);
      }
      throw new Fault("Expected a number, name or (", token);
    }

    function expression(min: number, depth: number): number {
      const start = next();
      if (depth > maxDepth) throw new Fault("Too many nested operations", start);
      let left = finite(prefix(depth), start);
      while (next().text === "!") left = factorial(left, take());
      while (true) {
        const power = precedence.get(next().text);
        if (power === undefined || power < min) return left;
        const op = take();
        // Equal binding power on the right makes exponentiation right-associative.
        const right = expression(op.text === "^" ? power : power + 1, depth + 1);
        switch (op.text) {
          case "+": left += right; break;
          case "-": left -= right; break;
          case "*": left *= right; break;
          case "/":
            if (right === 0) throw new Fault("Cannot divide by zero", op);
            left /= right;
            break;
          case "^":
            if (left === 0 && right < 0) throw new Fault("Cannot divide by zero", op);
            left **= right;
            break;
        }
        left = finite(left, op);
      }
    }

    const value = expression(1, 0);
    if (next().text) {
      const token = next();
      if (token.text.startsWith(".")) throw new Fault("Check the decimal point", token);
      if (token.text === ")") throw new Fault("Unmatched closing parenthesis", token);
      throw new Fault("Expected an operator", token);
    }
    return { kind: "value", value };
  } catch (error) {
    if (!(error instanceof Fault)) throw error;
    return { kind: "error", message: error.message, span: { start: error.span.start, end: error.span.end } };
  }
}
