#include "calc.h"

#include <gtk/gtk.h>
#include <locale.h>
#include <string.h>

enum { HISTORY_SIZE = 5 };

typedef struct {
    char expression[INPUT_LIMIT + 1];
    char result[DISPLAY_SIZE];
    bool radians;
} Record;

/* The window owns this allocation. Its widget pointers borrow children of
 * that window. Only history copies text out of the entry for later use. */
typedef struct {
    Calculator calc;
    GtkEntry *entry;
    GtkLabel *result, *mark;
    GtkToggleButton *rad;
    GtkRevealer *drawer;
    GtkImage *arrow;
    GtkPopover *popover;
    GtkBox *history;
    Record records[HISTORY_SIZE];
    int count;
    bool input_rejected;
} Instrument;

static void focus_entry(Instrument *ui)
{
    gtk_entry_grab_focus_without_selecting(ui->entry);
}

static void display(Instrument *ui, const char *text, const char *mark, bool error)
{
    GtkWidget *label = GTK_WIDGET(ui->result);
    gtk_label_set_text(ui->result, text);
    gtk_label_set_text(ui->mark, mark);
    if (error)
        gtk_widget_add_css_class(label, "error");
    else
        gtk_widget_remove_css_class(label, "error");
    if (strlen(text) > 12)
        gtk_widget_add_css_class(label, "compact");
    else
        gtk_widget_remove_css_class(label, "compact");
}

static void preview(Instrument *ui)
{
    const char *text = gtk_editable_get_text(GTK_EDITABLE(ui->entry));
    ui->input_rejected = false;
    ui->calc.committed = false;
    Calculator scratch = ui->calc;
    if (!*text)
        display(ui, "0", "", false);
    else if (calculate(&scratch, text))
        display(ui, "…", "", false);
    else {
        char output[DISPLAY_SIZE];
        format_result(scratch.answer, output);
        display(ui, output, "≈", false);
    }
}

static void recall(GtkButton *button, Instrument *ui)
{
    Record *record = g_object_get_data(G_OBJECT(button), "record");
    gtk_popover_popdown(ui->popover);
    ui->calc.committed = false;
    gtk_toggle_button_set_active(ui->rad, record->radians);
    GtkEditable *entry = GTK_EDITABLE(ui->entry);
    gtk_editable_set_text(entry, record->expression);
    focus_entry(ui);
    gtk_editable_set_position(entry, -1);
    preview(ui);
}

static void populate_history(Instrument *ui)
{
    GtkWidget *child;
    while ((child = gtk_widget_get_first_child(GTK_WIDGET(ui->history))))
        gtk_box_remove(ui->history, child);
    if (!ui->count)
        gtk_box_append(ui->history, gtk_label_new("No calculations yet"));
    for (int i = 0; i < ui->count; i++) {
        Record *record = &ui->records[i];
        GtkWidget *button = gtk_button_new();
        GtkWidget *row = gtk_box_new(GTK_ORIENTATION_VERTICAL, 2);
        GtkWidget *expr = gtk_label_new(record->expression);
        gtk_label_set_ellipsize(GTK_LABEL(expr), PANGO_ELLIPSIZE_MIDDLE);
        gtk_label_set_max_width_chars(GTK_LABEL(expr), 26);
        gtk_label_set_xalign(GTK_LABEL(expr), 1);
        gtk_widget_add_css_class(expr, "dim-label");
        gtk_box_append(GTK_BOX(row), expr);
        char summary[64];
        g_snprintf(summary, sizeof(summary), "%s    =   %s",
                   record->radians ? "RAD" : "DEG", record->result);
        GtkWidget *answer = gtk_label_new(summary);
        gtk_label_set_xalign(GTK_LABEL(answer), 1);
        gtk_widget_add_css_class(answer, "heading");
        gtk_box_append(GTK_BOX(row), answer);
        gtk_button_set_child(GTK_BUTTON(button), row);
        gtk_widget_add_css_class(button, "flat");
        g_object_set_data(G_OBJECT(button), "record", record);
        g_signal_connect(button, "clicked", G_CALLBACK(recall), ui);
        gtk_box_append(ui->history, button);
    }
}

static void evaluate(Instrument *ui)
{
    if (ui->calc.committed || ui->input_rejected)
        return;
    GtkEditable *entry = GTK_EDITABLE(ui->entry);
    const char *text = gtk_editable_get_text(entry);
    const char *error = calculate(&ui->calc, text);
    if (error) {
        display(ui, error, "!", true);
        return;
    }
    if (ui->count < HISTORY_SIZE)
        ui->count++;
    memmove(ui->records + 1, ui->records, (ui->count - 1) * sizeof(Record));
    Record *record = ui->records;
    g_strlcpy(record->expression, text, sizeof(record->expression));
    record->radians = ui->calc.radians;
    format_result(ui->calc.answer, record->result);
    display(ui, record->result, "=", false);
    gtk_editable_set_position(entry, -1);
    populate_history(ui);
}

/* GtkEntry delegates actual insertions to GtkText. Intercept this one signal
 * for keys, paste and keypad input so the same transition only runs once. */
static void inserting(GtkEditable *entry, const char *text, int length,
                      int *position, Instrument *ui)
{
    const char *previous = gtk_editable_get_text(entry);
    Start how = start_input(&ui->calc, text, *position == g_utf8_strlen(previous, -1));
    size_t prefix = how == INSERT ? strlen(previous) : how == CONTINUE ? 3 : 0;
    size_t added = length < 0 ? strlen(text) : (size_t)length;
    if (prefix + added > INPUT_LIMIT) {
        g_signal_stop_emission_by_name(entry, "insert-text");
        ui->input_rejected = true;
        display(ui, "Expression too long", "!", true);
        return;
    }
    if (how != INSERT) {
        ui->calc.committed = false;
        gtk_editable_delete_text(entry, 0, -1);
        *position = 0;
        if (how == CONTINUE)
            gtk_editable_insert_text(entry, "Ans", 3, position);
    }
}

static void erase_one(Instrument *ui)
{
    GtkEditable *entry = GTK_EDITABLE(ui->entry);
    if (gtk_editable_get_selection_bounds(entry, NULL, NULL))
        gtk_editable_delete_selection(entry);
    else {
        int pos = gtk_editable_get_position(entry);
        if (pos > 0)
            gtk_editable_delete_text(entry, pos - 1, pos);
    }
    focus_entry(ui);
}

static void clear(Instrument *ui)
{
    gtk_editable_set_text(GTK_EDITABLE(ui->entry), "");
    preview(ui);
    focus_entry(ui);
}

static void key_clicked(GtkButton *button, Instrument *ui)
{
    const char *token = g_object_get_data(G_OBJECT(button), "token");
    GtkEditable *entry = GTK_EDITABLE(ui->entry);
    focus_entry(ui);
    if (!strcmp(token, "="))
        evaluate(ui);
    else if (!strcmp(token, "C"))
        clear(ui);
    else {
        gtk_editable_delete_selection(entry);
        int pos = gtk_editable_get_position(entry);
        gtk_editable_insert_text(entry, token, -1, &pos);
        gtk_editable_set_position(entry, pos);
    }
}

static gboolean key_pressed(GtkEventControllerKey *controller, guint key,
                            guint code, GdkModifierType state, Instrument *ui)
{
    (void)code;
    (void)controller;
    if (gtk_widget_get_visible(GTK_WIDGET(ui->popover)))
        return FALSE;
    if (state == GDK_CONTROL_MASK && key == GDK_KEY_w) {
        gtk_window_close(GTK_WINDOW(gtk_widget_get_root(GTK_WIDGET(ui->entry))));
        return TRUE;
    }
    if (state & (GDK_ALT_MASK | GDK_CONTROL_MASK | GDK_SUPER_MASK))
        return FALSE;
    if (key == GDK_KEY_Escape) {
        clear(ui);
        return TRUE;
    }
    if (key == GDK_KEY_equal || key == GDK_KEY_KP_Equal) {
        focus_entry(ui);
        evaluate(ui);
        return TRUE;
    }
    /* Ordinary entry input, shortcuts, selection and undo stay with GTK.
     * The input interceptor handles text but excludes Backspace. */
    GtkWidget *entry = GTK_WIDGET(ui->entry);
    GtkWidget *focus = gtk_root_get_focus(gtk_widget_get_root(entry));
    if (focus && !gtk_widget_is_ancestor(focus, entry) && focus != entry &&
        key == GDK_KEY_BackSpace) {
        focus_entry(ui);
        erase_one(ui);
        return TRUE;
    }
    return FALSE;
}

static void angle_changed(GtkToggleButton *button, Instrument *ui)
{
    ui->calc.radians = gtk_toggle_button_get_active(button);
    if (!ui->calc.committed && !ui->input_rejected)
        preview(ui);
}

static void toggle_drawer(GtkToggleButton *button, Instrument *ui)
{
    gboolean show = gtk_toggle_button_get_active(button);
    gtk_revealer_set_reveal_child(ui->drawer, show);
    gtk_image_set_from_icon_name(ui->arrow, show ? "pan-up-symbolic" : "pan-down-symbolic");
    focus_entry(ui);
}

typedef struct {
    const char *label;
    const char *token;
    const char *hint;
    const char *style;
} Key;

static const Key scientific[] = {
    {"sin", "sin(", "Sine", NULL}, {"cos", "cos(", "Cosine", NULL},
    {"tan", "tan(", "Tangent", NULL}, {"π", "π", "Pi", NULL},
    {"asin", "asin(", "Inverse sine", NULL}, {"acos", "acos(", "Inverse cosine", NULL},
    {"atan", "atan(", "Inverse tangent", NULL}, {"e", "e", "Euler’s number", NULL},
    {"ln", "ln(", "Natural logarithm", NULL}, {"log₁₀", "log10(", "Base-10 logarithm", NULL},
    {"eˣ", "exp(", "Exponential", NULL}, {"xʸ", "^", "Power", NULL},
    {"x²", "^2", "Square (^2)", NULL}, {"√x", "sqrt(", "Square root", NULL},
    {"1/x", "inv(", "Reciprocal", NULL}, {"x!", "!", "Factorial", NULL},
};

static const Key basic[] = {
    {"C", "C", "Clear expression (Esc)", "clear"},
    {"(", "(", NULL, "operator"}, {")", ")", NULL, "operator"},
    {"÷", "÷", "Divide (/)", "operator"},
    {.label = "7"}, {.label = "8"}, {.label = "9"}, {"×", "×", "Multiply (*)", "operator"},
    {.label = "4"}, {.label = "5"}, {.label = "6"}, {"−", "−", "Subtract (-)", "operator"},
    {.label = "1"}, {.label = "2"}, {.label = "3"}, {"+", "+", "Add", "operator"},
    {.label = "0"}, {.label = "."}, {"Ans", "Ans", "Last answer", "answer"},
    {"=", "=", "Calculate (Enter)", "suggested-action"}
};

static GtkWidget *keypad(Instrument *ui, const Key *keys, int count)
{
    GtkGrid *grid = GTK_GRID(gtk_grid_new());
    gtk_grid_set_column_homogeneous(grid, TRUE);
    gtk_grid_set_row_homogeneous(grid, TRUE);
    gtk_grid_set_column_spacing(grid, 6);
    gtk_grid_set_row_spacing(grid, 6);
    for (int i = 0; i < count; i++) {
        const Key *key = keys + i;
        GtkWidget *button = gtk_button_new_with_label(key->label);
        gtk_widget_set_focus_on_click(button, FALSE);
        gtk_widget_set_hexpand(button, TRUE);
        if (key->hint)
            gtk_widget_set_tooltip_text(button, key->hint);
        if (key->style)
            gtk_widget_add_css_class(button, key->style);
        g_object_set_data(G_OBJECT(button), "token",
                          (gpointer)(key->token ? key->token : key->label));
        g_signal_connect(button, "clicked", G_CALLBACK(key_clicked), ui);
        gtk_grid_attach(grid, button, i % 4, i / 4, 1, 1);
    }
    return GTK_WIDGET(grid);
}

static GtkWidget *toolbar(Instrument *ui)
{
    GtkWidget *bar = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
    GtkWidget *angles = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
    gtk_widget_add_css_class(angles, "linked");
    GtkWidget *deg = gtk_toggle_button_new_with_label("DEG");
    GtkWidget *rad = gtk_toggle_button_new_with_label("RAD");
    ui->rad = GTK_TOGGLE_BUTTON(rad);
    gtk_toggle_button_set_group(ui->rad, GTK_TOGGLE_BUTTON(deg));
    gtk_toggle_button_set_active(GTK_TOGGLE_BUTTON(deg), TRUE);
    gtk_widget_set_focus_on_click(deg, FALSE);
    gtk_widget_set_focus_on_click(rad, FALSE);
    gtk_widget_set_tooltip_text(deg, "Degrees");
    gtk_widget_set_tooltip_text(rad, "Radians");
    g_signal_connect(rad, "toggled", G_CALLBACK(angle_changed), ui);
    gtk_box_append(GTK_BOX(angles), deg);
    gtk_box_append(GTK_BOX(angles), rad);
    gtk_box_append(GTK_BOX(bar), angles);

    GtkWidget *toggle = gtk_toggle_button_new();
    GtkWidget *label = gtk_label_new_with_mnemonic("_Scientific");
    gtk_label_set_mnemonic_widget(GTK_LABEL(label), toggle);
    GtkWidget *content = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 7);
    ui->arrow = GTK_IMAGE(gtk_image_new_from_icon_name("pan-down-symbolic"));
    gtk_box_append(GTK_BOX(content), label);
    gtk_box_append(GTK_BOX(content), GTK_WIDGET(ui->arrow));
    gtk_button_set_child(GTK_BUTTON(toggle), content);
    gtk_widget_set_focus_on_click(toggle, FALSE);
    gtk_widget_set_hexpand(toggle, TRUE);
    gtk_widget_set_halign(toggle, GTK_ALIGN_END);
    gtk_widget_add_css_class(toggle, "flat");
    gtk_widget_set_tooltip_text(toggle, "Scientific functions (Alt+S)");
    g_signal_connect(toggle, "toggled", G_CALLBACK(toggle_drawer), ui);
    gtk_box_append(GTK_BOX(bar), toggle);
    return bar;
}

static GtkWidget *header(Instrument *ui)
{
    GtkWidget *bar = gtk_header_bar_new();
    GtkWidget *recent = gtk_menu_button_new();
    gtk_menu_button_set_icon_name(GTK_MENU_BUTTON(recent), "document-open-recent-symbolic");
    gtk_widget_set_tooltip_text(recent, "Calculation history");
    ui->popover = GTK_POPOVER(gtk_popover_new());
    ui->history = GTK_BOX(gtk_box_new(GTK_ORIENTATION_VERTICAL, 3));
    gtk_widget_set_size_request(GTK_WIDGET(ui->history), 218, -1);
    gtk_popover_set_child(ui->popover, GTK_WIDGET(ui->history));
    gtk_menu_button_set_popover(GTK_MENU_BUTTON(recent), GTK_WIDGET(ui->popover));
    gtk_header_bar_pack_start(GTK_HEADER_BAR(bar), recent);
    populate_history(ui);
    return bar;
}

static GtkWidget *readout(Instrument *ui)
{
    GtkWidget *panel = gtk_box_new(GTK_ORIENTATION_VERTICAL, 2);
    gtk_widget_add_css_class(panel, "readout");
    ui->entry = GTK_ENTRY(gtk_entry_new());
    GtkEditable *editable = GTK_EDITABLE(ui->entry);
    gtk_editable_set_alignment(editable, 1);
    gtk_entry_set_placeholder_text(ui->entry, "Enter expression");
    gtk_entry_set_icon_from_icon_name(ui->entry, GTK_ENTRY_ICON_SECONDARY,
                                      "edit-clear-symbolic");
    gtk_entry_set_icon_tooltip_text(ui->entry, GTK_ENTRY_ICON_SECONDARY, "Backspace");
    g_signal_connect_swapped(ui->entry, "icon-press", G_CALLBACK(erase_one), ui);
    g_signal_connect_swapped(ui->entry, "activate", G_CALLBACK(evaluate), ui);
    g_signal_connect_swapped(ui->entry, "changed", G_CALLBACK(preview), ui);
    g_signal_connect(gtk_editable_get_delegate(editable), "insert-text",
                     G_CALLBACK(inserting), ui);
    gtk_box_append(GTK_BOX(panel), GTK_WIDGET(ui->entry));
    GtkWidget *line = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 6);
    ui->mark = GTK_LABEL(gtk_label_new(""));
    gtk_widget_add_css_class(GTK_WIDGET(ui->mark), "mark");
    ui->result = GTK_LABEL(gtk_label_new("0"));
    gtk_label_set_selectable(ui->result, TRUE);
    gtk_label_set_xalign(ui->result, 1);
    gtk_widget_set_hexpand(GTK_WIDGET(ui->result), TRUE);
    gtk_widget_add_css_class(GTK_WIDGET(ui->result), "value");
    gtk_box_append(GTK_BOX(line), GTK_WIDGET(ui->mark));
    gtk_box_append(GTK_BOX(line), GTK_WIDGET(ui->result));
    gtk_box_append(GTK_BOX(panel), line);
    return panel;
}

static const char style[] =
    ".instrument { padding: 14px; }"
    ".readout { padding: 0 0 8px; }"
    ".readout entry { font-size: 1.25em; color: alpha(currentColor,.76); }"
    ".readout .value { font-size: 2.65em; font-weight: 600; min-height: 60px; }"
    ".readout .mark { font-size: 1.7em; color: @theme_selected_bg_color; }"
    ".readout .compact { font-size: 1.9em; }"
    ".readout .error { font-size: 1.1em; }"
    ".basic button, .science button { border-radius: 9px; padding: 4px 8px; }"
    ".basic button { font-size: 1.45em; min-height: 42px; }"
    ".basic button.answer { font-size: 1.12em; }"
    ".basic .operator { background-image: none; background-color: alpha(@theme_selected_bg_color,.14); }"
    ".basic .clear { background-image: none; background-color: alpha(@error_color,.14); }"
    ".science button { font-size: 1.08em; min-height: 27px; background-image: none;"
    "                  background-color: alpha(currentColor,.055); }"
    ".science button:hover, .basic .operator:hover, .basic .clear:hover { filter: brightness(1.1); }"
    ".science button:active, .basic .operator:active, .basic .clear:active { filter: brightness(.9); }";

static void activate(GtkApplication *app, gpointer data)
{
    (void)data;
    setlocale(LC_NUMERIC, "C");
    GtkWindow *window = GTK_WINDOW(gtk_application_window_new(app));
    Instrument *ui = g_new0(Instrument, 1);
    g_object_set_data_full(G_OBJECT(window), "instrument", ui, g_free);
    gtk_window_set_title(window, "Tangent");
    gtk_window_set_resizable(window, FALSE);
    gtk_window_set_titlebar(window, header(ui));

    GtkCssProvider *css = gtk_css_provider_new();
    gtk_css_provider_load_from_string(css, style);
    gtk_style_context_add_provider_for_display(gtk_widget_get_display(GTK_WIDGET(window)),
            GTK_STYLE_PROVIDER(css), GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
    g_object_unref(css);

    GtkWidget *body = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
    gtk_widget_add_css_class(body, "instrument");
    gtk_widget_set_size_request(body, 364, -1);
    gtk_box_append(GTK_BOX(body), readout(ui));
    GtkWidget *bar = toolbar(ui);
    gtk_widget_set_margin_bottom(bar, 12);
    gtk_box_append(GTK_BOX(body), bar);
    ui->drawer = GTK_REVEALER(gtk_revealer_new());
    GtkWidget *sci = keypad(ui, scientific, G_N_ELEMENTS(scientific));
    gtk_widget_add_css_class(sci, "science");
    gtk_widget_set_margin_bottom(sci, 12);
    gtk_revealer_set_child(ui->drawer, sci);
    gtk_revealer_set_transition_type(ui->drawer, GTK_REVEALER_TRANSITION_TYPE_SLIDE_DOWN);
    gtk_box_append(GTK_BOX(body), GTK_WIDGET(ui->drawer));
    GtkWidget *main_keys = keypad(ui, basic, G_N_ELEMENTS(basic));
    gtk_widget_add_css_class(main_keys, "basic");
    gtk_box_append(GTK_BOX(body), main_keys);
    gtk_window_set_child(window, body);

    GtkEventController *keys = gtk_event_controller_key_new();
    gtk_event_controller_set_propagation_phase(keys, GTK_PHASE_CAPTURE);
    g_signal_connect(keys, "key-pressed", G_CALLBACK(key_pressed), ui);
    gtk_widget_add_controller(GTK_WIDGET(window), keys);
    gtk_editable_set_input_interceptor(GTK_EDITABLE(ui->entry), GTK_WIDGET(window));
    gtk_window_present(window);
    focus_entry(ui);
}

int main(int argc, char **argv)
{
    GtkApplication *app = gtk_application_new("org.museumofcoding.Tangent",
                                               G_APPLICATION_NON_UNIQUE);
    g_signal_connect(app, "activate", G_CALLBACK(activate), NULL);
    int status = g_application_run(G_APPLICATION(app), argc, argv);
    g_object_unref(app);
    return status;
}
