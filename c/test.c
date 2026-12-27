#include "calc.h"

#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>

static void expect(Calculator *calc, const char *expression, double expected)
{
    const char *error = calculate(calc, expression);
    if (error)
        fprintf(stderr, "%s failed: %s\n", expression, error);
    assert(!error && calc->committed && calc->has_answer);
    assert(fabs(calc->answer - expected) <= 1e-12 * fmax(1, fabs(expected)));
}

static void reject(Calculator *calc, const char *expression)
{
    double previous = calc->answer;
    bool had_answer = calc->has_answer;
    const char *error = calculate(calc, expression);
    if (!error)
        fprintf(stderr, "%s unexpectedly returned %.17g\n", expression, calc->answer);
    assert(error && *error && !calc->committed);
    assert(calc->answer == previous && calc->has_answer == had_answer);
}

int main(void)
{
    Calculator calc = {0};
    reject(&calc, "Ans");
    expect(&calc, "2+3*4", 14);
    expect(&calc, "(2+3)*4", 20);
    expect(&calc, "2^3^2", 512);
    expect(&calc, "-2^2", -4);
    expect(&calc, "1e-3*1000", 1);
    expect(&calc, "1e−3×1000", 1);
    expect(&calc, "−.5 × (+2.) ÷ 4", -.25);
    expect(&calc, "2^-2", .25);
    expect(&calc, "sqrt(square(-3)+4^2)", 5);
    expect(&calc, "inv(5)", .2);
    expect(&calc, "sin(30)", .5);
    expect(&calc, "cos(60)", .5);
    expect(&calc, "tan(45)", 1);
    expect(&calc, "asin(.5)", 30);
    expect(&calc, "acos(0)", 90);
    expect(&calc, "atan(1)", 45);
    expect(&calc, "log10(1000)", 3);
    expect(&calc, "ln(e)", 1);
    expect(&calc, "exp(2)", exp(2));
    expect(&calc, "0!", 1);
    expect(&calc, "5!", 120);
    expect(&calc, "fact(3)^2", 36);
    expect(&calc, "-0", 0);
    assert(!signbit(calc.answer));

    expect(&calc, "1/3", 1.0 / 3);
    char output[DISPLAY_SIZE];
    format_result(calc.answer, output);
    assert(!strcmp(output, "0.333333333333"));
    assert(start_input(&calc, "5", true) == RESTART);
    assert(start_input(&calc, "÷", true) == CONTINUE);
    assert(start_input(&calc, "*", false) == INSERT);
    expect(&calc, "Ans*3", 1);
    assert(calc.answer == 1);
    const char *bad[] = {
        "", "2foo", "(1", "2)", "1..0", ".1.2", ".", "1+", "5**2",
        "1e", "1E+", "0x1p3", "inf", "nan", "()", "sin()", "sin(1,2)",
        "2 pi", "1 / 0", "1/(-0)", "inv(0)", "sqrt(-1)", "ln(0)",
        "log10(-1)", "asin(-2)", "acos(2)", "(-1)^.5", "0^-1", "0^0",
        "(-1)!", "1.5!", "171!", "fact(-1)", "1e309", "1e308*2",
        "1e-999", "1e-200^2", "exp(800)", "999^999", "tan(90)", "tan(-270)"
    };
    for (size_t i = 0; i < sizeof(bad) / sizeof(*bad); i++) {
        reject(&calc, bad[i]);
        assert(start_input(&calc, "1", true) == INSERT);
        expect(&calc, "Ans+1", i + 2);
    }

    calc.radians = true;
    expect(&calc, "cos(π)", -1);
    expect(&calc, "asin(sin(pi/6))", acos(-1) / 6);
    expect(&calc, "ATAN(1)", acos(-1) / 4);
    reject(&calc, "tan(3*pi/2)");
    reject(&calc, "tan(-π/2)");
    reject(&calc, "tan(11*pi/2)");
    reject(&calc, "tan(-1001*pi/2)");
    reject(&calc, "cos(1e10)");
    expect(&calc, "sin(11*pi)", 0);
    assert(calc.answer == 0);
    expect(&calc, "tan(pi/2-1e-7)", tan(acos(-1) / 2 - 1e-7));
    expect(&calc, "2*(3+4)", 14);
    expect(&calc, "2*(3+5)", 16);

    char limit[INPUT_LIMIT + 2];
    memset(limit, ' ', sizeof(limit));
    limit[0] = '1';
    limit[INPUT_LIMIT + 1] = 0;
    reject(&calc, limit);
    limit[INPUT_LIMIT] = 0;
    expect(&calc, limit, 1);
    memset(limit, '-', DEPTH_LIMIT + 1);
    limit[DEPTH_LIMIT + 1] = '2';
    limit[DEPTH_LIMIT + 2] = 0;
    reject(&calc, limit);
    expect(&calc, limit + 1, 2);
    puts("Calculation and input-state tests passed.");
}
