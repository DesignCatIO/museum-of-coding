import 'dart:math' as math;

enum Angle { deg, rad }

const maxInput = 512;
const _maxDepth = 48;

class CalculationError implements Exception {
  const CalculationError(this.message);
  final String message;
}

double evaluate(String input, {Angle angle = Angle.deg, double? ans}) {
  if (input.length > maxInput) {
    throw const CalculationError('Limit of $maxInput characters');
  }
  final parser = _Parser(
    input.replaceAll('−', '-').replaceAll('×', '*').replaceAll('÷', '/'),
    angle,
    ans,
  );
  final value = parser.sum(0);
  parser.skipSpaces();
  if (parser.cursor != input.length) parser.fail('Unexpected input');
  return value == 0 ? 0 : value;
}

/// Round only for presentation. Keep the original double in the session.
String display(double value) {
  if (value == 0) return '0';
  final text = value.abs() >= 1e12 || value.abs() < 1e-6
      ? value.toStringAsExponential(11)
      : value.toStringAsPrecision(12);
  final parts = text.split('e');
  if (parts.first.contains('.')) {
    parts[0] = parts.first.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  return parts.join('e');
}

class _Parser {
  _Parser(this.source, this.angle, this.ans);

  final String source;
  final Angle angle;
  final double? ans;
  int cursor = 0;

  static final _number = RegExp(
    r'(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE][+-]?[0-9]+)?',
  );
  static final _name = RegExp(r'[A-Za-z][A-Za-z0-9]*|π');

  Never fail(String message) =>
      throw CalculationError('$message at character ${cursor + 1}');

  void skipSpaces() {
    while (cursor < source.length && source[cursor].trim().isEmpty) {
      cursor++;
    }
  }

  bool take(String symbol) {
    skipSpaces();
    if (!source.startsWith(symbol, cursor)) return false;
    cursor += symbol.length;
    return true;
  }

  double sum(int depth) {
    var x = product(depth);
    while (true) {
      if (take('+')) {
        x = _checked(x + product(depth));
      } else if (take('-')) {
        x = _checked(x - product(depth));
      } else {
        return x;
      }
    }
  }

  double product(int depth) {
    var x = signedPower(depth);
    while (true) {
      if (take('*')) {
        x = _checked(x * signedPower(depth));
      } else if (take('/')) {
        x = _divide(x, signedPower(depth));
      } else {
        return x;
      }
    }
  }

  // Recursing on the exponent gives right association and allows 2^-3.
  double signedPower(int depth) {
    if (depth > _maxDepth) {
      throw const CalculationError('Too many nested operations');
    }
    if (take('-')) return -signedPower(depth + 1);
    if (take('+')) return signedPower(depth + 1);
    var x = atom(depth);
    while (take('!')) {
      x = _factorial(x);
    }
    if (!take('^')) return x;
    final exponent = signedPower(depth + 1);
    if (x == 0 && exponent <= 0) {
      throw const CalculationError('Undefined power of zero');
    }
    return _checked(math.pow(x, exponent).toDouble());
  }

  double atom(int depth) {
    if (take('(')) return group(depth);
    final number = _number.matchAsPrefix(source, cursor);
    if (number != null) {
      cursor = number.end;
      return _checked(double.parse(number[0]!));
    }
    final name = _name.matchAsPrefix(source, cursor);
    if (name == null) fail('Expected a value');
    cursor = name.end;
    final id = name[0]!.toLowerCase();
    switch (id) {
      case 'pi':
      case 'π':
        return math.pi;
      case 'e':
        return math.e;
      case 'ans':
        return ans ?? (throw const CalculationError('No previous answer'));
      default:
        if (!take('(')) fail('Expected (');
        return _checked(function(id, group(depth)));
    }
  }

  double group(int depth) {
    final x = sum(depth + 1);
    if (!take(')')) fail('Expected )');
    return x;
  }

  double function(String id, double x) {
    double inverse(double radians) =>
        angle == Angle.deg ? radians * (180 / math.pi) : radians;

    return switch (id) {
      'square' => x * x,
      'sqrt' =>
        x >= 0
            ? math.sqrt(x)
            : throw const CalculationError('Square root needs x ≥ 0'),
      'inv' => _divide(1, x),
      'fact' => _factorial(x),
      'ln' || 'log' || 'log10' when x <= 0 => throw const CalculationError(
        'Logarithm needs x > 0',
      ),
      'ln' => math.log(x),
      'log' || 'log10' => math.log(x) / math.ln10,
      'exp' => math.exp(x),
      'sin' || 'cos' || 'tan' => trig(id, x),
      'asin' || 'acos' when x.abs() > 1 => throw const CalculationError(
        'Use a value from −1 to 1',
      ),
      'asin' => inverse(math.asin(x)),
      'acos' => inverse(math.acos(x)),
      'atan' => inverse(math.atan(x)),
      _ => throw const CalculationError('Unknown function'),
    };
  }

  double trig(String id, double x) {
    final quarter = angle == Angle.deg ? 90.0 : math.pi / 2;
    final turns = x / quarter;
    if (turns.abs() > 1e9) {
      throw const CalculationError('Angle too large');
    }
    final nearest = turns.round();
    // Handle exact axes separately, including negative multiples.
    if (turns == nearest ||
        (x - nearest * quarter).abs() < 1e-14 && nearest.isOdd) {
      final quadrant = nearest % 4;
      return switch (id) {
        'sin' => const [0.0, 1.0, 0.0, -1.0][quadrant],
        'cos' => const [1.0, 0.0, -1.0, 0.0][quadrant],
        _ when nearest.isOdd => throw const CalculationError(
          'Tangent is undefined here',
        ),
        _ => 0,
      };
    }
    final radians = angle == Angle.deg ? (x.remainder(360) * math.pi / 180) : x;
    return switch (id) {
      'sin' => math.sin(radians),
      'cos' => math.cos(radians),
      _ => math.tan(radians),
    };
  }
}

double _factorial(double x) {
  if (x < 0 || x != x.truncateToDouble()) {
    throw const CalculationError('Factorial needs a whole number ≥ 0');
  }
  if (x > 170) throw const CalculationError('Factorial limit is 170');
  var result = 1.0;
  for (var i = 2; i <= x; i++) {
    result *= i;
  }
  return result;
}

double _divide(double x, double y) {
  if (y == 0) throw const CalculationError('Cannot divide by zero');
  return _checked(x / y);
}

double _checked(double value) {
  if (value.isNaN) throw const CalculationError('No real result');
  if (!value.isFinite) throw const CalculationError('Number too large');
  return value;
}
