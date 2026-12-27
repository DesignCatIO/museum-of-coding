using Avalonia;
using Avalonia.Automation;
using Avalonia.Controls;
using Avalonia.Controls.Primitives;
using Avalonia.Data;
using Avalonia.Input;
using Avalonia.Interactivity;
using Avalonia.Layout;
using Avalonia.Media;
using Avalonia.Threading;

namespace Ledger;

internal sealed class DeskWindow : Window
{
    private static readonly IBrush Ink = Brush.Parse("#161C24");
    private static readonly IBrush KeyFace = Brush.Parse("#26313D");
    private static readonly IBrush Accent = Brush.Parse("#81ECD0");
    private static readonly IBrush AccentShade = Brush.Parse("#20413F");
    private static readonly IBrush White = Brush.Parse("#F2F6FB");
    private static readonly IBrush Subtle = Brush.Parse("#B5C6D7");
    private static readonly IBrush Alert = Brush.Parse("#FFA99C");

    private readonly DeskModel desk = new();
    private readonly TextBox field = new()
    {
        TabIndex = 0, FontSize = 21, Watermark = "Enter an expression",
        TextAlignment = TextAlignment.Right, Padding = new Thickness(8, 4),
        VerticalContentAlignment = VerticalAlignment.Center,
        Background = Brushes.Transparent, BorderThickness = new Thickness(0, 0, 0, 1),
        Foreground = White, CaretBrush = Accent
    };
    private readonly TextBlock status = Label("", 13, Subtle);
    private readonly TextBlock result = Label("", 46, White);
    private readonly Button memory = MakeButton("", "Choose a memory register");
    private readonly Flyout slots = new() { Placement = PlacementMode.BottomEdgeAlignedLeft };
    private readonly Button[] slotButtons = new Button[3];
    private readonly Button degrees = MakeButton("DEG", "Degrees");
    private readonly Button radians = MakeButton("RAD", "Radians");

    public DeskWindow()
    {
        Width = 564;
        Height = 640;
        MinWidth = 466;
        MinHeight = 540;
        Background = Ink;
        Foreground = White;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        DataContext = desk;
        var body = new Grid
        {
            Margin = new Thickness(18),
            ColumnDefinitions = new ColumnDefinitions("*,*,*,*,*,*"),
            RowDefinitions = new RowDefinitions("36,42,64,40,*,*,*,*,*,*"),
            RowSpacing = 8, ColumnSpacing = 8
        };
        Content = body;
        Put(body, field, 1, 0, 6);
        AutomationProperties.SetName(field, "Expression");
        field.TextChanging += (_, _) =>
        {
            if ((field.Text ?? "") != desk.Expression) desk.Edit(field.Text ?? "");
        };
        desk.PlaceCaret += position =>
        {
            field.Text = desk.Expression;
            field.CaretIndex = position;
            field.ClearSelection();
        };
        desk.PropertyChanged += (_, _) => UpdateDesk();
        BuildHeader(body);
        BuildDisplay(body);
        BuildMemory(body);
        BuildPad(body);
        AddHandler(KeyDownEvent, KeyPressed, RoutingStrategies.Tunnel);
        AddHandler(TextInputEvent, TextEntered, RoutingStrategies.Tunnel);
        Opened += (_, _) => field.Focus();
        UpdateDesk();
    }

    private static void Put(Grid grid, Control child, int row, int column, int span = 1)
    {
        Grid.SetRow(child, row);
        Grid.SetColumn(child, column);
        Grid.SetColumnSpan(child, span);
        grid.Children.Add(child);
    }

    private static TextBlock Label(string text, double size, IBrush color) => new()
    {
        Text = text, FontSize = size, Foreground = color,
        VerticalAlignment = VerticalAlignment.Center
    };

    private static Button MakeButton(string caption, string description)
    {
        var button = new Button
        {
            Content = caption, Background = KeyFace, Foreground = White,
            CornerRadius = new CornerRadius(7), Padding = new Thickness(3, 1),
            HorizontalAlignment = HorizontalAlignment.Stretch,
            VerticalAlignment = VerticalAlignment.Stretch,
            HorizontalContentAlignment = HorizontalAlignment.Center,
            VerticalContentAlignment = VerticalAlignment.Center,
            FontSize = 15, FontWeight = FontWeight.Medium
        };
        AutomationProperties.SetName(button, description);
        if (description != caption) ToolTip.SetTip(button, description);
        return button;
    }

    private Button Wire(Button button, ActionCommand command)
    {
        button.Command = command;
        button.Click += (_, _) =>
        {
            SyncSelection();
            Dispatcher.UIThread.Post(() => field.Focus());
        };
        return button;
    }

    private void BuildHeader(Grid body)
    {
        var title = new StackPanel
        {
            Orientation = Orientation.Horizontal, Spacing = 10, VerticalAlignment = VerticalAlignment.Center
        };
        title.Children.Add(new PathIcon
        {
            Width = 24, Height = 24, Foreground = Accent,
            Data = Geometry.Parse("M0,0 H22 V5 H0 Z M0,9 H16 V14 H0 Z M0,18 H10 V23 H0 Z")
        });
        title.Children.Add(Label("Ledger", 22, White));
        Put(body, title, 0, 0, 4);
        Put(body, Wire(degrees, new(() => desk.SetMode(Angle.Degrees))), 0, 4);
        Put(body, Wire(radians, new(() => desk.SetMode(Angle.Radians))), 0, 5);
    }

    private void BuildDisplay(Grid body)
    {
        result.Bind(TextBlock.TextProperty, new Binding(nameof(DeskModel.Display)));
        AutomationProperties.SetLiveSetting(result, AutomationLiveSetting.Polite);
        AutomationProperties.SetLiveSetting(status, AutomationLiveSetting.Assertive);
        status.TextWrapping = TextWrapping.Wrap;
        Put(body, status, 2, 0, 1);
        Put(body, new Viewbox
        {
            Child = result, StretchDirection = StretchDirection.DownOnly,
            HorizontalAlignment = HorizontalAlignment.Right, Margin = new Thickness(0, 0, 6, 0)
        }, 2, 1, 5);
    }

    private void BuildMemory(Grid body)
    {
        var panel = new StackPanel { Width = 364, Spacing = 7 };
        panel.Children.Add(Label("Memory registers", 17, White));
        for (int i = 0; i < slotButtons.Length; i++)
        {
            var register = desk.Registers[i];
            var slot = slotButtons[i] = MakeButton("", register.Name);
            slot.Height = 42;
            slot.Command = register.Select;
            slot.Click += (_, _) => slots.Hide();
            panel.Children.Add(slot);
        }
        var forget = MakeButton("Clear register", "Clear the active register (F4)");
        forget.Command = desk.Forget;
        forget.Height = 36;
        panel.Children.Add(forget);
        slots.Content = panel;
        slots.Closed += (_, _) => field.Focus();
        memory.Flyout = slots;
        memory.BorderBrush = Accent;
        memory.Foreground = Accent;
        Put(body, memory, 3, 0, 2);
        Put(body, Wire(MakeButton("Store", "Calculate and store (F2)"), desk.Store), 3, 2);
        Put(body, Wire(MakeButton("Recall", "Recall this register (F3)"), desk.Recall), 3, 3);
        var clear = Wire(MakeButton("C", "Clear expression (Escape)"), desk.Clear);
        clear.Foreground = Alert;
        clear.FontSize = 18;
        Put(body, clear, 3, 4);
        var erase = Wire(MakeButton("", "Backspace"), new(() => InsertOrDelete(null)));
        erase.Content = new PathIcon
        {
            Width = 22, Height = 18,
            Data = Geometry.Parse("F0 M0 10 L8 1 H25 V19 H8 Z M2.6 10 L9 3 H23 V17 H9 Z " +
                                  "M11 7 L12.5 5.5 L16 9 L19.5 5.5 L21 7 L17.5 10.5 L21 14 " +
                                  "L19.5 15.5 L16 12 L12.5 15.5 L11 14 L14.5 10.5 Z")
        };
        Put(body, erase, 3, 5);
    }

    private void BuildPad(Grid body)
    {
        void Add(int row, int column, string label, string token, string description, int span = 1)
        {
            var button = Wire(MakeButton(label, description), token == "="
                ? desk.Calculate : new ActionCommand(() => InsertOrDelete(token)));
            if (token == "=")
            {
                button.Foreground = Ink;
                button.Background = Accent;
                button.FontSize = 26;
            }
            else if (row >= 2 && column == 5)
            {
                button.Foreground = Accent;
                button.Background = AccentShade;
                button.FontSize = 25;
            }
            else if (char.IsAsciiDigit(token[0]) || token == ".")
            {
                button.Background = Brush.Parse("#394858");
                button.FontSize = 22;
            }
            else
            {
                button.FontSize = row == 0 ? 17 : 18;
                button.Foreground = row == 0 && column >= 3 ? Accent : White;
            }
            Put(body, button, row + 4, column, span);
        }

        Add(0, 0, "sin", "sin(", "Sine");
        Add(0, 1, "cos", "cos(", "Cosine");
        Add(0, 2, "tan", "tan(", "Tangent");
        Add(0, 3, "asin", "asin(", "Inverse sine");
        Add(0, 4, "acos", "acos(", "Inverse cosine");
        Add(0, 5, "atan", "atan(", "Inverse tangent");
        Add(1, 0, "ln", "ln(", "Natural logarithm");
        Add(1, 1, "log", "log(", "Base-10 logarithm");
        Add(1, 2, "exp", "exp(", "Exponential");
        Add(1, 3, "(", "(", "Open parenthesis");
        Add(1, 4, ")", ")", "Close parenthesis");
        Add(1, 5, "n!", "!", "Factorial");
        Add(2, 0, "x²", "sq(", "Square");
        Add(2, 1, "√x", "sqrt(", "Square root");
        Add(3, 0, "xʸ", "^", "Power");
        Add(3, 1, "1/x", "inv(", "Reciprocal");
        Add(4, 0, "π", "π", "Pi");
        Add(4, 1, "e", "e", "Euler's number");
        Add(5, 0, "Ans", "Ans", "Last result", 2);
        for (int i = 0; i < 9; i++)
        {
            string digit = (i + 1).ToString();
            Add(4 - i / 3, 2 + i % 3, digit, digit, digit);
        }
        Add(5, 2, "0", "0", "0");
        Add(5, 3, ".", ".", "Decimal point");
        Add(5, 4, "=", "=", "Calculate (Enter)");
        Add(2, 5, "÷", "÷", "Divide");
        Add(3, 5, "×", "×", "Multiply");
        Add(4, 5, "−", "−", "Subtract");
        Add(5, 5, "+", "+", "Add");
    }

    private static void Highlight(Button button, bool selected)
    {
        button.Background = selected ? AccentShade : KeyFace;
        button.Foreground = selected ? Accent : Subtle;
        button.BorderBrush = selected ? Accent : Brushes.Transparent;
    }

    private void UpdateDesk()
    {
        Highlight(degrees, desk.Mode == Angle.Degrees);
        Highlight(radians, desk.Mode == Angle.Radians);
        AutomationProperties.SetName(degrees, desk.Mode == Angle.Degrees ? "Degrees selected" : "Degrees");
        AutomationProperties.SetName(radians, desk.Mode == Angle.Radians ? "Radians selected" : "Radians");
        status.Text = desk.Error ?? desk.Status;
        status.Foreground = desk.Error != null ? Alert : Subtle;
        Grid.SetColumnSpan(status, desk.Error != null ? 5 : 1);
        AutomationProperties.SetHelpText(field, desk.Error ?? "Press Enter to calculate.");
        string mode = desk.Mode == Angle.Degrees ? "DEG" : "RAD";
        string value = desk.Committed ? desk.Display : desk.Status;
        Title = $"Ledger · {value} · {mode} · {desk.Active.Name}";
        memory.Content = $"M   {desk.Active.Name}  ▾";
        AutomationProperties.SetName(memory, $"Memory, {desk.Active.Name}, {desk.Active.Display}");
        for (int i = 0; i < slotButtons.Length; i++)
        {
            var register = desk.Registers[i];
            var button = slotButtons[i];
            bool active = desk.Active == register;
            Highlight(button, active);
            string name = active ? $"{register.Name} (active)" : register.Name;
            button.Content = $"{name}    {register.Display}";
            AutomationProperties.SetName(button, $"{name}, {register.Display}");
        }
    }

    private void SyncSelection() => desk.Select(field.SelectionStart, field.SelectionEnd);

    private void InsertOrDelete(string? token)
    {
        SyncSelection();
        if (token == null) desk.Backspace();
        else desk.Insert(token);
    }

    private void TextEntered(object? sender, TextInputEventArgs e)
    {
        if (slots.IsOpen || string.IsNullOrEmpty(e.Text)) return;
        SyncSelection();
        if (e.Text == "=") desk.Calculate.Execute();
        else if (desk.AtResultEnd || !field.IsFocused) desk.Insert(e.Text);
        else return; // Native editing, selection, IME and undo stay with TextBox.
        e.Handled = true;
        field.Focus();
    }

    private void KeyPressed(object? sender, KeyEventArgs e)
    {
        if (slots.IsOpen) return;
        SyncSelection();
        if (e.KeyModifiers == KeyModifiers.Control && e.Key is >= Key.D1 and <= Key.D3)
            desk.Registers[e.Key - Key.D1].Select.Execute();
        else if (e.KeyModifiers == KeyModifiers.None)
        {
            switch (e.Key)
            {
                case Key.Escape: desk.Clear.Execute(); break;
                case Key.Enter when field.IsFocused: desk.Calculate.Execute(); break;
                case Key.F2: desk.Store.Execute(); break;
                case Key.F3: desk.Recall.Execute(); break;
                case Key.F4: desk.Forget.Execute(); break;
                case Key.F6: desk.SetMode(desk.Mode == Angle.Degrees ? Angle.Radians : Angle.Degrees); break;
                case Key.Back when !field.IsFocused: desk.Backspace(); break;
                default: return;
            }
        }
        else return;
        e.Handled = true;
        field.Focus();
    }
}
