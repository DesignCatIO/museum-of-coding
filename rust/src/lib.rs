//! The evaluator uses character offsets throughout, matching egui's cursor indices.

pub mod session;

use std::f64::consts::{E, FRAC_PI_2, PI};
use std::ops::Range;

pub const LIMIT: usize = 512;
const DEPTH: usize = 64;

#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum Angle {
    #[default]
    Degrees,
    Radians,
}

#[derive(Debug, PartialEq)]
pub enum Error {
    Syntax(Range<usize>, &'static str),
    Domain(Range<usize>, &'static str),
    Overflow(Range<usize>),
    Limit(Range<usize>, &'static str),
}

impl Error {
    pub fn detail(&self) -> (&Range<usize>, &'static str) {
        match self {
            Self::Syntax(s, msg) | Self::Domain(s, msg) | Self::Limit(s, msg) => (s, msg),
            Self::Overflow(s) => (s, "Overflow"),
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
enum Token {
    Number(f64),
    Name(String),
    Plus,
    Minus,
    Times,
    Divide,
    Power,
    Factorial,
    Open,
    Close,
    End,
}

type Spanned = (Token, Range<usize>);

fn lex(input: &str) -> Result<Vec<Spanned>, Error> {
    let chars: Vec<_> = input.chars().take(LIMIT + 1).collect();
    if chars.len() > LIMIT {
        return Err(Error::Limit(LIMIT..LIMIT + 1, "Maximum 512 characters"));
    }
    let mut tokens = Vec::new();
    let mut i = 0;
    while let Some(&c) = chars.get(i) {
        let start = i;
        i += 1;
        let token = match c {
            '+' => Token::Plus,
            '-' | '−' => Token::Minus,
            '*' | '×' => Token::Times,
            '/' | '÷' => Token::Divide,
            '^' => Token::Power,
            '!' => Token::Factorial,
            '(' => Token::Open,
            ')' => Token::Close,
            'π' => Token::Number(PI),
            '0'..='9' | '.' => {
                let mut dot = c == '.';
                while let Some(&next) = chars.get(i) {
                    if next == '.' {
                        if dot {
                            return Err(Error::Syntax(i..i + 1, "Extra decimal point"));
                        }
                        dot = true;
                    } else if !next.is_ascii_digit() {
                        break;
                    }
                    i += 1;
                }
                if matches!(chars.get(i), Some('e' | 'E')) {
                    i += 1;
                    if matches!(chars.get(i), Some('+' | '-' | '−')) {
                        i += 1;
                    }
                    while chars.get(i).is_some_and(char::is_ascii_digit) {
                        i += 1;
                    }
                }
                let raw = chars[start..i].iter().collect::<String>().replace('−', "-");
                let n = raw
                    .parse::<f64>()
                    .map_err(|_| Error::Syntax(start..i, "Incomplete number"))?;
                Token::Number(checked(n, start..i)?)
            }
            c if c.is_ascii_alphabetic() => {
                while chars.get(i).is_some_and(char::is_ascii_alphanumeric) {
                    i += 1;
                }
                Token::Name(
                    chars[start..i]
                        .iter()
                        .collect::<String>()
                        .to_ascii_lowercase(),
                )
            }
            c if c.is_whitespace() => continue,
            _ => return Err(Error::Syntax(start..i, "Unsupported character")),
        };
        tokens.push((token, start..i));
    }
    tokens.push((Token::End, i..i));
    Ok(tokens)
}

fn checked(n: f64, span: Range<usize>) -> Result<f64, Error> {
    if n.is_nan() {
        Err(Error::Domain(span, "No real result"))
    } else if !n.is_finite() {
        Err(Error::Overflow(span))
    } else {
        Ok(if n == 0.0 { 0.0 } else { n })
    }
}

fn factorial(n: f64, span: Range<usize>) -> Result<f64, Error> {
    if n < 0.0 || n.fract() != 0.0 {
        return Err(Error::Domain(span, "Use a nonnegative integer"));
    }
    if n > 170.0 {
        return Err(Error::Overflow(span));
    }
    Ok((2..=n as u32).fold(1.0, |acc, i| acc * f64::from(i)))
}

impl Angle {
    fn apply(self, name: &str, x: f64, span: Range<usize>) -> Result<f64, Error> {
        let radians = || {
            if self == Self::Degrees {
                x.to_radians()
            } else {
                x
            }
        };
        let output = |y: f64| {
            if self == Self::Degrees {
                y.to_degrees()
            } else {
                y
            }
        };
        let n = match name {
            "sqrt" if x < 0.0 => return Err(Error::Domain(span, "Square root needs x ≥ 0")),
            "sqrt" => x.sqrt(),
            "sq" => x * x,
            "inv" if x == 0.0 => return Err(Error::Domain(span, "Division by zero")),
            "inv" => x.recip(),
            "fact" => return factorial(x, span),
            "log" | "log10" | "ln" if x <= 0.0 => {
                return Err(Error::Domain(span, "Logarithm needs x > 0"));
            }
            "ln" => x.ln(),
            "log" | "log10" => x.log10(),
            "exp" => x.exp(),
            "sin" => radians().sin(),
            "cos" => radians().cos(),
            "tan" => {
                let quarter = if self == Self::Degrees {
                    90.0
                } else {
                    FRAC_PI_2
                };
                if (x.abs() % (2.0 * quarter) - quarter).abs() <= 1e-14 * quarter {
                    return Err(Error::Domain(span, "Undefined tangent"));
                }
                radians().tan()
            }
            "asin" => output(x.asin()),
            "acos" => output(x.acos()),
            "atan" => output(x.atan()),
            _ => return Err(Error::Syntax(span, "Unknown function")),
        };
        checked(n, span)
    }
}

struct Parser {
    tokens: Vec<Spanned>,
    pos: usize,
    angle: Angle,
    ans: Option<f64>,
}

impl Parser {
    fn group(&mut self, depth: usize) -> Result<f64, Error> {
        let value = self.expression(0, depth + 1)?;
        let (token, span) = &self.tokens[self.pos];
        if *token != Token::Close {
            return Err(Error::Syntax(span.clone(), "Expected )"));
        }
        self.pos += 1;
        Ok(value)
    }

    fn expression(&mut self, min: u8, depth: usize) -> Result<f64, Error> {
        use Token::*;
        let (token, span) = self.tokens[self.pos].clone();
        if depth >= DEPTH {
            return Err(Error::Limit(span, "Nesting too deep"));
        }
        self.pos += 1;
        let mut left = match token {
            Number(n) => n,
            Open => self.group(depth)?,
            Minus => -self.expression(5, depth + 1)?,
            Plus => self.expression(5, depth + 1)?,
            Name(name) => match name.as_str() {
                "ans" => self.ans.ok_or(Error::Domain(span, "No answer saved yet"))?,
                "pi" => PI,
                "e" => E,
                _ => {
                    if self.tokens[self.pos].0 != Open {
                        return Err(Error::Syntax(span, "Expected a function call"));
                    }
                    self.pos += 1;
                    let x = self.group(depth)?;
                    self.angle.apply(&name, x, span)?
                }
            },
            _ => return Err(Error::Syntax(span, "Expected a value")),
        };

        loop {
            let (op, span) = self.tokens[self.pos].clone();
            // Equal powers on both sides of ^ let the right operand consume another ^.
            let (l, r) = match op {
                Plus | Minus => (1, 2),
                Times | Divide => (3, 4),
                Power => (6, 6),
                Factorial => (7, 8),
                _ => break,
            };
            if l < min {
                break;
            }
            self.pos += 1;
            if op == Factorial {
                left = factorial(left, span)?;
                continue;
            }
            let right = self.expression(r, depth + 1)?;
            let n = match op {
                Plus => left + right,
                Minus => left - right,
                Times => left * right,
                Divide if right == 0.0 => return Err(Error::Domain(span, "Division by zero")),
                Divide => left / right,
                Power if left == 0.0 && right <= 0.0 => {
                    return Err(Error::Domain(span, "Undefined power of zero"));
                }
                Power => left.powf(right),
                _ => unreachable!(),
            };
            left = checked(n, span)?;
        }
        Ok(left)
    }
}

pub fn evaluate(input: &str, angle: Angle, ans: Option<f64>) -> Result<f64, Error> {
    let mut parser = Parser {
        tokens: lex(input)?,
        pos: 0,
        angle,
        ans,
    };
    let n = parser.expression(0, 0)?;
    let (tail, span) = &parser.tokens[parser.pos];
    if *tail != Token::End {
        return Err(Error::Syntax(span.clone(), "Unexpected input"));
    }
    checked(n, span.clone())
}

/// Round once to twelve significant digits, using the rounded exponent to choose notation.
pub fn display(n: f64) -> String {
    if n == 0.0 {
        return "0".into();
    }
    let scientific = format!("{n:.11e}");
    let (digits, power) = scientific.split_once('e').unwrap();
    let exponent = power.parse::<i32>().unwrap();
    let trim = |s: &str| s.trim_end_matches('0').trim_end_matches('.').to_owned();
    if !(-4..12).contains(&exponent) {
        return format!("{}e{power}", trim(digits));
    }
    if exponent == 11 {
        return format!("{n:.0}");
    }
    trim(&format!(
        "{n:.precision$}",
        precision = (11 - exponent) as usize
    ))
}
