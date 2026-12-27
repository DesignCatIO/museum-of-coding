module app;

import gtk.Main;
import workbench;

// Root the GtkD wrapper and callback delegates throughout the main loop.
private Workbench window;

void main(string[] args)
{
    Main.init(args);
    window = new Workbench();
    window.showAll();
    window.focusExpression();
    Main.run();
}
