import { test } from "node:test";
import assert from "node:assert/strict";
import { evaluate, type Angle } from "../src/engine.ts";

function expectValue(text: string, expected: number, angle: Angle = "DEG") {
  const result = evaluate(text, angle, 7);
  assert.equal(result.kind, "value", text);
  assert.ok(Math.abs(result.value - expected) < 1e-12, text);
}

test("precedence, unary signs, exponents and grouping", () => {
  expectValue("2+3*4", 14);
  expectValue("(2+3)*4", 20);
  expectValue("2^3^2", 512);
  expectValue("-2^2", -4);
  expectValue("2^-2^2", 1/16);
  expectValue("1e-3*1000", 1);
  expectValue("−.2E+1 × (+3.) ÷ Ans", -6/7);
  assert.deepEqual(evaluate("-0", "RAD", 0), { kind: "value", value: 0 });
});

test("functions and both angle directions", () => {
  expectValue("sin(30)", 0.5);
  expectValue("cos(π)", -1, "RAD");
  expectValue("asin(.5)", 30);
  expectValue("acos(0)", 90);
  expectValue("atan(1)", 45);
  expectValue("acos(0)", Math.PI/2, "RAD");
  expectValue("asin(1)", Math.PI/2, "RAD");
  expectValue("atan(tan(pi/4))", Math.PI/4, "RAD");
  expectValue("tan(45)", 1);
  expectValue("log10(1000)", 3);
  expectValue("ln(e)", 1);
  expectValue("exp(ln(3))", 3);
  expectValue("inv(sqrt(sq(-4)))", .25);
  expectValue("0!", 1);
  expectValue("5!", 120);
  expectValue("fact(3)^2", 36);
});

test("diagnostics identify the bad character with native editor offsets", () => {
  assert.deepEqual(evaluate("2 + 🐚", "DEG", 0), {
    kind: "error", message: "Unsupported character “🐚”", span: { start: 4, end: 6 },
  });
});

test("reject malformed input, invalid domains, overflow and excessive work", () => {
  for (const text of ["", "1@", "1 2", "(2+3", "2)", "4..5", "2.1.0", "3+", "1e-", "sin()",
    "sin", "foo(1)", "1;2", "2(3)", "1/0", "inv(0)", "0^-1", "sqrt(-2)", "log(0)", "ln(-1)",
    "asin(2)", "acos(-2)", "(-2)^.5", "(-1)!", ".5!", "171!", "exp(1000)", "1e999",
    "1e300*1e300/1e300", "tan(90)", "tan(-270)", "9".repeat(513), "-".repeat(50)+"1",
    "(".repeat(64)+"2"+")".repeat(64), "1^".repeat(55)+"1"]) {
    assert.equal(evaluate(text, "DEG", 0).kind, "error", text);
  }
  assert.equal(evaluate("tan(3*pi/2)", "RAD", 0).kind, "error");
  assert.equal(evaluate("tan(201*pi/2)", "RAD", 0).kind, "error");
});
