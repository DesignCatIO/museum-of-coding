<?php

declare(strict_types=1);

use Summa\Angle;
use Summa\Expression;

require __DIR__ . '/../src/Expression.php';

$checks = 0;
function check(bool $ok, string $description): void
{
    global $checks;
    if (!$ok) {
        throw new RuntimeException($description);
    }
    ++$checks;
}

function near(float $expected, float $actual, string $description): void
{
    check(abs($actual - $expected) <= 1e-12 * max(1, abs($expected)), "$description returned $actual, expected $expected");
}

foreach ([
    '2+3*4' => 14, '(2+3)*4' => 20, '2^3^2' => 512, '-2^2' => -4,
    '2^-3^2' => 1 / 512, '1e-3*1000' => 1, '−.25E+2 × 2 ÷ 5' => -10,
    'sin(30)' => .5, 'asin(.5)' => 30, 'ACOS(0)' => 90, 'atan(1)' => 45,
    'tan(45)' => 1, 'log10(1000)' => 3, 'ln(e)' => 1, '0!' => 1, '5!' => 120,
    'fact(4)' => 24, 'sqrt(sq(-5))' => 5, 'inv(4)' => .25, 'exp(1)' => M_E,
    ' +1. - ( -2 ) ' => 3, '(-2)^2' => 4, '3!^2' => 36, '0e-999' => 0,
] as $source => $expected) {
    near($expected, Expression::calculate($source), $source);
}
foreach (['cos(π)' => -1, 'sin(pi/2)' => 1, 'asin(1)' => M_PI_2, 'acos(0)' => M_PI_2, 'atan(1)' => M_PI_4] as $source => $expected) {
    near($expected, Expression::calculate($source, Angle::RAD), $source);
}
foreach ([
    '', ' ', '0x10', '2foo', '3 4', '2(1)', '(2))', '((1)', '1.2.3', '1e', '5+', '1e-',
    'sin()', 'Ans', 'unknown(2)', 'sqrt(-1)', 'asin(2)', 'acos(-1.1)', 'ln(0)', 'log10(-1)',
    '1/0', 'inv(0)', '0^-1', '0^0', '(-2)^.5', 'tan(90)', 'tan(-270)', 'tan(450)',
    '(-1)!', '1.5!', '171!', '1e500', '1e-500', '1e308*10', 'exp(999)', '9^999',
    '$x = 7;', 'phpinfo();', '1; echo 1;', str_repeat('0', 513), str_repeat('-', 50) . '1',
    str_repeat('(', 50) . '1' . str_repeat(')', 50), str_repeat('2^', 50) . '1',
    'tan(pi/2)', 'tan(11*pi/2)', 'tan(-3*pi/2)',
] as $source) {
    try {
        Expression::calculate($source, str_contains($source, 'pi/') ? Angle::RAD : Angle::DEG);
        throw new RuntimeException("Unexpectedly accepted $source");
    } catch (DomainException $e) {
        check($e->getMessage() !== '', "Missing diagnostic for $source");
    }
}

echo "$checks checks passed\n";
