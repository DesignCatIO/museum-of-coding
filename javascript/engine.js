export const MAX_LENGTH = 512;
const MAX_DEPTH = 48;

export class CalculationError extends Error {}

function fail(message) {
  throw new CalculationError(message);
}

function checked(value) {
  if (Number.isNaN(value)) fail('No real result');
  if (!Number.isFinite(value)) fail('Overflow');
  return value === 0 ? 0 : value;
}

function divide(a, b) {
  if (b === 0) fail('Division by zero');
  return a / b;
}

function factorial(n) {
  if (!Number.isInteger(n) || n < 0) fail('Factorial needs a nonnegative integer');
  if (n > 170) fail('Overflow · maximum is 170!');
  let result = 1;
  for (let i = 2; i <= n; i++) result *= i;
  return result;
}

function trig(name, x, degrees) {
  const quarter = degrees ? 90 : Math.PI / 2;
  const turns = x / quarter;
  if (Math.abs(turns) > 1e9) fail('Angle too large');
  const nearest = Math.round(turns);
  // Resolve exact quarter turns before calling Math.tan, which otherwise
  // returns a large finite approximation at π/2.
  if (Math.abs(turns - nearest) <= 2 * Number.EPSILON * Math.abs(turns)) {
    const quadrant = ((nearest % 4) + 4) % 4;
    if (name === 'sin') return [0, 1, 0, -1][quadrant];
    if (name === 'cos') return [1, 0, -1, 0][quadrant];
    if (quadrant % 2) fail('Tangent is undefined here');
    return 0;
  }
  return Math[name](degrees ? (x % 360) * (Math.PI / 180) : x);
}

function call(name, x, degrees) {
  switch (name) {
    case 'sqr': return x * x;
    case 'sqrt':
      if (x < 0) fail('Square root needs a nonnegative value');
      return Math.sqrt(x);
    case 'inv': return divide(1, x);
    case 'fact': return factorial(x);
    case 'exp': return Math.exp(x);
    case 'log': case 'log10': case 'ln':
      if (x <= 0) fail('Logarithm needs a positive value');
      return name === 'ln' ? Math.log(x) : Math.log10(x);
    case 'sin': case 'cos': case 'tan': return trig(name, x, degrees);
    case 'asin': case 'acos': case 'atan':
      if (name !== 'atan' && Math.abs(x) > 1) fail('Input must be between −1 and 1');
      return Math[name](x) * (degrees ? 180 / Math.PI : 1);
    default: fail('Unknown function');
  }
}

export function evaluate(text, mode = 'DEG', ans = undefined) {
  if (text.length > MAX_LENGTH) fail('Maximum length is 512 characters');
  const source = text.replaceAll('−', '-').replaceAll('×', '*').replaceAll('÷', '/');
  const token = /\s*(?:(\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[a-zA-Z][a-zA-Z0-9]*|\S)/y;
  let current, number, position;

  function advance() {
    const match = token.exec(source);
    current = match?.[0].trim().toLowerCase() ?? '';
    number = match?.[1] !== undefined;
    position = match ? token.lastIndex - current.length + 1 : source.length + 1;
  }

  function atom(depth) {
    const word = current;
    if (number) {
      advance();
      return Number(word);
    }
    if (word === '-' || word === '+') {
      advance();
      return (word === '-' ? -1 : 1) * expression(3, depth + 1);
    }
    if (word === 'π' || word === 'pi' || word === 'e' || word === 'ans') {
      advance();
      if (word === 'ans') return ans ?? fail('No previous answer');
      return word === 'e' ? Math.E : Math.PI;
    }
    if (word !== '(') {
      if (!/^[a-z]/.test(word)) fail('Expected a value at ' + position);
      advance();
      if (current !== '(') fail('Expected ( at ' + position);
    }
    advance();
    const value = expression(0, depth + 1);
    if (current !== ')') fail('Expected ) at ' + position);
    advance();
    return word === '(' ? value : call(word, value, mode === 'DEG');
  }

  // Parse a right operand at a higher binding power for left-associative
  // operators. A power may instead absorb another power on its right.
  const precedence = { '+': 1, '-': 1, '*': 2, '/': 2, '^': 4, '!': 5 };
  function expression(minimum, depth) {
    if (depth > MAX_DEPTH) fail('Expression nested too deeply');
    let left = checked(atom(depth));
    while (precedence[current] >= minimum) {
      const op = current;
      advance();
      if (op === '!') {
        left = factorial(left);
        continue;
      }
      const right = expression(precedence[op] + (op === '^' ? 0 : 1), depth + 1);
      switch (op) {
        case '+': left += right; break;
        case '-': left -= right; break;
        case '*': left *= right; break;
        case '/': left = divide(left, right); break;
        case '^':
          if (left === 0 && right <= 0) fail('Undefined power of zero');
          left **= right;
          break;
      }
      left = checked(left);
    }
    return left;
  }

  advance();
  const result = expression(0, 0);
  if (current) fail('Unexpected input at ' + position);
  return result;
}

export function format(value) {
  // Round only the visible string. Keep scientific notation compact.
  if (value === 0) return '0';
  const [mantissa, exponent] = value.toExponential(11).split('e');
  if (+exponent < -6 || +exponent >= 12) return Number(mantissa) + 'e' + exponent;
  return String(Number(value.toPrecision(12)));
}
