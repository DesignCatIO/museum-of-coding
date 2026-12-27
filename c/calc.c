#include "calc.h"

#include <ctype.h>
#include <float.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static const double pi = 3.14159265358979323846;

typedef struct {
    const Calculator *calc;
    const char *next;
    const char *error;
} Parser;

static double fail(Parser *p, const char *message)
{
    if (!p->error)
        p->error = message;
    return 0;
}

static double checked(Parser *p, double value)
{
    if (isnan(value))
        return fail(p, "Outside the real domain");
    if (!isfinite(value))
        return fail(p, "Number too large");
    if (fpclassify(value) == FP_SUBNORMAL)
        return fail(p, "Number too small");
    return value;
}

static void spaces(Parser *p)
{
    while (isspace((unsigned char)*p->next))
        p->next++;
}

static bool take(Parser *p, const char *token)
{
    spaces(p);
    size_t length = strlen(token);
    if (p->error || strncmp(p->next, token, length))
        return false;
    p->next += length;
    return true;
}

/* Scan the decimal grammar before conversion, excluding hex, inf and nan.
 * Both the tests and the application use the C numeric locale. */
static double number(Parser *p)
{
    const char *start = p->next;
    bool nonzero = false;
    bool point = false;
    bool digits = false;
    while (isdigit((unsigned char)*p->next) || (*p->next == '.' && !point)) {
        if (*p->next == '.')
            point = true;
        else {
            digits = true;
            nonzero |= *p->next != '0';
        }
        p->next++;
    }
    if (!digits)
        return fail(p, "Expected digits");
    if (*p->next == 'e' || *p->next == 'E') {
        p->next++;
        if (*p->next == '-' || *p->next == '+')
            p->next++;
        if (!isdigit((unsigned char)*p->next))
            return fail(p, "Incomplete exponent");
        while (isdigit((unsigned char)*p->next))
            p->next++;
    }
    char *end;
    double x = strtod(start, &end);
    if (end != p->next)
        return fail(p, "Invalid number");
    if (nonzero && x == 0)
        return fail(p, "Number too small");
    return checked(p, x);
}

static double factorial(Parser *p, double x)
{
    if (x < 0 || trunc(x) != x || x > 170)
        return fail(p, "Use an integer from 0 to 170");
    double value = 1;
    for (int i = 2; i <= x; i++)
        value *= i;
    return value;
}

static double divide(Parser *p, double x, double y)
{
    if (y == 0)
        return fail(p, "Cannot divide by zero");
    double result = x / y;
    if (x != 0 && result == 0)
        return fail(p, "Number too small");
    return checked(p, result);
}

static double function(Parser *p, const char *name, double x)
{
    if (p->error)
        return 0;
    if (!strcmp(name, "sqrt")) return checked(p, sqrt(x));
    if (!strcmp(name, "square"))
        return x != 0 && x * x == 0 ? fail(p, "Number too small") : checked(p, x * x);
    if (!strcmp(name, "inv")) return divide(p, 1, x);
    if (!strcmp(name, "fact")) return factorial(p, x);
    if (!strcmp(name, "ln") || !strcmp(name, "log10") || !strcmp(name, "log")) {
        if (x <= 0)
            return fail(p, "Log needs a positive number");
        return checked(p, !strcmp(name, "ln") ? log(x) : log10(x));
    }
    if (!strcmp(name, "exp")) {
        double y = exp(x);
        return y == 0 ? fail(p, "Number too small") : checked(p, y);
    }

    double scale = p->calc->radians ? 1 : pi / 180;
    if (!strcmp(name, "asin")) return checked(p, asin(x) / scale);
    if (!strcmp(name, "acos")) return checked(p, acos(x) / scale);
    if (!strcmp(name, "atan")) return checked(p, atan(x) / scale);

    /* Radian expressions such as 11*pi/2 accumulate rounding error in
     * proportion to the original angle, even after range reduction. */
    double quarter = p->calc->radians ? pi / 2 : 90;
    if (fabs(x) > 1e9 * quarter)
        return fail(p, "Angle too large");
    double tolerance = 2 * DBL_EPSILON * fabs(x);
    double angle = remainder(x, 4 * quarter);
    double a = fabs(angle);
    bool vertical = fabs(a - quarter) <= tolerance;
    bool horizontal = a <= tolerance || fabs(a - 2 * quarter) <= tolerance;
    double rad = p->calc->radians ? x : angle * scale;
    if (!strcmp(name, "sin")) return horizontal ? 0 : checked(p, sin(rad));
    if (!strcmp(name, "cos")) return vertical ? 0 : checked(p, cos(rad));
    if (!strcmp(name, "tan")) {
        if (vertical)
            return fail(p, "Tangent is undefined here");
        return horizontal ? 0 : checked(p, tan(rad));
    }
    return fail(p, "Unknown function");
}

static double sum(Parser *p, unsigned depth);

static double atom(Parser *p, unsigned depth)
{
    spaces(p);
    if (isdigit((unsigned char)*p->next) || *p->next == '.')
        return number(p);
    if (take(p, "π"))
        return pi;

    char name[16] = "";
    size_t length = 0;
    while (isalnum((unsigned char)*p->next)) {
        if (length == sizeof(name) - 1)
            return fail(p, "Unknown name");
        name[length++] = (char)tolower((unsigned char)*p->next++);
    }
    if (!strcmp(name, "pi")) return pi;
    if (!strcmp(name, "e")) return exp(1);
    if (!strcmp(name, "ans"))
        return p->calc->has_answer ? p->calc->answer : fail(p, "No previous answer");
    if (!take(p, "("))
        return fail(p, length ? "Expected a function call" : "Expected a value");
    double value = sum(p, depth + 1);
    if (!take(p, ")"))
        return fail(p, "Missing closing parenthesis");
    return length ? function(p, name, value) : value;
}

/* Prefix signs and the right operand of ^ recurse into the same rule.
 * This gives both -2^2 == -(2^2) and 2^-2 == 2^(-2). */
static double unary(Parser *p, unsigned depth)
{
    if (depth > DEPTH_LIMIT)
        return fail(p, "Too many nested operations");
    if (take(p, "-"))
        return -unary(p, depth + 1);
    if (take(p, "+"))
        return unary(p, depth + 1);
    double x = atom(p, depth);
    while (take(p, "!"))
        x = factorial(p, x);
    if (take(p, "^")) {
        double y = unary(p, depth + 1);
        if (x == 0 && y <= 0)
            return fail(p, "Undefined power of zero");
        double value = pow(x, y);
        if (x != 0 && value == 0)
            return fail(p, "Number too small");
        x = checked(p, value);
    }
    return x;
}

static double product(Parser *p, unsigned depth)
{
    double x = unary(p, depth);
    for (;;) {
        if (take(p, "*")) {
            double y = unary(p, depth);
            if (x != 0 && y != 0 && x * y == 0)
                return fail(p, "Number too small");
            x = checked(p, x * y);
        } else if (take(p, "/")) {
            x = divide(p, x, unary(p, depth));
        } else {
            return x;
        }
    }
}

static double sum(Parser *p, unsigned depth)
{
    double x = product(p, depth);
    for (;;) {
        if (take(p, "+"))
            x = checked(p, x + product(p, depth));
        else if (take(p, "-"))
            x = checked(p, x - product(p, depth));
        else
            return x;
    }
}

const char *calculate(Calculator *calc, const char *expression)
{
    calc->committed = false;
    for (size_t i = 0; expression[i]; i++)
        if (i >= INPUT_LIMIT)
            return "Expression too long";
    /* Normalize operator glyphs, including minus in a decimal exponent. */
    char ascii[INPUT_LIMIT + 1];
    char *out = ascii;
    const char *s = expression;
    while (*s) {
        if (!strncmp(s, "−", 3)) { *out++ = '-'; s += 3; }
        else if (!strncmp(s, "×", 2)) { *out++ = '*'; s += 2; }
        else if (!strncmp(s, "÷", 2)) { *out++ = '/'; s += 2; }
        else *out++ = *s++;
    }
    *out = 0;
    Parser parser = { calc, ascii, NULL };
    double result = sum(&parser, 0);
    spaces(&parser);
    if (parser.error)
        return parser.error;
    if (*parser.next)
        return "Unexpected input";
    calc->answer = result == 0 ? 0 : result;
    calc->has_answer = true;
    calc->committed = true;
    return NULL;
}

Start start_input(const Calculator *calc, const char *text, bool at_end)
{
    if (!calc->committed || !at_end || !*text)
        return INSERT;
    if (strchr("+-*/^!", *text) || !strncmp(text, "−", 3) ||
        !strncmp(text, "×", 2) || !strncmp(text, "÷", 2))
        return CONTINUE;
    return RESTART;
}

void format_result(double result, char output[DISPLAY_SIZE])
{
    snprintf(output, DISPLAY_SIZE, "%.12g", result == 0 ? 0 : result);
}
