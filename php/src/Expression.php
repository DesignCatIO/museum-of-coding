<?php

declare(strict_types=1);

namespace Summa;

use DomainException;

enum Angle
{
    case DEG;
    case RAD;

    public function radians(float $value): float
    {
        return $this === self::DEG ? deg2rad(fmod($value, 360.0)) : $value;
    }

    public function fromRadians(float $value): float
    {
        return $this === self::DEG ? rad2deg($value) : $value;
    }
}

final class Expression
{
    private const TOKEN = '/\G(?:\s+|(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[Ee][+-]?[0-9]+)?|[a-zA-Z][a-zA-Z0-9]*|[-+*\/^!()])/';
    private const SYMBOLS = ['×' => '*', '÷' => '/', '−' => '-', 'π' => 'pi'];
    private array $tokens = [];
    private int $cursor = 0;

    private function __construct(private readonly Angle $mode, private readonly ?float $ans) {}

    public static function calculate(string $input, Angle $mode = Angle::DEG, ?float $ans = null): float
    {
        if (strlen($input) > 512) {
            throw new DomainException('Use at most 512 bytes.');
        }
        $parser = new self($mode, $ans);
        $text = strtr($input, self::SYMBOLS);
        for ($i = 0; $i < strlen($text); $i += strlen($match[0])) {
            if (!preg_match(self::TOKEN, $text, $match, 0, $i)) {
                throw new DomainException('Unexpected character.');
            }
            if (trim($match[0]) !== '') {
                $parser->tokens[] = strtolower($match[0]);
            }
        }
        $value = $parser->sum(0);
        if ($parser->peek() !== null) {
            throw new DomainException('Check operators and parentheses.');
        }
        return $value == 0.0 ? 0.0 : $value;
    }

    private function peek(): ?string
    {
        return $this->tokens[$this->cursor] ?? null;
    }

    private function take(string $symbol): bool
    {
        if ($this->peek() !== $symbol) {
            return false;
        }
        ++$this->cursor;
        return true;
    }

    private function sum(int $depth): float
    {
        $value = $this->product($depth);
        while ($this->peek() === '+' || $this->peek() === '-') {
            $op = $this->tokens[$this->cursor++];
            $right = $this->product($depth);
            $value = self::checked($op === '+' ? $value + $right : $value - $right);
        }
        return $value;
    }

    private function product(int $depth): float
    {
        $value = $this->unary($depth);
        while ($this->peek() === '*' || $this->peek() === '/') {
            $op = $this->tokens[$this->cursor++];
            $right = $this->unary($depth);
            if ($op === '/' && $right == 0.0) {
                throw new DomainException('Cannot divide by zero.');
            }
            $value = self::checked($op === '*' ? $value * $right : $value / $right);
        }
        return $value;
    }

    // Recurse into a signed exponent to allow both -2^2 and 2^-3^2.
    private function unary(int $depth): float
    {
        if ($depth > 48) {
            throw new DomainException('Too many nested operations.');
        }
        if ($this->take('-')) {
            return -$this->unary($depth + 1);
        }
        if ($this->take('+')) {
            return $this->unary($depth + 1);
        }

        $base = $this->primary($depth);
        while ($this->take('!')) {
            $base = self::factorial($base);
        }
        if ($this->take('^')) {
            $power = $this->unary($depth + 1);
            if ($base == 0.0 && $power <= 0.0) {
                throw new DomainException('Zero needs a positive exponent.');
            }
            return self::checked($base ** $power);
        }
        return $base;
    }

    private function primary(int $depth): float
    {
        $token = $this->peek();
        if ($token === null || in_array($token, [')', '*', '/', '^', '!'], true)) {
            throw new DomainException('Enter a number or function.');
        }
        ++$this->cursor;
        if (is_numeric($token)) {
            $value = (float) $token;
            if ($value == 0.0 && preg_match('/^[0.]*[1-9]/', $token)) {
                throw new DomainException('Number too small.');
            }
            return self::checked($value);
        }
        return match ($token) {
            'pi' => M_PI,
            'e' => M_E,
            'ans' => $this->ans ?? throw new DomainException('Calculate a value before using Ans.'),
            '(' => $this->group($depth),
            default => $this->take('(')
                ? $this->functionValue($token, $this->group($depth))
                : throw new DomainException('Check the name or add parentheses.'),
        };
    }

    private function group(int $depth): float
    {
        $value = $this->sum($depth + 1);
        if (!$this->take(')')) {
            throw new DomainException('Expected a closing parenthesis.');
        }
        return $value;
    }

    private function functionValue(string $name, float $x): float
    {
        return self::checked(match ($name) {
            'sqrt' => $x < 0 ? throw new DomainException('Square root needs a nonnegative value.') : sqrt($x),
            'sq' => $x * $x,
            'inv' => $x == 0.0 ? throw new DomainException('Cannot divide by zero.') : 1 / $x,
            'fact' => self::factorial($x),
            'ln', 'log10', 'log' => $x <= 0
                ? throw new DomainException('Logarithms need a positive value.')
                : ($name === 'ln' ? log($x) : log10($x)),
            'exp' => exp($x),
            'sin' => sin($this->mode->radians($x)),
            'cos' => cos($this->mode->radians($x)),
            'tan' => $this->tangent($x),
            'asin' => $this->mode->fromRadians(asin($x)),
            'acos' => $this->mode->fromRadians(acos($x)),
            'atan' => $this->mode->fromRadians(atan($x)),
            default => throw new DomainException('Unknown function.'),
        });
    }

    private function tangent(float $x): float
    {
        $halfTurn = $this->mode === Angle::DEG ? 180.0 : M_PI;
        // Allow for rounding in multiples such as 11*pi/2.
        $tolerance = $this->mode === Angle::RAD ? 2 * PHP_FLOAT_EPSILON * abs($x) : 0.0;
        if (abs(abs(fmod($x, $halfTurn)) - $halfTurn / 2.0) <= $tolerance) {
            throw new DomainException('Tangent is undefined here.');
        }
        return tan($this->mode->radians($x));
    }

    private static function factorial(float $value): float
    {
        if ($value < 0 || $value > 170 || floor($value) !== $value) {
            throw new DomainException('Factorial needs an integer from 0 to 170.');
        }
        $product = 1.0;
        for ($i = 2; $i <= $value; ++$i) {
            $product *= $i;
        }
        return $product;
    }

    private static function checked(float $value): float
    {
        if (is_nan($value)) {
            throw new DomainException('No real result for this input.');
        }
        if (!is_finite($value)) {
            throw new DomainException('Result too large.');
        }
        return $value;
    }
}
