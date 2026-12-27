module workbench;

import evaluator;
import session;
import palette;
import gtk.AccelGroup;
import gtk.Box;
import gtk.Button;
import gtk.Clipboard;
import gtk.CssProvider;
import gtk.Entry;
import gtk.Grid;
import gtk.Image;
import gtk.Label;
import gtk.MainWindow;
import gtk.Menu;
import gtk.MenuBar;
import gtk.MenuItem;
import gtk.Paned;
import gtk.RadioButton;
import gtk.StyleContext;
import gtk.Toolbar;
import gtk.ToolButton;
import gtk.Widget;
import gdk.Display;
import gdk.Keymap;
import gdk.Keysyms;
import gdk.Screen;
import gdk.c.types : GdkEventKey, GdkModifierType;
import std.ascii : isAlphaNum;

private enum css = `
    #heading { font-size: 17px; font-weight: bold; }
    #mark { background: #ad303d; color: white; font: bold italic 21px serif;
            border-radius: 4px; padding: 1px 8px; }
    #expression { font: 20px monospace; padding: 9px; }
    #result { background: #242e38; border-radius: 5px; color: #fafbfc; padding: 14px; }
    #answer { font: bold 29px monospace; }
    #caption { color: #c5d1d9; font-weight: bold; }
    #error { color: #ffada9; font-weight: bold; }
    #keys button { font: 19px sans-serif; min-height: 31px; padding: 5px; }
    #keys button.operator { font-size: 24px; font-weight: bold; }
    #keys button.utility { font-size: 16px; font-weight: bold; }
    #keys button#equals { background: #ad303d; color: white;
                          border-color: #922534; text-shadow: none; }
    #keys button#equals:hover { background: #c43747; }
    #keys button#equals:active { background: #892230; }
`;

class Workbench : MainWindow
{
    private Session model;
    private Entry input;
    private Label answer;
    private Label caption;
    private Palette palette;
    private AccelGroup shortcuts;
    private bool updating;

    this()
    {
        super("Function Palette · D Scientific Calculator");
        setDefaultSize(800, 656);
        setSizeRequest(730, 570);
        auto theme = new CssProvider();
        theme.loadFromData(css);
        StyleContext.addProviderForScreen(Screen.getDefault(), theme, 600);

        auto root = new Box(GtkOrientation.VERTICAL, 0);
        add(root);
        input = new Entry();
        palette = new Palette((name) => insert(name, true));
        buildCommands(root);
        auto split = new Paned(GtkOrientation.HORIZONTAL);
        split.pack1(palette, false, false);
        split.pack2(calculator(), true, false);
        split.setPosition(285);
        root.packStart(split, true, true, 0);
        addOnKeyPress((GdkEventKey* event, Widget _) {
            if (event.keyval != GdkKeysyms.GDK_Escape) return false;
            if (palette.clearFilter()) focusExpression();
            else clearInput();
            return true;
        });
        refresh();
    }

    void focusExpression()
    {
        input.grabFocusWithoutSelecting();
    }

    private void buildCommands(Box root)
    {
        shortcuts = new AccelGroup();
        addAccelGroup(shortcuts);
        auto bar = new MenuBar();
        auto tools = new Toolbar();
        tools.setStyle(GtkToolbarStyle.BOTH_HORIZ);
        tools.setIconSize(GtkIconSize.SMALL_TOOLBAR);
        root.packStart(bar, false, true, 0);
        root.packStart(tools, false, true, 0);

        auto calc = menu(bar, "_Calculator");
        command(calc, "_Calculate", &calculate);
        command(calc, "C_lear", &clearInput, 'n', tools, "edit-clear-symbolic");
        command(calc, "Copy _answer", &copyAnswer, 'y', tools, "edit-copy-symbolic");
        command(calc, "_Quit", &close, 'q');
        auto navigate = menu(bar, "_Navigate");
        command(navigate, "_Filter", &palette.focusFilter, 'f', tools, "edit-find-symbolic");
        command(navigate, "_Expression", &focusExpression, 'l', tools, "document-edit-symbolic");
    }

    private Menu menu(MenuBar bar, string title)
    {
        auto category = new MenuItem(title);
        auto list = new Menu();
        category.setSubmenu(list);
        bar.append(category);
        return list;
    }

    private void command(Menu list, string label, void delegate() action,
                         uint key = 0, Toolbar tools = null, string icon = "")
    {
        auto item = new MenuItem(label);
        item.addOnActivate((_) => action());
        if (key)
            item.addAccelerator("activate", shortcuts, key, GdkModifierType.CONTROL_MASK,
                                GtkAccelFlags.VISIBLE);
        list.append(item);
        if (tools is null) return;
        auto button = new ToolButton(new Image(icon, GtkIconSize.SMALL_TOOLBAR), label);
        button.setUseUnderline(true);
        button.setIsImportant(true);
        button.addOnClicked((_) => action());
        tools.insert(button);
    }

    private Box calculator()
    {
        auto panel = new Box(GtkOrientation.VERTICAL, 10);
        panel.setBorderWidth(14);
        auto heading = new Box(GtkOrientation.HORIZONTAL, 8);
        auto mark = new Label("D");
        mark.setName("mark");
        heading.packStart(mark, false, false, 0);
        auto title = new Label("Scientific calculator");
        title.setName("heading");
        heading.packStart(title, false, false, 0);
        auto modes = new Box(GtkOrientation.HORIZONTAL, 0);
        modes.getStyleContext().addClass("linked");
        auto deg = new RadioButton("DEG");
        auto rad = new RadioButton(deg, "RAD");
        foreach (mode; [deg, rad])
        {
            mode.setMode(false);
            modes.packStart(mode, false, false, 0);
        }
        deg.setTooltipText("Use degrees for angles");
        rad.setTooltipText("Use radians for angles");
        deg.addOnToggled((button) {
            model.mode = button.getActive() ? Angle.deg : Angle.rad;
            focusExpression();
        });
        heading.packEnd(modes, false, false, 0);
        panel.packStart(heading, false, true, 0);

        input.setName("expression");
        input.setPlaceholderText("Enter an expression");
        input.setTooltipText("Enter to calculate   ·   Escape to clear");
        input.setAlignment(1);
        input.setWidthChars(12);
        input.addOnChanged((_) {
            if (updating) return;
            model.edit(input.getText());
            refresh();
        });
        input.addOnActivate((_) => calculate());
        input.addOnKeyPress(&onInputKey);
        panel.packStart(input, false, true, 0);

        auto result = new Box(GtkOrientation.VERTICAL, 4);
        result.setName("result");
        caption = new Label("");
        caption.setXalign(0);
        answer = new Label("");
        answer.setXalign(1);
        answer.setName("answer");
        result.packStart(caption, false, true, 0);
        result.packStart(answer, false, true, 0);
        panel.packStart(result, false, true, 0);
        panel.packStart(keypad(), true, true, 0);
        return panel;
    }

    private Grid keypad()
    {
        auto grid = new Grid();
        grid.setName("keys");
        grid.setRowSpacing(7);
        grid.setColumnSpacing(7);
        grid.setColumnHomogeneous(true);
        grid.setRowHomogeneous(true);
        foreach (i, key; ["π", "e", "Ans", "(", ")",
                          "7", "8", "9", "÷", "⌫",
                          "4", "5", "6", "×", "C",
                          "1", "2", "3", "−", "^",
                          "0", ".", "!", "+", "="])
        {
            auto button = new Button(key);
            button.addOnClicked((btn) => keyClicked(btn.getLabel()));
            if (i < 5 || i % 5 == 4)
                button.getStyleContext().addClass("utility");
            if ((i >= 5 && i % 5 == 3) || key == "=")
                button.getStyleContext().addClass("operator");
            switch (key)
            {
                case "⌫": button.setTooltipText("Backspace"); break;
                case "C": button.setTooltipText("Clear expression"); break;
                case "^": button.setTooltipText("Raise to a power"); break;
                case "!": button.setTooltipText("Factorial"); break;
                case "=": button.setName("equals"); break;
                case "Ans": button.setTooltipText("Last successful answer"); break;
                default: break;
            }
            grid.attach(button, cast(int) i % 5, cast(int) i / 5, 1, 1);
        }
        return grid;
    }

    private void keyClicked(string key)
    {
        switch (key)
        {
            case "=": calculate(); break;
            case "C": clearInput(); break;
            case "⌫":
                int first, last;
                if (input.getSelectionBounds(first, last)) input.deleteText(first, last);
                else if (input.getPosition() > 0)
                    input.deleteText(input.getPosition() - 1, input.getPosition());
                focusExpression();
                break;
            default: insert(key);
        }
    }

    private bool onInputKey(GdkEventKey* key, Widget widget)
    {
        if (key.state & (GdkModifierType.CONTROL_MASK | GdkModifierType.MOD1_MASK))
            return false;
        dchar c = Keymap.keyvalToUnicode(key.keyval);
        if (c == '=')
        {
            calculate();
            return true;
        }
        if (model.committed && c < 128)
        {
            string text = [cast(char) c].idup;
            if (continues(text) || c.isAlphaNum || c == '.' || c == '(')
            {
                insert(text);
                return true;
            }
        }
        return false;
    }

    private void insert(string text, bool wrap = false)
    {
        int first, last;
        if (!input.getSelectionBounds(first, last))
            first = last = input.getPosition();
        int cursor = model.insert(first, last, text, wrap);
        updating = true;
        scope(exit) updating = false;
        input.setText(model.expression);
        focusExpression();
        input.setPosition(cursor);
        refresh();
    }

    private void calculate()
    {
        model.calculate();
        refresh();
        focusExpression();
    }

    private void refresh()
    {
        bool failed = model.error.length != 0;
        caption.setName(failed ? "error" : "caption");
        caption.setText(failed ? model.error : model.committed ? "Result" : "Last answer");
        answer.setText(failed ? "—" : model.display);
    }

    private void clearInput()
    {
        input.setText("");
        model.edit("");
        refresh();
        focusExpression();
    }

    private void copyAnswer()
    {
        Clipboard.getDefault(Display.getDefault()).setText(model.display, -1);
    }
}
