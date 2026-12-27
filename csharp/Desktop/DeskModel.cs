using System.ComponentModel;
using System.Globalization;
using System.Windows.Input;

namespace Ledger;

internal sealed class ActionCommand(Action execute, Func<bool>? enabled = null) : ICommand
{
    public event EventHandler? CanExecuteChanged;
    public bool CanExecute(object? parameter = null) => enabled?.Invoke() ?? true;
    public void Execute(object? parameter = null)
    {
        if (CanExecute(parameter)) execute();
    }
    public void Refresh() => CanExecuteChanged?.Invoke(this, EventArgs.Empty);
}

internal sealed class Register(string name, DeskModel desk)
{
    public string Name => name;
    public double? Value { get; private set; }
    public string Display => Value is double x ? DeskModel.Format(x) : "Empty";

    public ActionCommand Select { get; } = new(() => desk.Activate(name));

    // Store and recall refer to the same selected register even in the flyout.
    public void Store(double? value)
    {
        Value = value;
        desk.Activate(name);
    }
}

internal sealed class DeskModel : INotifyPropertyChanged
{
    public event PropertyChangedEventHandler? PropertyChanged;
    public event Action<int>? PlaceCaret;

    public Register[] Registers { get; }
    public Register Active { get; private set; }
    public Angle Mode { get; private set; } = Angle.Degrees;
    public string Expression { get; private set; } = "";
    public double Answer { get; private set; }
    public bool Committed { get; private set; }
    public string? Error { get; private set; }
    private double? preview;
    private int start, end;

    public string Display => Error != null ? "—" : Committed ? Format(Answer)
        : preview is double x ? Format(x) : Expression == "" ? "0" : "…";
    public string Status => Error != null ? "Error" : Committed ? "Result" :
        Expression == "" ? "Ready" : "Preview";

    public ActionCommand Calculate { get; }
    public ActionCommand Clear { get; }
    public ActionCommand Store { get; }
    public ActionCommand Recall { get; }
    public ActionCommand Forget { get; }

    public DeskModel()
    {
        Registers = [new("Alpha", this), new("Beta", this), new("Gamma", this)];
        Active = Registers[0];
        Calculate = new(Commit, () => !string.IsNullOrWhiteSpace(Expression));
        Clear = new(() => Replace("", 0));
        Store = new(() => { if (TryCommit()) Active.Store(Answer); },
            () => Calculate.CanExecute() && Error == null);
        Recall = new(() => Insert($"({Active.Value!.Value.ToString("R", CultureInfo.InvariantCulture)})"),
            () => Active.Value.HasValue);
        Forget = new(() => Active.Store(null), () => Active.Value.HasValue);
    }

    public static string Format(double value) =>
        value.ToString("G12", CultureInfo.InvariantCulture).Replace('-', '−');

    private void Refresh()
    {
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(null));
        Calculate.Refresh();
        Store.Refresh();
        Recall.Refresh();
        Forget.Refresh();
    }

    public void Activate(string name)
    {
        Active = Registers.Single(slot => slot.Name == name);
        Refresh();
    }

    public void SetMode(Angle mode)
    {
        if (Mode == mode) return;
        Mode = mode;
        Edit(Expression);
    }

    public void Edit(string text)
    {
        Expression = text;
        start = end = text.Length;
        Committed = false;
        Error = null;
        try { preview = Calculation.Evaluate(text, Mode, Answer); }
        catch (CalculationError) { preview = null; }
        Refresh();
    }

    private void Commit() => TryCommit();

    private bool TryCommit()
    {
        if (Committed) return true;
        try
        {
            Answer = Calculation.Evaluate(Expression, Mode, Answer);
            Error = null;
            Committed = true;
        }
        catch (CalculationError error)
        {
            Error = error.Message;
        }
        Refresh();
        return Committed;
    }

    public void Select(int a, int b)
    {
        start = Math.Clamp(Math.Min(a, b), 0, Expression.Length);
        end = Math.Clamp(Math.Max(a, b), 0, Expression.Length);
    }

    private void Replace(string text, int caret)
    {
        if (text.Length > Calculation.MaxLength)
        {
            Committed = false;
            Error = $"Limit input to {Calculation.MaxLength} characters.";
            Refresh();
            return;
        }
        Edit(text);
        start = end = caret;
        PlaceCaret?.Invoke(caret);
    }

    public bool AtResultEnd => Committed && start == Expression.Length;

    public void Insert(string token)
    {
        if (AtResultEnd)
        {
            var prefix = "+-−*×/÷^!".Contains(token[0]) ? "Ans" : "";
            Replace(prefix + token, prefix.Length + token.Length);
            return;
        }

        string insertion = token;
        if (start != end && token.EndsWith('(') && token.Length > 1)
            insertion += Expression[start..end] + ")";
        Replace(Expression[..start] + insertion + Expression[end..], start + insertion.Length);
    }

    public void Backspace()
    {
        if (start == end && start > 0)
        {
            start--;
            if (start > 0 && char.IsSurrogatePair(Expression, start - 1)) start--;
        }
        Replace(Expression[..start] + Expression[end..], start);
    }
}
