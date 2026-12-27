// Test-only X client. Xvfb has no window manager to handle Alt-F4.
#include <gtk/gtk.h>
#include <gdk/gdkx.h>
#include <stdio.h>

int main(int argc, char **argv) {
    gtk_init(&argc, &argv);
    if (argc == 1) {
        char *text = gtk_clipboard_wait_for_text(gtk_clipboard_get(GDK_SELECTION_CLIPBOARD));
        if (!text) return 1;
        puts(text);
        g_free(text);
        return 0;
    }

    Display *display = GDK_DISPLAY_XDISPLAY(gdk_display_get_default());
    Window window = strtoul(argv[1], NULL, 10);
    XEvent event = {0};
    event.xclient.type = ClientMessage;
    event.xclient.window = window;
    event.xclient.message_type = XInternAtom(display, "WM_PROTOCOLS", False);
    event.xclient.format = 32;
    event.xclient.data.l[0] = XInternAtom(display, "WM_DELETE_WINDOW", False);
    if (!XSendEvent(display, window, False, NoEventMask, &event)) return 1;
    XSync(display, False);
    return 0;
}
