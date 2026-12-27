class ModelTest {
    static var count = 0;

    static function check(ok:Bool, label:String) {
        if (!ok) throw label;
        count++;
    }

    static function run(sequence:String, ?model:Calculator):Calculator {
        if (model == null) model = new Calculator();
        for (token in sequence.split(" ")) {
            if (~/^[0-9.]+$/.match(token)) {
                for (digit in token.split("")) model.press(digit);
            } else model.press(token);
        }
        return model;
    }

    static function expect(sequence:String, expected:Float) {
        var m = run(sequence);
        check(m.error == "" && Math.abs(m.value - expected) <= 1e-12 * Math.max(1, Math.abs(expected)),
            '$sequence gave ${m.value} ${m.error}, expected $expected');
    }

    static function reject(sequence:String, retained:Float) {
        var m = run(sequence);
        check(m.error != "" && m.value == retained, '$sequence gave ${m.value} ${m.error}');
    }

    static function main() {
        expect("2 + 3 * 4 =", 20);
        expect("2 ^ 3 =", 8);
        expect("2 + * 4 =", 8);
        expect("3.1.4", 3.14);
        expect("1 sign .2345678901234", -1.2345678901234);
        reject("1234567890123456", 12345678901234.0);
        expect("1234567890123456 back 9", 12345678901239.0);
        expect(".5 sign", -0.5);
        expect("0 sign", 0);
        expect("7 + 9 CE 2 =", 9);
        expect("3 + 15 back =", 4);
        expect("2 + 3 = = * 4 =", 20);
        expect("2 + 3 = 4", 4);
        expect("5 + 81 root =", 14);
        expect("5 + 2 AC 1", 1);
        expect("1 / 3 = * 3 =", 1);
        expect("30 sin", 0.5);
        expect("mode pi cos", -1);
        expect(".5 inv sin", 30);
        expect(".5 inv mode sin", Math.PI / 6);
        expect("0 inv cos", 90);
        expect("1 inv tan", 45);
        expect("45 tan", 1);
        expect("1000 log", 3);
        expect("e ln", 1);
        expect("1 exp", Math.exp(1));
        expect("0 fact", 1);
        expect("5 fact", 120);
        expect("13 fact", 6227020800.0);
        expect("2 recip square", .25);
        reject("7 / 0 =", 0);
        reject("3 sign root", -3);
        reject("2 sign fact", -2);
        reject("1.1 fact", 1.1);
        reject("0 ln", 0);
        reject("2 inv cos", 2);
        reject("90 tan", 90);
        reject("270 sign tan", -270);
        reject("mode pi / 2 = tan", Math.PI / 2);
        reject("mode pi * 100000.5 = tan", Math.PI * 100000.5);
        check(run("270 cos").display() == "0", "exact quarter turn");
        check(run("mode pi sin").value == 0, "exact half turn");
        check(run("mode 10 ^ 20 sign = sin").value > 0, "small angles");
        reject("1000 exp", 1000);
        reject("167 fact", 167);
        reject("10 ^ 999 =", 999);
        reject("10 ^ 999 sign =", -999);
        reject("2 sign ^ .5 =", .5);
        var m = run("8 / 0 =");
        check(m.context() == "8 /" && m.error != "", "lost pending dividend");
        run("2 =", m);
        check(m.value == 4 && m.error == "", "retry division");
        expect("1 sign root sign root", 1);
        expect("10 ^ 999 = 2 =", 100);
        check(run("0.00 sign").display() == "0.00", "negative zero");
        check(run("pi").display() == "3.14159265", "rounding");
        check(run("10 ^ 150 =").display() == "1e150", "large readout");
        check(run("10 ^ 20 sign =").display() == "1e-20", "small readout");
        check(run("9.999999999 =").display() == "10", "rounding carry");
        Sys.println('$count model checks passed');
    }
}
