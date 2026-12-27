module panel
    use gtk
    use session
    use engine
    implicit none
    private
    public :: run

    character, parameter :: nul = c_null_char
    character(*), parameter :: newline = achar(10)
    integer(c_int), parameter :: capture_phase = 1, style_priority = 600

    type key
        character(12) :: label, token, style
        integer :: width = 1, height = 1
    end type
    type(key), parameter :: keys(*) = [ &
        key('DEG','deg','mode'), key('RAD','rad','mode'), key('AUTO','auto','mode'), key('SCI','sci','mode'), &
        key('sin','sin(','fn'), key('cos','cos(','fn'), key('tan','tan(','fn'), key('x²','sq(','fn'), &
        key('asin','asin(','inverse'), key('acos','acos(','inverse'), key('atan','atan(','inverse'), &
        key('√x','sqrt(','fn'), &
        key('ln','ln(','fn'), key('log₁₀','log10(','fn'), key('exp','exp(','fn'), key('1/x','inv(','fn'), &
        key('π','pi','fn'), key('e','e','fn'), key('xʸ','^','fn'), key('x!','!','fn'), &
        key('(','(','fn'), key(')',')','fn'), key('D','D','fn'), key('Ans','Ans','fn'), &
        key('C','clear','clear'), key('⌫','erase','clear'), key('÷','/','operator'), key('×','*','operator'), &
        key('7','7','digit'), key('8','8','digit'), key('9','9','digit'), key('−','-','operator'), &
        key('4','4','digit'), key('5','5','digit'), key('6','6','digit'), key('+','+','operator'), &
        key('1','1','digit'), key('2','2','digit'), key('3','3','digit'), key('=','=','equal',1,2), &
        key('0','0','digit',2), key('.','.','digit') ]

    ! GTK owns the widget tree. Keep the builder and callback handles alive
    ! through the main loop, including a close with unsent input.
    type(c_ptr) :: builder, window, entry, loop, status, mantissa, exponent, records(rows), buttons(size(keys))
    type(instrument) :: state
contains
    function widget(name) result(p)
        character(*), intent(in) :: name
        type(c_ptr) :: p
        p = gtk_builder_get_object(builder, name//nul)
        if (.not. c_associated(p)) error stop 'Missing widget '//name
    end function

    subroutine run()
        type(c_ptr) :: provider, controller, grid
        integer :: i

        call gtk_init()
        loop = g_main_loop_new(c_null_ptr, 0)
        provider = gtk_css_provider_new()
        call gtk_css_provider_load_from_path(provider, resource('panel.css'))
        call gtk_style_context_add_provider_for_display(gdk_display_get_default(), provider, style_priority)
        call g_object_unref(provider)
        builder = gtk_builder_new_from_file(resource('panel.ui'))
        window = widget('window')
        entry = widget('input')
        status = widget('status')
        mantissa = widget('mantissa')
        exponent = widget('exponent')
        grid = widget('records')
        do i = 1, rows
            records(i) = gtk_label_new(nul)
            call gtk_widget_add_css_class(records(i), 'record'//nul)
            if (mod(i,2) == 0) call gtk_widget_add_css_class(records(i), 'band'//nul)
            call gtk_grid_attach(grid, records(i), 0, i-1, 1, 1)
        end do
        call bank('angle', 1, 2)
        call bank('format', 3, 4)
        call bank('functions', 5, 24)
        call bank('numbers', 25, size(keys))
        call connect(window, 'close-request', c_funloc(close_requested))
        call connect(entry, 'changed', c_funloc(changed))
        call connect(entry, 'activate', c_funloc(activated))
        controller = gtk_event_controller_key_new()
        call gtk_event_controller_set_propagation_phase(controller, capture_phase)
        call connect(controller, 'key-pressed', c_funloc(pressed))
        call gtk_widget_add_controller(entry, controller)
        call refresh()
        call gtk_window_present(window)
        call focus()
        call g_main_loop_run(loop)
        call g_object_unref(builder)
        call g_main_loop_unref(loop)
    end subroutine

    subroutine bank(name, first, last)
        character(*), intent(in) :: name
        integer, intent(in) :: first, last
        integer :: i, offset
        type(c_ptr) :: grid, button
        character(:), allocatable :: tip

        grid = widget(name)
        offset = 0
        do i = first, last
            button = gtk_button_new_with_label(trim(keys(i)%label)//nul)
            buttons(i) = button
            call gtk_widget_set_focus_on_click(button, 0)
            call gtk_widget_add_css_class(button, trim(keys(i)%style)//nul)
            call gtk_grid_attach(grid, button, mod(offset,4), offset/4, keys(i)%width, keys(i)%height)
            offset = offset+keys(i)%width
            tip = trim(keys(i)%token)
            select case (keys(i)%token)
            case ('clear')
                tip = 'Clear input (Escape)'
            case ('erase')
                tip = 'Backspace'
            case ('D')
                tip = 'Decimal exponent, as in 5D-3'
            case ('Ans')
                tip = 'Last successful value'
            case ('=')
                tip = 'Calculate (Enter)'
            case ('auto')
                tip = 'Automatic notation'
            case ('sci')
                tip = 'Always show a D exponent'
            case ('deg')
                tip = 'Degrees'
            case ('rad')
                tip = 'Radians'
            case default
                if (index(tip,'(') > 1) tip = tip//'x)'
            end select
            call gtk_widget_set_tooltip_text(button, tip//nul)
            call connect(button, 'clicked', c_funloc(clicked))
        end do
    end subroutine

    subroutine focus()
        integer(c_int) :: ok
        ok = gtk_entry_grab_focus_without_selecting(entry)
    end subroutine

    subroutine refresh()
        character(20) :: m, e
        character(3) :: angle
        character(:), allocatable :: message, title
        logical :: active(4)
        integer :: i

        angle = merge('DEG','RAD',state%degrees)
        active = [state%degrees, .not. state%degrees, .not. state%scientific, state%scientific]
        do i = 1, size(active)
            if (active(i)) then
                call gtk_widget_add_css_class(buttons(i), 'active'//nul)
            else
                call gtk_widget_remove_css_class(buttons(i), 'active'//nul)
            end if
        end do
        call readout(state%ans, state%scientific, m, e)
        title = trim(m)//trim(e)
        message = 'ANS   /   '//angle
        if (state%count == 0) message = 'READY   /   '//angle
        if (state%committed .and. (state%ledger(1)%degrees .eqv. state%degrees)) message = 'RESULT   /   '//angle
        if (state%error /= '') then
            call gtk_widget_add_css_class(status, 'alert'//nul)
            message = trim(state%error)
            title = message
            m = 'ERR'
            e = ''
        else
            call gtk_widget_remove_css_class(status, 'alert'//nul)
        end if
        if (e == '') e = '—'
        call gtk_label_set_text(mantissa, trim(m)//nul)
        call gtk_label_set_text(exponent, trim(e)//nul)
        call gtk_label_set_text(status, message//nul)
        call gtk_window_set_title(window, 'F / 64  |  '//angle//'  |  '//title//nul)
    end subroutine

    subroutine evaluate()
        integer :: i
        character(3) :: serial, mode
        character(16) :: short
        character(:), allocatable :: line

        call state%submit(entry_text(entry))
        call refresh()
        if (.not. state%committed) return
        call gtk_editable_set_position(entry, -1)
        call gtk_widget_add_css_class(records(1), 'latest'//nul)
        do i = 1, min(rows,state%count)
            associate(item => state%ledger(i))
                write(serial,'(i3.3)') mod(state%count-i+1,1000)
                mode = merge('DEG','RAD',item%degrees)
                short = item%text(:16)
                if (len_trim(item%text) > 16) short(14:) = '...'
                line = serial//'  '//mode//'  '//adjustl(short(:10))
                if (len_trim(short) > 10) line = serial//' '//short
                line = line//newline//'   '//formatted(item%value)
                call gtk_label_set_text(records(i), line//nul)
                call gtk_widget_set_tooltip_text(records(i), mode//'   '//trim(item%text)//nul)
            end associate
        end do
    end subroutine

    subroutine clear_input()
        call gtk_editable_set_text(entry, nul)
        ! An already empty entry emits no change when clearing a diagnostic.
        if (state%error /= "") then
            call state%edit()
            call refresh()
        end if
    end subroutine

    subroutine prepare(token)
        character(*), intent(in) :: token
        integer(c_int) :: first, last

        if (.not. state%committed) return
        if (gtk_editable_get_selection_bounds(entry, first, last) /= 0) return
        if (gtk_editable_get_position(entry) < char_count(entry_text(entry))) return
        call gtk_editable_set_text(entry, continuation(token)//nul)
        call gtk_editable_set_position(entry, -1)
    end subroutine

    subroutine clicked(button, data) bind(c)
        type(c_ptr), value :: button, data
        integer :: i
        integer(c_int) :: first, last, pos
        character(:), allocatable :: token

        do i = 1, size(keys)
            if (c_associated(button, buttons(i))) exit
        end do
        token = trim(keys(i)%token)
        call focus()
        select case (token)
        case ('deg','rad')
            state%degrees = token == 'deg'
            call refresh()
        case ('auto','sci')
            state%scientific = token == 'sci'
            call refresh()
        case ('=')
            call evaluate()
        case ('clear')
            call clear_input()
        case ('erase')
            if (gtk_editable_get_selection_bounds(entry, first, last) /= 0) then
                call gtk_editable_delete_selection(entry)
            else
                pos = gtk_editable_get_position(entry)
                if (pos > 0) call gtk_editable_delete_text(entry, pos-1, pos)
            end if
        case default
            call prepare(token)
            call gtk_editable_delete_selection(entry)
            pos = gtk_editable_get_position(entry)
            call gtk_editable_insert_text(entry, token//nul, -1, pos)
            call gtk_editable_set_position(entry, pos)
        end select
    end subroutine

    function pressed(controller, code, hardware, modifiers, data) result(handled) bind(c)
        type(c_ptr), value :: controller, data
        integer(c_int), value :: code, hardware, modifiers
        integer(c_int) :: handled
        integer(c_int), parameter :: ctrl = 4, alt = 8, escape = 65307, keypad_equal = 65469

        handled = 1
        if (iand(modifiers,ctrl) /= 0 .and. code == ichar('q')) then
            call gtk_window_close(window)
        else if (iand(modifiers,ctrl+alt) /= 0) then
            handled = 0
        else if (code == escape) then
            call clear_input()
        else if (code == ichar('=') .or. code == keypad_equal) then
            call evaluate()
        else
            ! GTK performs the actual insert exactly once, including keypad input.
            handled = 0
            if (code >= 33 .and. code <= 126) call prepare(achar(code))
            if (code >= 65450 .and. code <= 65465) call prepare(achar(code-65408))
        end if
    end function

    subroutine activated(w, data) bind(c)
        type(c_ptr), value :: w, data
        call evaluate()
    end subroutine

    subroutine changed(w, data) bind(c)
        type(c_ptr), value :: w, data
        call state%edit()
        call refresh()
    end subroutine

    function close_requested(w, data) result(handled) bind(c)
        type(c_ptr), value :: w, data
        integer(c_int) :: handled
        handled = 0
        call g_main_loop_quit(loop)
    end function
end module

program calculator
    use panel
    implicit none
    call run()
end program
