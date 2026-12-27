Option Strict On
Imports System.IO
Imports System.Runtime.InteropServices
Imports ControlDesk.Key

Friend Class DeskForm
    Private Shared ReadOnly Captions As String() = {
        "0", "1", "2", "3", "4", "5", "6", "7", "8", "9",
        ".", "±", "←", "CE", "AC", "+", "−", "×", "÷", "xʸ", "=",
        "x²", "√x", "1/x", "n!", "π", "e", "ln", "log₁₀", "eˣ",
        "sin", "cos", "tan", "asin", "acos", "atan", "MC", "MR", "MS", "M+"
    }
    Private Shared ReadOnly Hints As String() = {
        "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine",
        "Decimal point", "Change sign (F9)", "Backspace", "Clear entry (Delete)", "All clear (Esc)",
        "Add", "Subtract", "Multiply", "Divide", "Power (^)", "Equals (Enter)",
        "Square", "Square root", "Reciprocal", "Factorial (!)", "Pi", "Euler’s number",
        "Natural log", "Base-10 log", "Exponential", "Sine", "Cosine", "Tangent",
        "Inverse sine", "Inverse cosine", "Inverse tangent",
        "Clear memory", "Recall memory", "Store in memory", "Add to memory"
    }
    Private Shared ReadOnly Layout As Key(,) = {
        {Sin, Cos, Tan, Asin, Acos, Atan},
        {Square, Root, Reciprocal, Factorial, Pi, Euler},
        {Ln, Log10, Seven, Eight, Nine, Divide},
        {Exp, Power, Four, Five, Six, Times},
        {ClearEntry, AllClear, One, Two, Three, Minus},
        {Sign, Back, Zero, Point, Equal, Plus}
    }

    Private ReadOnly engine As New Calculator()
    ' The native signal connections hold raw pointers, so retain delegates here.
    Private ReadOnly callbacks As New List(Of [Delegate])
    Friend ReadOnly Window As IntPtr = gtk_window_new(0)
    Friend ReadOnly Buttons(Key.MemoryAdd) As IntPtr
    Friend ReadOnly DegButton As IntPtr = gtk_radio_button_new_with_label_from_widget(Nothing, "DEG")
    Friend ReadOnly RadButton As IntPtr = gtk_radio_button_new_with_label_from_widget(DegButton, "RAD")
    Friend ReadOnly Readout As IntPtr = Label("0", "number", 1)
    Friend ReadOnly Pending As IntPtr = Label("", "pending", 1)
    Friend ReadOnly Problem As IntPtr = Label("", "problem", 0)
    Friend ReadOnly Memory As IntPtr = Label("—", "stored", 1)
    Private ReadOnly status As IntPtr = Label("cmdKey( )   Ready", "status", 0)

    Private Shared Function Label(text As String, name As String, alignment As Single) As IntPtr
        Dim widget = gtk_label_new(text)
        gtk_widget_set_name(widget, name)
        gtk_label_set_xalign(widget, alignment)
        Return widget
    End Function

    Private Shared Sub Pack(box As IntPtr, widget As IntPtr, Optional expand As Boolean = False)
        gtk_box_pack_start(box, widget, If(expand, 1, 0), 1, 0)
    End Sub

    Private Sub Connect(widget As IntPtr, signal As String, handler As [Delegate], Optional index As Integer = 0)
        callbacks.Add(handler)
        Dim address = Marshal.GetFunctionPointerForDelegate(handler)
        If g_signal_connect_data(widget, signal, address, New IntPtr(index), Nothing, 0) = UIntPtr.Zero Then
            Throw New InvalidOperationException("Cannot connect " & signal)
        End If
    End Sub

    Private Sub AddButton(grid As IntPtr, index As Key, column As Integer, row As Integer)
        Dim button = gtk_button_new_with_label(Captions(index))
        Buttons(index) = button
        Dim group = "function"
        If index <= Point Then group = "digit"
        If index >= Plus AndAlso index <= Divide Then group = "operator"
        If index = Equal Then group = "equals"
        If index = ClearEntry OrElse index = AllClear Then group = "clear"
        If index >= MemoryClear Then group = "memory"
        gtk_widget_set_name(button, group)
        gtk_widget_set_tooltip_text(button, Description(index))
        Connect(button, "clicked", New SignalHandler(AddressOf CommandClick), index)
        gtk_grid_attach(grid, button, column, row, 1, 1)
    End Sub

    Private Shared Function Description(index As Key) As String
        Return $"cmdKey({CInt(index):00})   {Hints(index)}"
    End Function

    Private Shared Function Frame(box As IntPtr, title As String, orientation As Integer, expand As Boolean) As IntPtr
        Dim border = gtk_frame_new(title)
        Dim contents = gtk_box_new(orientation, 5)
        gtk_container_set_border_width(contents, 8)
        gtk_container_add(border, contents)
        Pack(box, border, expand)
        Return contents
    End Function

    Public Sub New()
        Dim styles = gtk_css_provider_new()
        If gtk_css_provider_load_from_path(styles, Path.Combine(AppContext.BaseDirectory, "desk.css"), Nothing) = 0 Then
            Throw New IOException("Cannot load desk.css")
        End If
        gtk_style_context_add_provider_for_screen(gdk_screen_get_default(), styles, 600)
        g_object_unref(styles)

        gtk_window_set_title(Window, "FormCalc · Visual Basic")
        gtk_window_set_default_size(Window, 482, 564)
        gtk_widget_set_name(Window, "desk")
        Dim form = gtk_box_new(1, 10)
        gtk_container_set_border_width(form, 14)
        gtk_container_add(Window, form)

        Dim screen = gtk_box_new(1, 2)
        gtk_widget_set_name(screen, "screen")
        Dim messages = gtk_box_new(0, 8)
        Pack(messages, Problem)
        Pack(messages, Pending, True)
        Pack(screen, messages)
        gtk_label_set_width_chars(Readout, 21)
        Pack(screen, Readout)
        Pack(form, screen)

        Dim panels = gtk_box_new(0, 10)
        Dim units = Frame(panels, "Angle", 1, False)
        Pack(units, DegButton, True)
        Pack(units, RadButton, True)
        Connect(DegButton, "toggled", New SignalHandler(AddressOf ChangeMode))
        Dim bank = Frame(panels, "Memory", 1, True)
        Pack(bank, Memory, True)
        Dim registers = gtk_grid_new()
        gtk_grid_set_column_spacing(registers, 6)
        gtk_grid_set_column_homogeneous(registers, 1)
        For i As Integer = MemoryClear To MemoryAdd
            AddButton(registers, CType(i, Key), i - MemoryClear, 0)
        Next
        Pack(bank, registers)
        Pack(form, panels)

        Dim keypad = gtk_grid_new()
        gtk_grid_set_column_homogeneous(keypad, 1)
        gtk_grid_set_row_homogeneous(keypad, 1)
        gtk_grid_set_column_spacing(keypad, 6)
        gtk_grid_set_row_spacing(keypad, 6)
        For row = 0 To Layout.GetUpperBound(0)
            For column = 0 To Layout.GetUpperBound(1)
                AddButton(keypad, Layout(row, column), column, row)
            Next
        Next
        Pack(form, keypad, True)
        Dim footer = gtk_box_new(0, 6)
        Pack(footer, status, True)
        Pack(footer, Label("Enter  =     Esc  AC", "shortcuts", 1))
        Pack(form, footer)

        Connect(Window, "key-press-event", New KeyHandler(AddressOf KeyPress))
        Connect(Window, "destroy", New SignalHandler(AddressOf Quit))
        gtk_widget_set_can_default(Buttons(Equal), 1)
        gtk_widget_grab_default(Buttons(Equal))
        gtk_widget_grab_focus(Buttons(Equal))
        gtk_widget_show_all(Window)
    End Sub

    Private Sub ChangeMode(widget As IntPtr, data As IntPtr)
        engine.Degrees = gtk_toggle_button_get_active(DegButton) <> 0
    End Sub

    Private Sub CommandClick(widget As IntPtr, data As IntPtr)
        Dim index = CType(data.ToInt32(), Key)
        engine.Press(index)
        gtk_label_set_text(Readout, engine.Display)
        gtk_label_set_text(Problem, If(engine.Problem = "", "", "Error · " & engine.Problem))
        gtk_label_set_text(Pending, engine.Pending)
        gtk_label_set_text(Memory, engine.Memory)
        gtk_label_set_text(status, Description(index))
    End Sub

    Private Function KeyPress(widget As IntPtr, evt As IntPtr, data As IntPtr) As Integer
        Dim code, modifiers As UInteger
        If gdk_event_get_keyval(evt, code) = 0 OrElse gdk_event_get_state(evt, modifiers) = 0 Then Return 0
        If (modifiers And 4UI) <> 0 AndAlso code = 113 Then
            gtk_window_close(Window)
            Return 1
        End If
        ' Leave modified shortcuts, Space, arrows and Tab to GTK.
        If (modifiers And &H1C00000CUI) <> 0 Then Return 0
        Dim index As Key
        Select Case code
            Case 48 To 57
                index = CType(code - 48UI, Key)
            Case &HFFB0UI To &HFFB9UI
                index = CType(code - &HFFB0UI, Key)
            Case 46, 44, &HFFAEUI, &HFFACUI
                index = Point
            Case 43, &HFFABUI
                index = Plus
            Case 45, &HFFADUI
                index = Minus
            Case 42, &HFFAAUI
                index = Times
            Case 47, &HFFAFUI
                index = Divide
            Case 94
                index = Power
            Case 33
                index = Factorial
            Case 61, &HFF0DUI, &HFF8DUI, &HFFBDUI
                index = Equal
            Case &HFF08UI
                index = Back
            Case &HFFFFUI, &HFF9FUI
                index = ClearEntry
            Case &HFF1BUI
                index = AllClear
            Case &HFFC6UI
                index = Sign
            Case Else
                Return 0
        End Select
        gtk_button_clicked(Buttons(index))
        Return 1
    End Function

    Private Shared Sub Quit(widget As IntPtr, data As IntPtr)
        gtk_main_quit()
    End Sub
End Class
