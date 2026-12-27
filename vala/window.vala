private class Preferences : Object {
    private string directory = Path.build_filename (Environment.get_user_config_dir (), "caliper-vala");
    private KeyFile file = new KeyFile ();
    public bool advanced { get; set; default = true; }
    public bool degrees { get; set; default = true; }

    public Preferences () {
        try {
            file.load_from_file (Path.build_filename (directory, "settings.ini"), KeyFileFlags.NONE);
            advanced = file.get_boolean ("Calculator", "advanced");
            degrees = file.get_boolean ("Calculator", "degrees");
        } catch (FileError.NOENT error) {
            // First launch uses the defaults.
        } catch (Error error) {
            warning ("Cannot load preferences: %s", error.message);
        }
    }

    public void save () {
        file.set_boolean ("Calculator", "advanced", advanced);
        file.set_boolean ("Calculator", "degrees", degrees);
        try {
            DirUtils.create_with_parents (directory, 0700);
            file.save_to_file (Path.build_filename (directory, "settings.ini"));
        } catch (Error error) {
            warning ("Cannot save preferences: %s", error.message);
        }
    }
}

public class CalculatorWindow : Gtk.ApplicationWindow {
    private Calculator calc = new Calculator ();
    private Preferences prefs = new Preferences ();
    private Gtk.Entry entry = new Gtk.Entry ();
    private Gtk.Label result = new Gtk.Label ("0");
    private Gtk.Button copy = new Gtk.Button.from_icon_name ("edit-copy-symbolic");
    private Gtk.Button angle = new Gtk.Button ();
    private Gtk.Stack panels = new Gtk.Stack ();
    private Gtk.Label toast = new Gtk.Label ("Result copied");
    private uint toast_id;

    public CalculatorWindow (Gtk.Application app) {
        Object (application: app, title: "Caliper", default_width: 456);
        var css = new Gtk.CssProvider ();
        css.load_from_string (STYLE);
        Gtk.StyleContext.add_provider_for_display (get_display (), css,
                                                  Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
        add_css_class ("caliper");
        calc.degrees = prefs.degrees;

        var body = new Gtk.Box (Gtk.Orientation.VERTICAL, 14);
        body.add_css_class ("body");
        body.append (display_area ());
        panels.vhomogeneous = false;
        panels.vexpand = true;
        panels.add_titled (keypad (false), "basic", "Basic");
        panels.add_titled (keypad (true), "advanced", "Advanced");
        panels.visible_child_name = prefs.advanced ? "advanced" : "basic";
        panels.notify["visible-child-name"].connect (() => {
            prefs.advanced = panels.visible_child_name == "advanced";
            entry.grab_focus_without_selecting ();
        });
        body.append (panels);
        set_titlebar (header ());
        set_child (body);
        entry.grab_focus ();
        close_request.connect (() => {
            dismiss_toast ();
            prefs.save ();
            return false;
        });
        unmap.connect (dismiss_toast);
    }

    private Gtk.HeaderBar header () {
        var bar = new Gtk.HeaderBar ();
        var switcher = new Gtk.StackSwitcher ();
        switcher.stack = panels;
        switcher.tooltip_text = "Switch keypad (Ctrl+M)";
        bar.title_widget = switcher;

        angle.label = calc.degrees ? "DEG" : "RAD";
        angle.add_css_class ("angle");
        angle.tooltip_text = "Switch between degrees and radians (Ctrl+D)";
        angle.action_name = "app.angle";
        bar.pack_start (angle);

        var menu = new Menu ();
        menu.append ("Copy Result", "app.copy");
        menu.append ("Clear Expression", "app.clear");
        menu.append ("Switch Angle Unit", "app.angle");
        menu.append ("Switch Keypad", "app.panel");
        menu.append ("Quit", "app.quit");
        var menu_button = new Gtk.MenuButton ();
        menu_button.icon_name = "open-menu-symbolic";
        menu_button.menu_model = menu;
        menu_button.tooltip_text = "Main menu";
        bar.pack_end (menu_button);
        return bar;
    }

    private Gtk.Widget display_area () {
        var display = new Gtk.Box (Gtk.Orientation.VERTICAL, 4);
        display.add_css_class ("readout");
        entry.placeholder_text = "Enter an expression";
        entry.xalign = 1;
        entry.hexpand = true;
        entry.width_chars = 10;
        entry.activate.connect (evaluate);
        entry.changed.connect (edited);
        // Listen on the GtkText delegate to include typing, IMEs and paste.
        entry.get_delegate ().insert_text.connect (prepare_insertion);
        display.append (entry);

        var line = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 6);
        copy.valign = Gtk.Align.CENTER;
        copy.tooltip_text = "Copy result (Ctrl+Shift+C)";
        copy.action_name = "app.copy";
        line.append (copy);
        result.selectable = true;
        result.wrap = true;
        result.justify = Gtk.Justification.RIGHT;
        result.xalign = 1;
        result.hexpand = true;
        result.add_css_class ("result");
        line.append (result);
        display.append (line);

        var overlay = new Gtk.Overlay ();
        overlay.child = display;
        toast.add_css_class ("toast");
        toast.halign = Gtk.Align.START;
        toast.valign = Gtk.Align.START;
        toast.visible = false;
        toast.can_target = false;
        overlay.add_overlay (toast);
        enable_copy (false);
        return overlay;
    }

    private void prepare_insertion (string text, int bytes, ref int position) {
        string? prefix = calc.prefix_for (text, position == entry.text.char_count () &&
                                              !entry.get_selection_bounds (null, null));
        if (prefix != null) {
            calc.edit ();
            entry.text = prefix;
            position = prefix.length;
        }
    }

    private void enable_copy (bool enabled) {
        var action = application.lookup_action ("copy") as SimpleAction;
        action.set_enabled (enabled);
    }

    private void edited () {
        calc.edit ();
        enable_copy (false);
        dismiss_toast ();
        result.remove_css_class ("problem");
        result.remove_css_class ("compact");
        result.label = entry.text == "" ? "0" : "…";
    }

    private void evaluate () {
        edited ();
        try {
            string value = calc.evaluate (entry.text);
            if (value.length > 13)
                result.add_css_class ("compact");
            result.label = value;
            enable_copy (true);
            entry.set_position (-1);
        } catch (CalculationError error) {
            result.add_css_class ("problem");
            result.label = error.message;
        }
        entry.grab_focus_without_selecting ();
    }

    public void clear () {
        entry.text = "";
        edited ();
        entry.grab_focus ();
    }

    public void toggle_panel () {
        panels.visible_child_name = prefs.advanced ? "basic" : "advanced";
    }

    public void toggle_angle () {
        calc.degrees = !calc.degrees;
        prefs.degrees = calc.degrees;
        angle.label = calc.degrees ? "DEG" : "RAD";
        edited ();
        entry.grab_focus_without_selecting ();
    }

    private void dismiss_toast () {
        if (toast_id != 0) {
            Source.remove (toast_id);
            toast_id = 0;
        }
        toast.visible = false;
    }

    public void copy_answer () {
        if (!calc.committed)
            return;
        get_clipboard ().set_text (result.label);
        dismiss_toast ();
        toast.visible = true;
        toast_id = Timeout.add (1400, () => {
            toast_id = 0;
            toast.visible = false;
            return Source.REMOVE;
        });
        entry.grab_focus_without_selecting ();
    }

    private void press (owned string token) {
        entry.grab_focus_without_selecting ();
        int start, end;
        bool selected = entry.get_selection_bounds (out start, out end);
        if (token == "=") {
            evaluate ();
            return;
        }
        if (token == "C") {
            clear ();
            return;
        }
        if (token == "backspace") {
            if (selected)
                entry.delete_selection ();
            else if (start > 0)
                entry.delete_text (start - 1, start);
            return;
        }

        if (token.has_suffix ("(")) {
            if (selected)
                token += entry.get_chars (start, end) + ")";
            else if (calc.committed && start == entry.text.char_count ()) {
                token += "Ans)";
                entry.select_region (0, -1);
                start = 0;
            } else if (token == "-(" && entry.text != "") {
                token += entry.text + ")";
                entry.select_region (0, -1);
                start = 0;
            }
        } else if (selected && token == "!") {
            token = "(" + entry.get_chars (start, end) + ")!";
        }
        entry.delete_selection ();
        entry.insert_text (token, -1, ref start);
        entry.set_position (start);
    }

    private Gtk.Button key (string label, string token, string style, string? hint = null) {
        var button = new Gtk.Button ();
        if (token == "backspace")
            button.icon_name = "edit-clear-symbolic";
        else
            button.label = label;
        button.add_css_class ("key");
        button.add_css_class (style);
        button.tooltip_text = hint;
        button.focus_on_click = false;
        button.clicked.connect (() => press (token));
        return button;
    }

    private Gtk.Grid keypad (bool advanced) {
        var grid = new Gtk.Grid ();
        grid.column_homogeneous = true;
        grid.row_homogeneous = true;
        grid.column_spacing = 8;
        grid.row_spacing = 8;
        if (advanced) {
            string[] symbols = { "sin", "cos", "tan", "π", "e",
                                 "asin", "acos", "atan", "ln", "log",
                                 "x!", "1/x", "eˣ", "EE", "±" };
            string[] tokens = { "sin(", "cos(", "tan(", "π", "e",
                                "asin(", "acos(", "atan(", "ln(", "log(",
                                "!", "inv(", "exp(", "E", "-(" };
            string[] hints = { "Sine", "Cosine", "Tangent", "Pi", "Euler’s number",
                               "Inverse sine", "Inverse cosine", "Inverse tangent",
                               "Natural logarithm", "Base-10 logarithm", "Factorial",
                               "Reciprocal", "Exponential", "Scientific notation, as in 2E3",
                               "Negate the selection or expression" };
            for (int i = 0; i < symbols.length; i++)
                grid.attach (key (symbols[i], tokens[i], "science", hints[i]), i % 5, i / 5);
        }
        int row = advanced ? 3 : 0;
        grid.attach (key ("(", "(", "operator"), 0, row);
        grid.attach (key (")", ")", "operator"), 1, row);
        grid.attach (key ("xʸ", "^", "operator", "Raise to a power"), 2, row);
        grid.attach (key ("C", "C", "correct", "Clear (Esc)"), 3, row);
        grid.attach (key ("", "backspace", "correct", "Backspace"), 4, row);
        string[] digits = { "7", "8", "9", "4", "5", "6", "1", "2", "3", "0", ".", "Ans" };
        for (int i = 0; i < digits.length; i++)
            grid.attach (key (digits[i], digits[i], i == 11 ? "answer" : "number"),
                         i % 3, row + 1 + i / 3);
        string[] operations = { "÷", "×", "−", "+" };
        for (int i = 0; i < operations.length; i++)
            grid.attach (key (operations[i], operations[i], "operator"), 3, row + i + 1);
        grid.attach (key ("√x", "sqrt(", "operator", "Square root"), 4, row + 1);
        grid.attach (key ("x²", "sqr(", "operator", "Square"), 4, row + 2);
        grid.attach (key ("=", "=", "evaluate", "Calculate (Enter)"), 4, row + 3, 1, 2);
        return grid;
    }

    private const string STYLE = """
        .caliper .body { background: #eeedf4; color: #25233a; }
        .body { padding: 14px; }
        .angle { font-weight: 700; color: #443078; background: #d0c5f7; }
        .angle:hover { background: #c0b0ed; }
        .readout { background: #28223f; border-radius: 15px; padding: 13px; }
        .readout entry {
            background: #342e4b; color: #f6f3ff; caret-color: #b1f2df;
            border: 1px solid transparent; box-shadow: none; outline: none;
            font-size: 19px; padding: 2px 8px; border-radius: 8px;
        }
        .readout entry:focus-within { border-color: #a79bd7; }
        .readout entry placeholder { color: #d6cfe7; }
        .readout button { background: transparent; box-shadow: none; border: 0; color: #b3f5e2; }
        .readout button:hover { background: #514966; }
        .readout button:disabled { color: #9691a9; }
        .result { color: #adf5df; font-size: 42px; font-weight: 600; padding-right: 7px; min-height: 58px; }
        .result.compact { font-size: 28px; }
        .result.problem { color: #ffc6bd; font-size: 15px; }
        .toast { background: #bbf1df; color: #17362f; border-radius: 8px; padding: 8px 14px; margin: 16px; }
        button.key {
            min-width: 60px; min-height: 46px; padding: 1px;
            background: white; border: none; border-radius: 11px;
            box-shadow: 0 1px 2px alpha(#221c42, .16);
            text-shadow: none; color: #28223f; font-weight: 600; font-size: 21px;
        }
        button.science { font-size: 16px; color: #473f69; background: #dfdbec; }
        button.answer { font-size: 17px; color: #534386; }
        button.operator { color: #443078; background: #d0c5f7; }
        button.correct { background: #f8d9d6; color: #933e37; }
        button.evaluate { background: #206e62; color: white; font-size: 28px; }
        button.key:hover { filter: brightness(0.95); }
        button.key:active { filter: brightness(0.85); }
        button.key:focus-visible { outline: 2px solid #7c56d1; outline-offset: 1px; }
    """;
}
