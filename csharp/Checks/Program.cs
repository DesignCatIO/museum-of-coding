using Ledger;

int count = 0;
void Check(bool ok, string description)
{
    if (!ok) throw new Exception($"Failed check: {description}");
    count++;
}

void Value(string text, double expected, Angle mode = Angle.Degrees)
{
    double actual = Calculation.Evaluate(text, mode, 7);
    Check(Math.Abs(actual - expected) <= 1e-12 * Math.Max(1, Math.Abs(expected)),
        $"{text} ({mode}): expected {expected}, got {actual}");
}

void Reject(string text, Angle mode = Angle.Degrees)
{
    try { Calculation.Evaluate(text, mode); }
    catch (CalculationError) { count++; return; }
    throw new Exception($"Unexpectedly accepted {text}");
}

Value("2+3*4", 14);
Value("(2+3)*4", 20);
Value("2^3^2", 512);
Value("-2^2", -4);
Value("2^-3", .125);
Value("1e-3*1000", 1);
Value(" −.5 × +2. ÷ 1E+1 ", -.1);
Value("sin(30)", .5);
Value("cos(π)", -1, Angle.Radians);
Value("asin(0.5)", 30);
Value("acos(0)", Math.PI / 2, Angle.Radians);
Value("atan(1)", 45);
Value("tan(pi/4)", 1, Angle.Radians);
Value("log10(1000)", 3);
Value("ln(e)", 1);
Value("0!", 1);
Value("5!", 120);
Value("sqrt(sq(Ans))+inv(4)+exp(0)", 8.25);
Value("fact(4)+3!^2", 60);
Check(!double.IsNegative(Calculation.Evaluate("-0")), "normalized zero");
foreach (string bad in new[] { "", "2 +", "(2 + 3", "1)", "()", "2..3", "1.0.1", "4x", "1 2",
    "pi(2)", "nosuch(1)", "2e-", ".", "1/0", "inv(0)", "sqrt(-1)", "ln(0)", "log(-2)",
    "(-2)!", "1.2!", "171!", "exp(9999)", "1e309", "1e308*10*0", "0^-1", "0^0", "(-4)^.5",
    "acos(-2)", "asin(2)", "tan(90)", "tan(-270)", new string('1', 513), new string('-', 65) + "2",
    new string('(', 65) + "2" + new string(')', 65) })
    Reject(bad);
Reject("tan(pi/2)", Angle.Radians);
Reject("tan(11*pi/2)", Angle.Radians);
Reject("tan(9000000000000000)");
Value("tan(89)", 57.28996163075943);
Reject("tan(-3*pi/2)", Angle.Radians);

var desk = new DeskModel();
Check(!desk.Store.CanExecute() && !desk.Recall.CanExecute(), "empty commands disabled");
desk.Insert("8");
desk.Store.Execute();
desk.Registers[1].Select.Execute();
desk.Insert("2");
desk.Store.Execute();
desk.Registers[0].Select.Execute();
desk.Recall.Execute();
desk.Insert("÷");
desk.Registers[1].Select.Execute();
desk.Recall.Execute();
Check(desk.Expression == "(8)÷(2)" && desk.Display == "4", "preview recalled values");
desk.Calculate.Execute();
Check(desk.Answer == 4 && desk.Committed, "divide registers");
desk.Forget.Execute();
Check(!desk.Recall.CanExecute() && desk.Registers[0].Value == 8, "clear only Beta");
desk.Edit("-2");
desk.Store.Execute();
desk.Recall.Execute();
desk.Insert("^2");
desk.Calculate.Execute();
Check(desk.Answer == 4, "negative recall is atomic");
foreach (string text in new[] { "1/0", "sqrt(-1)", "exp(1000)", "(1" })
{
    desk.Edit(text);
    desk.Calculate.Execute();
    Check(!desk.Committed && desk.Error != null && desk.Answer == 4 && desk.Expression == text &&
        desk.Display == "—" && !desk.Store.CanExecute(), "failed calculation preserves answer");
    desk.Edit("Ans");
    desk.Calculate.Execute();
    Check(desk.Error == null && desk.Display == "4", "recovered");
}
desk.Insert("1/3");
desk.Calculate.Execute();
Check(desk.Display == "0.333333333333", "display rounds");
desk.Insert("*3");
desk.Calculate.Execute();
Check(desk.Answer == 1, "continue from full precision");
desk.Insert("0");
Check(desk.Expression == "0", "fresh digit");
desk.Edit("sin(30)");
desk.Calculate.Execute();
Check(desk.Display == "0.5", "degree result");
desk.SetMode(Angle.Radians);
Check(!desk.Committed && desk.Display != "0.5", "mode change refreshes preview");
desk.Edit("1+81");
desk.Select(4, 2);
desk.Insert("sqrt(");
Check(desk.Display == "10", "wrap selection");
desk.Backspace();
desk.Calculate.Execute();
Check(desk.Error != null, "missing parenthesis");
desk.Insert(")");
Check(desk.Error == null && desk.Display == "10", "corrected in place");
desk.Clear.Execute();
Check(desk.Expression == "" && Math.Abs(desk.Answer - .5) < 1e-12 && desk.Registers[1].Value == -2,
    "clear preserves memory");
Console.WriteLine($"Passed {count} checks.");
