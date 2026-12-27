Option Strict On
Imports System.Diagnostics
Imports System.Runtime.InteropServices
Imports ControlDesk.Key

Module WidgetTests
    Private Const Gtk As String = "libgtk-3.so.0"
    Private Const Gdk As String = "libgdk-3.so.0"

    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_window_get_focus(window As IntPtr) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_window_get_default_widget(window As IntPtr) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_button_get_label(button As IntPtr) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_label_get_text(label As IntPtr) As IntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_widget_get_allocated_width(widget As IntPtr) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_widget_get_allocated_height(widget As IntPtr) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_widget_get_mapped(widget As IntPtr) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_main_iteration_do(blocking As Integer) As Integer
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Sub gtk_window_resize(window As IntPtr, width As Integer, height As Integer)
    End Sub
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gtk_widget_get_window(widget As IntPtr) As IntPtr
    End Function
    <DllImport(Gdk, CallingConvention:=CallingConvention.Cdecl)>
    Friend Function gdk_x11_window_get_xid(window As IntPtr) As UIntPtr
    End Function
    <DllImport(Gtk, CallingConvention:=CallingConvention.Cdecl)>
    Private Sub gtk_widget_get_preferred_width(widget As IntPtr, ByRef minimum As Integer, ByRef natural As Integer)
    End Sub

    Private form As DeskForm
    Private xid As String
    Private equalsCount As Integer

    Private Sub Check(ok As Boolean, message As String)
        If Not ok Then Throw New Exception(message)
    End Sub

    Private Function Text(label As IntPtr) As String
        Return Marshal.PtrToStringUTF8(gtk_label_get_text(label))
    End Function

    Private Sub Pump()
        Dim timer = Stopwatch.StartNew()
        Do
            gtk_main_iteration_do(0)
            Threading.Thread.Sleep(1)
        Loop While timer.ElapsedMilliseconds < 150
    End Sub

    Private Sub Keys(sequence As String)
        Using sender = Process.Start("xdotool", $"windowfocus {xid} key --window {xid} {sequence}")
            sender.WaitForExit()
            Check(sender.ExitCode = 0, "Failed to send " & sequence)
        End Using
        Pump()
    End Sub

    Private Sub Click(ParamArray indices As Key())
        For Each index In indices
            gtk_button_clicked(form.Buttons(index))
        Next
    End Sub

    Private Sub Layout()
        Dim w = gtk_widget_get_allocated_width(form.Window)
        Dim h = gtk_widget_get_allocated_height(form.Window)
        Console.WriteLine($"Checking {w} x {h} form")
        For Each button In form.Buttons
            Check(gtk_widget_get_mapped(button) <> 0, "Invisible button")
            Dim caption = Marshal.PtrToStringUTF8(gtk_button_get_label(button))
            Check(Not String.IsNullOrWhiteSpace(caption), "Empty caption")
            Check(gtk_widget_get_allocated_width(button) >= 50 AndAlso
                  gtk_widget_get_allocated_height(button) >= 26, "Small button " & caption)
        Next
        For Each label In {form.Readout, form.Problem, form.Pending, form.Memory}
            Dim minimum, natural As Integer
            gtk_widget_get_preferred_width(label, minimum, natural)
            Check(gtk_widget_get_allocated_width(label) >= natural, "Clipped text " & Text(label))
        Next
    End Sub

    Sub Main()
        Check(Environment.GetEnvironmentVariable("FORMCALC_PRIVATE_DISPLAY") = "1", "Use private-display.sh")
        Check(gtk_init_check(Nothing, Nothing) <> 0, "No GTK display")
        form = New DeskForm()
        Pump()
        xid = gdk_x11_window_get_xid(gtk_widget_get_window(form.Window)).ToString()
        Layout()
        Check(Text(form.Readout) = "0", "Initial display")
        Check(gtk_window_get_default_widget(form.Window) = form.Buttons(Equal), "Default button")
        Check(gtk_window_get_focus(form.Window) = form.Buttons(Equal), "Initial focus")
        Dim counter As SignalHandler = Sub(widget, data) equalsCount += 1
        g_signal_connect_data(form.Buttons(Equal), "clicked", Marshal.GetFunctionPointerForDelegate(counter), Nothing, Nothing, 0)
        Keys("1 period 5 plus 2 period 2 5 Return")
        Check(Text(form.Readout) = "3.75" AndAlso equalsCount = 1, "Return fired incorrectly")
        Click(MemoryStore, Plus, Nine, ClearEntry)
        Check(Text(form.Pending) = "3.75 +" AndAlso Text(form.Readout) = "0", "Clear entry")
        GC.Collect()
        GC.WaitForPendingFinalizers()
        GC.Collect()
        Click(MemoryRecall, Equal)
        Check(Text(form.Memory) = "3.75" AndAlso Text(form.Readout) = "7.5", "Recall after GC")
        Keys("Tab")
        Check(gtk_window_get_focus(form.Window) <> form.Buttons(Equal), "Tab focus traversal")
        Keys("Escape 3 2 BackSpace 0")
        Click(Sin)
        Check(Text(form.Readout) = "0.5", "Degree sine")
        gtk_button_clicked(form.RadButton)
        Click(Pi, Cos)
        Check(Text(form.Readout) = "-1", "Radian cosine")
        gtk_button_clicked(form.DegButton)
        Click(Zero, Point, Five, Asin)
        Check(Text(form.Readout) = "30", "Inverse sine back in degrees")
        Keys("9 slash 0 Return")
        Check(Text(form.Problem).Contains("Division by zero") AndAlso Text(form.Pending) = "9 ÷", "Division error")
        Keys("Delete 3 Return")
        Check(Text(form.Problem) = "" AndAlso Text(form.Readout) = "3", "Recovery")
        Click(One, Seven, Zero, Factorial, Sign, MemoryStore, Plus, Root)
        Pump()
        Check(Text(form.Readout).Contains("E+") AndAlso Text(form.Problem).Contains("domain"), "Large value preserved")
        gtk_window_resize(form.Window, 1, 1)
        Pump()
        Layout()
        gtk_window_close(form.Window)
        gtk_main()
        GC.KeepAlive(counter)
        Console.WriteLine("GTK layout, focus, callbacks, keyboard, recovery and close passed")
    End Sub
End Module
