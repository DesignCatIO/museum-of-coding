private class Caliper : Gtk.Application {
    public Caliper () {
        Object (application_id: "org.museumofcoding.Caliper",
                flags: ApplicationFlags.NON_UNIQUE);
    }

    private void register_command (string name, string[] keys) {
        var command = new SimpleAction (name, null);
        command.activate.connect (() => {
            var win = active_window as CalculatorWindow;
            if (win == null)
                return;
            switch (name) {
                case "clear": win.clear (); break;
                case "copy": win.copy_answer (); break;
                case "angle": win.toggle_angle (); break;
                case "panel": win.toggle_panel (); break;
                case "quit": win.close (); break;
            }
        });
        add_action (command);
        set_accels_for_action ("app." + name, keys);
    }

    protected override void startup () {
        base.startup ();
        register_command ("clear", { "Escape", "<Control>l" });
        register_command ("copy", { "<Control><Shift>c" });
        register_command ("angle", { "<Control>d" });
        register_command ("panel", { "<Control>m" });
        register_command ("quit", { "<Control>q" });
    }

    protected override void activate () {
        var win = active_window ?? new CalculatorWindow (this);
        win.present ();
    }
}

int main (string[] args) {
    return new Caliper ().run (args);
}
