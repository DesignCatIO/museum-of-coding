! Small GTK 4 / GLib interface for Linux x86-64. gboolean and enums are
! represented as C ints. Strings passed to C must end in c_null_char.
module gtk
    use iso_c_binding
    implicit none
    interface
        subroutine gtk_init() bind(c)
        end subroutine
        function g_main_loop_new(context, running) result(p) bind(c)
            import
            type(c_ptr), value :: context
            integer(c_int), value :: running
            type(c_ptr) :: p
        end function
        subroutine g_main_loop_run(loop) bind(c)
            import
            type(c_ptr), value :: loop
        end subroutine
        subroutine g_main_loop_quit(loop) bind(c)
            import
            type(c_ptr), value :: loop
        end subroutine
        subroutine g_main_loop_unref(loop) bind(c)
            import
            type(c_ptr), value :: loop
        end subroutine
        function g_signal_connect_data(w, signal, callback, data, destroy, flags) result(id) bind(c)
            import
            type(c_ptr), value :: w, data
            character(kind=c_char) :: signal(*)
            type(c_funptr), value :: callback, destroy
            integer(c_int), value :: flags
            integer(c_long) :: id
        end function
        subroutine g_object_unref(obj) bind(c)
            import
            type(c_ptr), value :: obj
        end subroutine
        function gtk_builder_new_from_file(path) result(p) bind(c)
            import
            character(kind=c_char) :: path(*)
            type(c_ptr) :: p
        end function
        function gtk_builder_get_object(builder, id) result(p) bind(c)
            import
            type(c_ptr), value :: builder
            character(kind=c_char) :: id(*)
            type(c_ptr) :: p
        end function
        function gtk_css_provider_new() result(p) bind(c)
            import
            type(c_ptr) :: p
        end function
        subroutine gtk_css_provider_load_from_path(css, path) bind(c)
            import
            type(c_ptr), value :: css
            character(kind=c_char) :: path(*)
        end subroutine
        function gdk_display_get_default() result(p) bind(c)
            import
            type(c_ptr) :: p
        end function
        subroutine gtk_style_context_add_provider_for_display(display, css, priority) bind(c)
            import
            type(c_ptr), value :: display, css
            integer(c_int), value :: priority
        end subroutine
        subroutine gtk_window_present(window) bind(c)
            import
            type(c_ptr), value :: window
        end subroutine
        subroutine gtk_window_set_title(window, title) bind(c)
            import
            type(c_ptr), value :: window
            character(kind=c_char) :: title(*)
        end subroutine
        subroutine gtk_window_close(window) bind(c)
            import
            type(c_ptr), value :: window
        end subroutine
        subroutine gtk_widget_add_css_class(w, name) bind(c)
            import
            type(c_ptr), value :: w
            character(kind=c_char) :: name(*)
        end subroutine
        subroutine gtk_widget_remove_css_class(w, name) bind(c)
            import
            type(c_ptr), value :: w
            character(kind=c_char) :: name(*)
        end subroutine
        subroutine gtk_widget_set_tooltip_text(w, text) bind(c)
            import
            type(c_ptr), value :: w
            character(kind=c_char) :: text(*)
        end subroutine
        subroutine gtk_widget_set_focus_on_click(w, enabled) bind(c)
            import
            type(c_ptr), value :: w
            integer(c_int), value :: enabled
        end subroutine
        function gtk_event_controller_key_new() result(p) bind(c)
            import
            type(c_ptr) :: p
        end function
        subroutine gtk_event_controller_set_propagation_phase(controller, phase) bind(c)
            import
            type(c_ptr), value :: controller
            integer(c_int), value :: phase
        end subroutine
        subroutine gtk_widget_add_controller(w, controller) bind(c)
            import
            type(c_ptr), value :: w, controller
        end subroutine
        function gtk_entry_grab_focus_without_selecting(entry) result(ok) bind(c)
            import
            type(c_ptr), value :: entry
            integer(c_int) :: ok
        end function
        function gtk_editable_get_text(entry) result(p) bind(c)
            import
            type(c_ptr), value :: entry
            type(c_ptr) :: p
        end function
        subroutine gtk_editable_set_text(entry, text) bind(c)
            import
            type(c_ptr), value :: entry
            character(kind=c_char) :: text(*)
        end subroutine
        function gtk_editable_get_position(entry) result(n) bind(c)
            import
            type(c_ptr), value :: entry
            integer(c_int) :: n
        end function
        subroutine gtk_editable_set_position(entry, pos) bind(c)
            import
            type(c_ptr), value :: entry
            integer(c_int), value :: pos
        end subroutine
        function gtk_editable_get_selection_bounds(entry, start, finish) result(ok) bind(c)
            import
            type(c_ptr), value :: entry
            integer(c_int) :: start, finish, ok
        end function
        subroutine gtk_editable_delete_selection(entry) bind(c)
            import
            type(c_ptr), value :: entry
        end subroutine
        subroutine gtk_editable_delete_text(entry, start, finish) bind(c)
            import
            type(c_ptr), value :: entry
            integer(c_int), value :: start, finish
        end subroutine
        subroutine gtk_editable_insert_text(entry, text, n, pos) bind(c)
            import
            type(c_ptr), value :: entry
            character(kind=c_char) :: text(*)
            integer(c_int), value :: n
            integer(c_int) :: pos
        end subroutine
        function gtk_button_new_with_label(text) result(button) bind(c)
            import
            character(kind=c_char) :: text(*)
            type(c_ptr) :: button
        end function
        function gtk_label_new(text) result(label) bind(c)
            import
            character(kind=c_char) :: text(*)
            type(c_ptr) :: label
        end function
        subroutine gtk_label_set_text(label, text) bind(c)
            import
            type(c_ptr), value :: label
            character(kind=c_char) :: text(*)
        end subroutine
        subroutine gtk_grid_attach(grid, w, col, row, width, height) bind(c)
            import
            type(c_ptr), value :: grid, w
            integer(c_int), value :: col, row, width, height
        end subroutine
        function strlen(str) result(n) bind(c)
            import
            type(c_ptr), value :: str
            integer(c_size_t) :: n
        end function
        function readlink(path, buffer, n) result(count) bind(c)
            import
            character(kind=c_char) :: path(*), buffer(*)
            integer(c_size_t), value :: n
            integer(c_long) :: count
        end function
    end interface
contains
    subroutine connect(widget, signal, handler)
        type(c_ptr), intent(in) :: widget
        character(*), intent(in) :: signal
        type(c_funptr), intent(in) :: handler
        integer(c_long) :: id
        id = g_signal_connect_data(widget, signal//c_null_char, handler, c_null_ptr, c_null_funptr, 0_c_int)
        if (id == 0) error stop 'Cannot connect '//signal
    end subroutine

    function resource(name) result(path)
        character(*), intent(in) :: name
        character(:), allocatable :: path
        character(4096) :: buffer
        integer(c_long) :: n
        n = readlink('/proc/self/exe'//c_null_char, buffer, len(buffer,kind=c_size_t))
        if (n <= 0 .or. n == len(buffer)) error stop 'Cannot locate executable'
        path = buffer(:index(buffer(:n),'/',back=.true.))//name//c_null_char
    end function

    function entry_text(entry) result(text)
        type(c_ptr), intent(in) :: entry
        type(c_ptr) :: p
        character(kind=c_char), pointer :: bytes(:)
        character(:), allocatable :: text
        integer :: n
        p = gtk_editable_get_text(entry)
        n = int(strlen(p))
        call c_f_pointer(p, bytes, [n])
        text = transfer(bytes, repeat(' ',n))
    end function
end module
