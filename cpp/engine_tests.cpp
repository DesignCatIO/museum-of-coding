#include "engine.hpp"

#include <cmath>
#include <iostream>
#include <numbers>

using namespace bench;

int main() {
    Session session;
    int failures = 0;
    auto check = [&](bool ok, const std::string &name) {
        if (!ok) {
            std::cerr << "Failed " << name << '\n';
            ++failures;
        }
    };
    auto expect = [&](std::string input, double expected) {
        auto actual = session.calculate(input).result;
        check(std::abs(actual - expected) <= 1e-12 * std::max(1., std::abs(expected)), input);
    };
    auto reject = [&](std::string bad) {
        auto prior = session.answer();
        try {
            session.calculate(bad);
            check(false, "accepted " + bad);
        } catch (const Error &) {
            check(!session.isCommitted() && session.answer() == prior, "recovery for " + bad);
        }
    };
    reject("Ans");
    expect("2+3*4", 14);
    expect("(2+3)*4", 20);
    expect("2^3^2", 512);
    expect("-2^2", -4);
    expect("2^-2", .25);
    expect("1e-3*1000", 1);
    expect(" +.2E+2 / 2. ", 10);
    expect("sin(30)", .5);
    expect("asin(0.5)", 30);
    expect("acos(-1)", 180);
    expect("atan(tan(45))", 45);
    expect("log10(1000)", 3);
    expect("ln(e)", 1);
    expect("exp(ln(7))", 7);
    expect("sqrt(sq(3)+sq(4))", 5);
    expect("inv(5)", .2);
    expect("0!", 1);
    expect("5!", 120);
    expect("fact(3)^2", 36);
    for (auto expression : {"", "5 garbage", "2(3)", "(1+2", "1+2)", "1.2.3",
                            "1e+", "2*", "2^", "()", "1/0", "inv(0)", "(-1)!",
                            "0.5!", "171!", "ln(0)", "log10(-1)", "sqrt(-4)", "acos(2)",
                            "asin(-2)", "(-3)^.5", "0^0", "0^-1", "tan(90)", "tan(-270)",
                            "1e309", "1e308 * 2", "exp(999)", "2^2048", "sin(1e20)"}) {
        reject(expression);
        expect("Ans", 36);
    }
    reject(std::string(513, '1'));
    reject(std::string(65, '-') + "1");
    reject(std::string(65, '(') + "1" + std::string(65, ')'));
    session.angle = Angle::radians;
    expect("cos(pi)", -1);
    expect("asin(1)", std::numbers::pi / 2);
    reject("tan(3*pi/2)");
    expect("12345*10", 123450);
    session.notation = Notation::engineering;
    check(session.display() == "123.45e3", "engineering");
    session.notation = Notation::normal;
    check(session.display() == "123450", "normal");
    auto record = session.calculate("Ans/10");
    check(record.result == 12345, "continued division");
    expect("1/3", 1./3);
    check(session.display() == "0.333333333333", "rounded display");
    session.edit();
    check(!session.isCommitted(), "edit");
    expect("Ans*3", 1);
    check(*session.answer() == 1, "unrounded retention");
    session.angle = Angle::degrees;
    session.recall(record);
    check(session.angle == Angle::radians && !session.isCommitted(), "recall mode");
    expect(record.expression, 12345);
    session.recall(record);
    session.clear();
    expect("Ans", 12345);
    expect("-0", 0);
    check(session.display() == "0", "negative zero");
    check(format(-0.00012, Notation::engineering) == "-120e-6", "small value");
    check(format(999.99999999999, Notation::engineering) == "1e3", "rounding carry");
    return failures != 0;
}
