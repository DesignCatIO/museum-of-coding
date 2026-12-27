module palette;

import session;
import gobject.c.types : GType;
import gtk.Box;
import gtk.Button;
import gtk.CellRendererText;
import gtk.Entry;
import gtk.ListStore;
import gtk.Label;
import gtk.ScrolledWindow;
import gtk.SearchEntry;
import gtk.TreeIter;
import gtk.TreePath;
import gtk.TreeView;
import gtk.TreeViewColumn;
import gtk.Widget;
import gdk.Keysyms;
import gdk.c.types : GdkEventKey;

class Palette : Box
{
    private SearchEntry search;
    private TreeView tree;
    private ListStore store;
    private Button insert;
    private void delegate(string) apply;

    this(void delegate(string) apply)
    {
        super(GtkOrientation.VERTICAL, 10);
        this.apply = apply;
        setBorderWidth(14);
        setSizeRequest(268, -1);
        auto title = new Label("Function palette");
        title.setXalign(0);
        title.setName("heading");
        packStart(title, false, true, 0);

        search = new SearchEntry();
        search.setPlaceholderText("Filter functions   Ctrl+F");
        search.addOnChanged((_) => refill());
        search.addOnActivate((Entry _) => activateSelection());
        search.addOnKeyPress((GdkEventKey* key, Widget _) {
            if (key.keyval != GdkKeysyms.GDK_Down) return false;
            tree.grabFocus();
            return true;
        });
        packStart(search, false, true, 0);

        store = new ListStore([GType.STRING, GType.STRING, GType.STRING]);
        tree = new TreeView(store);
        tree.setEnableSearch(false);
        tree.setHeadersClickable(false);
        auto name = new CellRendererText();
        name.setPadding(8, 4);
        auto column = new TreeViewColumn("Function", name, "text", 0);
        column.setExpand(true);
        tree.appendColumn(column);
        auto syntax = new CellRendererText();
        syntax.setProperty("family", "monospace");
        syntax.setPadding(8, 4);
        tree.appendColumn(new TreeViewColumn("Syntax", syntax, "text", 1));
        tree.addOnRowActivated((path, column, view) => activateSelection());
        auto scroll = new ScrolledWindow(tree);
        scroll.setShadowType(GtkShadowType.IN);
        packStart(scroll, true, true, 0);

        insert = new Button("_Insert function");
        insert.setTooltipText("Wrap the selection or insert a function at the cursor");
        insert.addOnClicked((_) => activateSelection());
        packStart(insert, false, true, 0);
        refill();
    }

    void focusFilter()
    {
        search.grabFocus();
        search.selectRegion(0, -1);
    }

    bool clearFilter()
    {
        if (!search.getText().length) return false;
        search.setText("");
        return true;
    }

    private void refill()
    {
        store.clear();
        bool found;
        foreach (fn; functions)
        {
            if (!fn.matches(search.getText())) continue;
            TreeIter iter;
            store.append(iter);
            store.set(iter, [0, 1, 2], [fn.title, fn.name ~ "(x)", fn.name]);
            found = true;
        }
        if (found) tree.setCursor(new TreePath("0"), null, false);
        insert.setLabel(found ? "_Insert function" : "No matching functions");
        insert.setSensitive(found);
    }

    private void activateSelection()
    {
        auto iter = tree.getSelection().getSelected();
        if (iter !is null) apply(store.getValueString(iter, 2));
    }
}
