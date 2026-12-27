#include "engine.hpp"

#include <algorithm>
#include <charconv>
#include <cmath>
#include <numbers>
#include <utility>

namespace bench {
namespace {

using std::numbers::pi;

double checked(double n) {
    if (std::isnan(n)) throw Error("Outside the real domain");
    if (!std::isfinite(n)) throw Error("Overflow");
    return n == 0 ? 0 : n;
}

double factorial(double n) {
    if (n < 0 || n != std::floor(n)) throw Error("Factorial needs a nonnegative integer");
    if (n > 170) throw Error("Factorial exceeds 170!");
    double product = 1;
    for (int k = 2; k <= n; ++k) product *= k;
    return product;
}

double apply(std::string_view fn, double x, Angle angle) {
    if (fn == "sqrt") {
        if (x < 0) throw Error("Square root needs a nonnegative value");
        return std::sqrt(x);
    }
    if (fn == "sq") return x * x;
    if (fn == "inv") {
        if (x == 0) throw Error("Division by zero");
        return 1 / x;
    }
    if (fn == "fact") return factorial(x);
    if (fn == "exp") return std::exp(x);
    if (fn == "ln" || fn == "log10" || fn == "log") {
        if (x <= 0) throw Error("Logarithm needs a positive value");
        return fn == "ln" ? std::log(x) : std::log10(x);
    }
    const bool deg = angle == Angle::degrees;
    const double unit = deg ? pi / 180 : 1;
    if (fn == "asin" || fn == "acos" || fn == "atan") {
        if (fn == "atan") return std::atan(x) / unit;
        if (std::abs(x) > 1) throw Error("Argument must be between −1 and 1");
        return (fn == "asin" ? std::asin(x) : std::acos(x)) / unit;
    }
    if (fn == "sin" || fn == "cos" || fn == "tan") {
        const double turn = deg ? 360 : 2 * pi;
        if (std::abs(x) > 1e6 * turn) throw Error("Angle exceeds a million turns");
        const double a = std::remainder(x, turn);
        const bool pole = std::abs(std::abs(a) - turn / 4) <=
                          (deg ? 0 : 2e-15 * std::max(1.0, std::abs(x)));
        if (fn == "tan" && pole) throw Error("Tangent undefined at a quarter-turn");
        if (fn == "cos") return std::abs(a) == turn / 4 ? 0 : std::cos(a * unit);
        if (std::abs(a) == turn / 2) return 0;
        return fn == "sin" ? std::sin(a * unit) : std::tan(a * unit);
    }
    throw Error("Unknown function");
}

class Parser {
    std::string_view input;
    Angle angle;
    std::optional<double> ans;

    void space() {
        while (!input.empty() && (input.front() == ' ' || input.front() == '\t'))
            input.remove_prefix(1);
    }

    bool take(char token) {
        space();
        if (input.empty() || input.front() != token) return false;
        input.remove_prefix(1);
        return true;
    }

    double expression(int depth) {
        double x = term(depth);
        for (;;) {
            if (take('+')) x = checked(x + term(depth));
            else if (take('-')) x = checked(x - term(depth));
            else return x;
        }
    }

    double term(int depth) {
        double x = unary(depth);
        for (;;) {
            if (take('*')) x = checked(x * unary(depth));
            else if (take('/')) {
                double divisor = unary(depth);
                if (divisor == 0) throw Error("Division by zero");
                x = checked(x / divisor);
            } else return x;
        }
    }

    // A signed exponent recurses here, so -2^2 and 2^-2 both work.
    double unary(int depth) {
        if (depth > 64) throw Error("Nesting exceeds 64 levels");
        if (take('-')) return -unary(depth + 1);
        if (take('+')) return unary(depth + 1);
        double x = primary(depth);
        while (take('!')) x = factorial(x);
        if (!take('^')) return x;
        double exponent = unary(depth + 1);
        if (x == 0 && exponent <= 0) throw Error("Undefined power of zero");
        return checked(std::pow(x, exponent));
    }

    double primary(int depth) {
        space();
        if (input.empty()) throw Error("Missing operand");
        if (input.front() == '.' || (input.front() >= '0' && input.front() <= '9')) {
            double n;
            auto [end, error] = std::from_chars(input.data(), input.data() + input.size(), n);
            if (error == std::errc::result_out_of_range) throw Error("Number out of range");
            if (error != std::errc{}) throw Error("Invalid number");
            input.remove_prefix(end - input.data());
            return checked(n);
        }
        auto len = input.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789");
        auto name = input.substr(0, len);
        input.remove_prefix(name.size());
        if (name == "pi") return pi;
        if (name == "e") return std::numbers::e;
        if (name == "Ans" || name == "ans") {
            if (!ans) throw Error("No previous answer");
            return *ans;
        }
        if (!take('(')) throw Error(name.empty() ? "Expected operand" : "Unknown name or missing (");
        double x = expression(depth + 1);
        if (!take(')')) throw Error("Missing closing parenthesis");
        return name.empty() ? x : checked(apply(name, x, angle));
    }

public:
    Parser(std::string_view text, Angle mode, std::optional<double> previous)
        : input(text), angle(mode), ans(previous) {}

    double run() {
        if (input.size() > limit) throw Error("Input exceeds 512 characters");
        double result = expression(0);
        space();
        if (!input.empty()) throw Error("Unexpected text or missing operator");
        return checked(result);
    }
};

} // namespace

std::string format(double number, Notation notation) {
    if (number == 0) return "0";
    char buf[64];
    if (notation == Notation::normal) {
        auto end = std::to_chars(buf, buf + sizeof buf, number, std::chars_format::general, digits);
        return {buf, end.ptr};
    }
    // Shift the rounded decimal point as text, even for subnormals.
    auto end = std::to_chars(buf, buf + sizeof buf, std::abs(number),
                             std::chars_format::scientific, digits - 1);
    std::string mantissa(buf, end.ptr);
    auto marker = mantissa.find('e');
    int exponent = std::stoi(mantissa.substr(marker + 1));
    int shift = (exponent % 3 + 3) % 3;
    mantissa.resize(marker);
    mantissa.erase(1, 1);
    mantissa.insert(1 + shift, ".");
    while (mantissa.back() == '0') mantissa.pop_back();
    if (mantissa.back() == '.') mantissa.pop_back();
    return (number < 0 ? "-" : "") + mantissa + "e" + std::to_string(exponent - shift);
}

Record Session::calculate(std::string expression) {
    committed = false;
    auto prior = recalled ? recalled->prior : last;
    double result = Parser(expression, angle, prior).run();
    last = result;
    recalled.reset();
    committed = true;
    return {std::move(expression), angle, result, prior};
}

void Session::recall(const Record &entry) {
    angle = entry.angle;
    recalled = entry;
    committed = false;
}

void Session::clear() {
    recalled.reset();
    committed = false;
}

std::string Session::display() const {
    return last ? format(*last, notation) : "0";
}

} // namespace bench
