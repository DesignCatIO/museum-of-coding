use calc_gui::{Angle::*, Error, LIMIT, display, evaluate};

#[test]
fn precedence_and_numbers() {
    for (expr, expected) in [
        ("2+3*4", 14.),
        ("(2+3)*4", 20.),
        ("2^3^2", 512.),
        ("-2^2", -4.),
        ("1e-3*1000", 1.),
        ("-.25E+2−2×3÷4", -26.5),
        ("2^-2", 0.25),
        ("2^3!", 64.),
        ("(-2)^2", 4.),
        ("1+-2", -1.),
    ] {
        assert_eq!(evaluate(expr, Degrees, None), Ok(expected), "{expr}");
    }
}

#[test]
fn scientific_operations() {
    for (expr, mode, expected) in [
        ("sin(30)", Degrees, 0.5),
        ("cos(π)", Radians, -1.),
        ("asin(.5)", Degrees, 30.),
        ("atan(1)", Radians, std::f64::consts::FRAC_PI_4),
        ("acos(0)", Degrees, 90.),
        ("tan(45)", Degrees, 1.),
        ("log10(1000)", Radians, 3.),
        ("ln(e)", Degrees, 1.),
        ("0!", Radians, 1.),
        ("5!", Degrees, 120.),
        ("fact(4)", Degrees, 24.),
        ("sqrt(sq(-4))", Degrees, 4.),
        ("inv(2)", Radians, 0.5),
        ("exp(ln(3))", Radians, 3.),
        ("Ans+1", Radians, 43.),
    ] {
        let actual = evaluate(expr, mode, Some(42.)).unwrap();
        assert!((actual - expected).abs() < 1e-12, "{expr} gave {actual}");
    }
}

#[test]
fn invalid_domains_and_overflow() {
    for expr in [
        "1/0",
        "inv(0)",
        "sqrt(-1)",
        "ln(0)",
        "log(-1)",
        "(-1)!",
        "3.5!",
        "asin(2)",
        "acos(-2)",
        "(-2)^.5",
        "0^-1",
        "0^0",
        "tan(90)",
        "tan(-270)",
        "Ans",
    ] {
        assert!(
            matches!(evaluate(expr, Degrees, None), Err(Error::Domain(..))),
            "{expr}"
        );
    }
    assert!(evaluate("tan(3*pi/2)", Radians, None).is_err());
    for expr in [
        "1e400",
        "exp(1000)",
        "171!",
        "1e308*10",
        "2^1024",
        "1/1e-310",
    ] {
        assert!(
            matches!(evaluate(expr, Radians, None), Err(Error::Overflow(..))),
            "{expr}"
        );
    }
}

#[test]
fn reject_invalid_input_and_bound_recursion() {
    for expr in [
        "", "1.2.3", "1+", "3x", "(5", "5)", "1e-", "()", "2 3", "1*/2", "a(1)", "1;2", ".",
    ] {
        assert!(
            matches!(evaluate(expr, Degrees, None), Err(Error::Syntax(..))),
            "{expr}"
        );
    }
    for expr in [
        "1".repeat(LIMIT + 1),
        "-".repeat(100) + "1",
        "2^".repeat(100) + "1",
        "(".repeat(100) + "1" + &")".repeat(100),
    ] {
        assert!(matches!(
            evaluate(&expr, Radians, None),
            Err(Error::Limit(..))
        ));
    }
    assert_eq!(
        evaluate("π÷0", Degrees, None).unwrap_err().detail().0,
        &(1..2)
    );
}

#[test]
fn compact_readout() {
    assert_eq!(display(-0.0), "0");
    assert_eq!(display(1. / 3.), "0.333333333333");
    assert_eq!(display(300.), "300");
    assert_eq!(display(1.25e120), "1.25e120");
    assert_eq!(display(-1e-110), "-1e-110");
}
