Option Strict On
Module Program
    Function Main() As Integer
        Try
            If gtk_init_check(Nothing, Nothing) = 0 Then
                Console.Error.WriteLine("GTK could not open a display.")
                Return 1
            End If
            Dim form As New DeskForm()
            gtk_main()
            GC.KeepAlive(form)
            Return 0
        Catch ex As Exception When TypeOf ex Is DllNotFoundException OrElse
                                   TypeOf ex Is EntryPointNotFoundException OrElse
                                   TypeOf ex Is IO.IOException OrElse
                                   TypeOf ex Is InvalidOperationException
            Console.Error.WriteLine(ex.Message)
            Return 1
        End Try
    End Function
End Module
