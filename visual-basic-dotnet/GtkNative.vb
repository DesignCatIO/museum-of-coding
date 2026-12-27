Option Strict On
Imports System.Runtime.InteropServices

' Linux x86-64: gchar* input is UTF-8, gboolean is gint and gulong is pointer sized.
Friend Module GtkNative
    Private Const Gtk As String = "libgtk-3.so.0"
    Private Const Gdk As String = "libgdk-3.so.0"
    Private Const GObject As String = "libgobject-2.0.so.0"

    <UnmanagedFunctionPointer(CallingConvention.Cdecl)>
    Friend Delegate Sub SignalHandler(widget As IntPtr, data As IntPtr)
    <UnmanagedFunctionPointer(CallingConvention.Cdecl)>
    Friend Delegate Function KeyHandler(widget As IntPtr, evt As IntPtr, data As IntPtr) As Integer

    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_init_check(argc As IntPtr, argv As IntPtr) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_main()
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_main_quit()
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_window_new(kind As Integer) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_window_set_title(window As IntPtr, title As String)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_window_set_default_size(window As IntPtr, width As Integer, height As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_window_close(window As IntPtr)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_widget_show_all(widget As IntPtr)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_widget_grab_focus(widget As IntPtr)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_widget_set_can_default(widget As IntPtr, enabled As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_widget_grab_default(widget As IntPtr)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_widget_set_name(widget As IntPtr, name As String)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_widget_set_tooltip_text(widget As IntPtr, text As String)
    End Sub

    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_box_new(orientation As Integer, spacing As Integer) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_container_add(container As IntPtr, child As IntPtr)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_container_set_border_width(container As IntPtr, width As UInteger)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_box_pack_start(box As IntPtr, child As IntPtr, expand As Integer, fill As Integer, padding As UInteger)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_grid_new() As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_grid_set_column_spacing(grid As IntPtr, spacing As UInteger)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_grid_set_row_spacing(grid As IntPtr, spacing As UInteger)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_grid_set_column_homogeneous(grid As IntPtr, enabled As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_grid_set_row_homogeneous(grid As IntPtr, enabled As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_grid_attach(grid As IntPtr, child As IntPtr, column As Integer, row As Integer, width As Integer, height As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_frame_new(label As String) As IntPtr
    End Function

    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_button_new_with_label(label As String) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_button_clicked(button As IntPtr)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_radio_button_new_with_label_from_widget(member As IntPtr, text As String) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_toggle_button_get_active(button As IntPtr) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_label_new(label As String) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_label_set_text(label As IntPtr, text As String)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_label_set_width_chars(label As IntPtr, length As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_label_set_xalign(label As IntPtr, alignment As Single)
    End Sub

    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_css_provider_new() As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_css_provider_load_from_path(provider As IntPtr, path As String, errorPointer As IntPtr) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_style_context_add_provider_for_screen(screen As IntPtr, provider As IntPtr, priority As UInteger)
    End Sub
    <DllImport(Gdk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gdk_screen_get_default() As IntPtr
    End Function
    <DllImport(Gdk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gdk_event_get_keyval(evt As IntPtr, ByRef keyval As UInteger) As Integer
    End Function
    <DllImport(Gdk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gdk_event_get_state(evt As IntPtr, ByRef state As UInteger) As Integer
    End Function
    <DllImport(GObject, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function g_signal_connect_data(instance As IntPtr, signal As String, handler As IntPtr, data As IntPtr, notify As IntPtr, flags As Integer) As UIntPtr
    End Function
    <DllImport(GObject, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub g_object_unref(instance As IntPtr)
    End Sub
End Module
