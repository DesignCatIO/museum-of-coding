from engine import evaluate, PI
from std.testing import assert_true


def expect(text: String, expected: Float64, degrees: Bool = True) raises:
    var value = evaluate(text, 4, degrees)
    assert_true(abs(value - expected) < 1e-12, text)


def reject(text: String, degrees: Bool = True) raises:
    try:
        _ = evaluate(text, 0, degrees)
    except:
        return
    raise Error(String("Accepted ", text))


def main() raises:
    expect("2+3*4", 14)
    expect("(2+3)*4", 20)
    expect("2^3^2", 512)
    expect("-2^2", -4)
    expect("(-2)^2", 4)
    expect("2^-2", 0.25)
    expect("1e-3*1000", 1)
    expect("1e-6*1e6", 1)
    expect(" +.5E+2 - 3. ", 47)
    expect("AnS + sq(sqrt(9))", 13)
    expect("sin(30)", 0.5)
    expect("cos(pi)", -1, False)
    expect("asin(.5)", 30)
    expect("acos(.5)", PI / 3, False)
    expect("atan(1)", 45)
    expect("tan(45)", 1)
    expect("log10(1000)", 3)
    expect("ln(e)", 1)
    expect("exp(ln(5))", 5)
    expect("inv(4)", 0.25)
    expect("0!", 1)
    expect("5!", 120)
    expect("fact(5)", 120)
    for bad in [
        "",
        "12q",
        "(1",
        "1)",
        "3..0",
        "2.3.4",
        "2+",
        "2**2",
        "1e-",
        "sqrt()",
        "1 2",
        "sin(1,2)",
        "foo(3)",
        "sqrt(-1)",
        "1/0",
        "inv(0)",
        "ln(0)",
        "log(-1)",
        "asin(2)",
        "acos(-2)",
        "(-1)!",
        ".2!",
        "171!",
        "1e309",
        "1e308*10",
        "exp(1000)",
        "10^400",
        "(-2)^.5",
        "0^-1",
        "tan(-270)",
        "tan(90)",
        "tan(99990)",
    ]:
        reject(bad)
    reject("tan(pi/2)", False)
    reject(String("9") * 257)
    reject(String("-") * 33 + "1")
    reject(String("(") * 33 + "1" + String(")") * 33)
    print("Engine checks passed")
