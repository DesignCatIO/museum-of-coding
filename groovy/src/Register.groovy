package ledger

class Register {
    static final Map GLYPHS = ['+':'+', '-':'−', '*':'×', '/':'÷', '^':'^']
    final Arithmetic math = new Arithmetic()
    final List<String> tape = []
    final Map<String, Closure> commands = [:]
    double value
    double left
    String pending
    boolean waiting
    String repeatOp
    double repeatValue
    String error
    private String entry

    Register() {
        ('0'..'9').each { digit -> commands[digit] = { type(digit) } }
        commands['.'] = { type('.') }
        commands['back'] = {
            if (entry) {
                String shorter = entry.dropRight(1)
                edit(shorter in ['', '-', '-0'] ? '0' : shorter)
            }
        }
        commands['sign'] = {
            if (value != 0) {
                if (entry) edit(entry.startsWith('-') ? entry.substring(1) : '-' + entry)
                else setResult(-value)
            }
        }
        commands['pi'] = { setResult(Math.PI) }
        commands['e'] = { setResult(Math.E) }
        commands['CE'] = { setResult(0) }
        commands['AC'] = {
            pending = null
            left = 0
            setResult(0)
        }
        commands['paper'] = { tape.clear() }
        commands['mode'] = { math.degrees = !math.degrees }
        math.unary.keySet().each { op ->
            commands[op] = { setResult(math.apply(op, value)) }
        }
        math.binary.keySet().each { op ->
            commands[op] = {
                if (pending && !waiting) post(pending, left, value)
                left = value
                pending = op
                waiting = true
                entry = null
            }
        }
        commands['='] = {
            if (pending) {
                double right = value
                post(pending, left, right)
                repeatOp = pending
                repeatValue = right
                pending = null
            } else if (repeatOp) {
                post(repeatOp, value, repeatValue)
            } else {
                entry = null
            }
        }
    }

    void press(String key) {
        Closure action = commands[key]
        if (!action) return
        if (key in ['mode', 'paper']) {
            action()
            return
        }
        if (error && (key == '=' || math.binary.containsKey(key) || math.unary.containsKey(key))) return
        if (key != '=') repeatOp = null
        try {
            action()
            error = null
        } catch (ArithmeticException failure) {
            error = failure.message
            repeatOp = null
        }
    }

    String getDisplay() {
        entry ?: Arithmetic.format(value)
    }

    private void type(String key) {
        String prefix = error ? '' : entry ?: ''
        if (key == '.') {
            if (!prefix.contains('.')) edit((prefix ?: '0') + '.')
        } else {
            if (prefix.replace('.', '').replace('-', '').size() >= 15) {
                throw new ArithmeticException('15 digit limit')
            }
            edit(prefix == '0' ? key : prefix + key)
        }
    }

    private void edit(String text) {
        if (text ==~ /-0\.0*/) text = text.substring(1)
        value = Double.parseDouble(text)
        entry = text
        waiting = false
    }

    private void setResult(double result) {
        value = result
        entry = null
        waiting = false
    }

    // Arithmetic checks run before any mutations so the operands survive failure.
    private void post(String op, double a, double b) {
        double total = math.apply(op, a, b)
        String receipt = '  ' + Arithmetic.format(a, true) +
            '\n' + GLYPHS[op] + ' ' + Arithmetic.format(b, true) +
            '\n= ' + Arithmetic.format(total, true)
        tape.add(receipt)
        if (tape.size() > 100) tape.remove(0)
        setResult(total)
    }
}
