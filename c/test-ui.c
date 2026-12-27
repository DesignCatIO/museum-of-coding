/* Test the actual window, including its static signal handlers. */
#define main tangent_main
#include "gui.c"
#undef main

static void insert(GtkEditable *entry, const char *text)
{
    int pos = gtk_editable_get_position(entry);
    gtk_editable_insert_text(entry, text, -1, &pos);
    gtk_editable_set_position(entry, pos);
}

static gboolean exercise(gpointer unused)
{
    (void)unused;
    GtkApplication *app = GTK_APPLICATION(g_application_get_default());
    GtkWindow *window = gtk_application_get_active_window(app);
    g_assert_nonnull(window);
    Instrument *ui = g_object_get_data(G_OBJECT(window), "instrument");
    GtkEditable *entry = GTK_EDITABLE(ui->entry);
    GtkWidget *bar = gtk_widget_get_prev_sibling(GTK_WIDGET(ui->drawer));
    GtkToggleButton *toggle = GTK_TOGGLE_BUTTON(gtk_widget_get_last_child(bar));

    g_assert_cmpstr(gtk_label_get_text(ui->result), ==, "0");
    g_assert_true(gtk_label_get_selectable(ui->result));
    gtk_toggle_button_set_active(ui->rad, TRUE);
    insert(entry, "2*(3+4)");
    gtk_editable_set_position(entry, 5);
    for (int i = 0; i < 7; i++) {
        gboolean shown = i % 2 == 0;
        gtk_toggle_button_set_active(toggle, shown);
        g_assert_cmpint(gtk_revealer_get_reveal_child(ui->drawer), ==, shown);
        g_assert_true(ui->calc.radians);
        g_assert_cmpint(gtk_editable_get_position(entry), ==, 5);
        g_assert_cmpstr(gtk_editable_get_text(entry), ==, "2*(3+4)");
    }
    g_assert_false(ui->calc.has_answer);
    g_signal_emit_by_name(ui->entry, "activate");
    g_assert_true(ui->calc.committed);
    g_assert_cmpstr(gtk_label_get_text(ui->result), ==, "14");
    clear(ui);
    GtkWidget *recent = gtk_widget_get_first_child(GTK_WIDGET(ui->history));
    g_signal_emit_by_name(recent, "clicked");
    g_assert_cmpstr(gtk_editable_get_text(entry), ==, "2*(3+4)");
    gtk_editable_select_region(entry, 5, 6);
    gtk_editable_delete_selection(entry);
    insert(entry, "5");
    g_signal_emit_by_name(ui->entry, "activate");
    g_assert_cmpstr(gtk_label_get_text(ui->result), ==, "16");

    insert(entry, "÷");
    insert(entry, "0");
    g_signal_emit_by_name(ui->entry, "activate");
    g_assert_false(ui->calc.committed);
    g_assert_cmpstr(gtk_editable_get_text(entry), ==, "Ans÷0");
    g_assert_cmpfloat(ui->calc.answer, ==, 16);
    g_assert_cmpint(ui->count, ==, 2);
    erase_one(ui);
    insert(entry, "2");
    g_signal_emit_by_name(ui->entry, "activate");
    g_assert_cmpstr(gtk_label_get_text(ui->result), ==, "8");
    insert(entry, "9");
    g_assert_cmpstr(gtk_editable_get_text(entry), ==, "9");
    g_assert_cmpfloat(ui->calc.answer, ==, 8);
    gtk_window_close(window);
    g_print("GTK interaction tests passed.\n");
    return G_SOURCE_REMOVE;
}

int main(int argc, char **argv)
{
    g_idle_add(exercise, NULL);
    return tangent_main(argc, argv);
}
