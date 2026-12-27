Option Explicit

Private panel As Object, book As Object, actionListener As Object, keyListener As Object

Sub OpenPanel()
    Dim ctrl As Object, model As Object, cmd As String
    book = ThisComponent
    If Not book.Sheets.hasByName("Paper Tape") Then Exit Sub
    DialogLibraries.LoadLibrary("Standard")
    panel = CreateUnoDialog(DialogLibraries.Standard.Panel)
    panel.Model.BackgroundColor = RGB(21, 62, 67)
    actionListener = CreateUnoListener("Action_", "com.sun.star.awt.XActionListener")
    keyListener = CreateUnoListener("Input_", "com.sun.star.awt.XKeyListener")
    For Each ctrl In panel.Controls
        model = ctrl.Model
        If model.supportsService("com.sun.star.awt.UnoControlButtonModel") Then
            cmd = model.Tag
            ctrl.setActionCommand(cmd)
            ctrl.addActionListener(actionListener)
            model.FontHeight = 11
            model.TextColor = RGB(16, 47, 50)
            model.BackgroundColor = RGB(197, 224, 218)
            Select Case cmd
            Case "0" To "9", "."
                model.BackgroundColor = RGB(249, 249, 240)
                model.FontHeight = 13
            Case "+", "-", "*", "/", "^"
                model.BackgroundColor = RGB(246, 207, 117)
                model.FontHeight = 14
            Case "=", "append"
                model.BackgroundColor = RGB(136, 235, 183)
                model.FontWeight = 150
            Case "AC", "CE", "back"
                model.BackgroundColor = RGB(250, 194, 165)
            Case "close"
                model.FontHeight = 9
            End Select
        ElseIf model.Name = "LCD" Then
            model.BackgroundColor = RGB(234, 246, 224)
            model.TextColor = RGB(14, 53, 51)
            model.FontName = "Liberation Mono"
            model.FontHeight = 24
            ctrl.addKeyListener(keyListener)
        Else
            model.TextColor = RGB(241, 251, 248)
            model.FontHeight = 10
        End If
    Next ctrl
    panel.getControl("Title").Model.FontWeight = 150
    ResetEngine
    RefreshPanel ""
    panel.execute()
    panel.dispose()
End Sub

Sub RefreshPanel(ByVal message As String)
    Dim trace As String
    trace = FormulaText()
    If Len(trace) > 26 Then trace = "…" & Right(trace, 25)
    panel.getControl("Trace").Model.Label = trace
    panel.getControl("LCD").Text = Readout()
    panel.getControl("Mode").Model.Label = "●  " & angle
    If warning <> "" Then
        message = warning
    ElseIf message = "" And pending <> "" Then
        message = "Pending   " & Symbol(pending)
    ElseIf message = "" Then
        message = "Ready"
    End If
    panel.getControl("Notice").Model.Label = message
End Sub

Private Function AppendTape() As String
    On Error GoTo Failed
    Dim sheet As Object, area As Variant, row As Long, target As Object
    If warning <> "" Or pending <> "" Then
        AppendTape = "Finish the calculation first"
        Exit Function
    End If
    sheet = book.Sheets.getByName("Paper Tape")
    If sheet.getCellByPosition(0,1).String <> "Expression" Or _
       sheet.getCellByPosition(1,1).String <> "Mode" Or _
       sheet.getCellByPosition(2,1).String <> "Result" Then GoTo Failed
    row = 2
    For Each area In sheet.queryContentCells(31).RangeAddresses
        If area.EndRow >= row Then row = area.EndRow + 1
    Next area
    target = sheet.getCellRangeByPosition(0, row, 2, row)
    If target.queryEmptyCells().Count <> 1 Then GoTo Failed
    target.setDataArray(Array(Array(expression, angle, number)))
    AppendTape = "Saved to paper tape   ·   Row " & (row + 1)
    Exit Function
Failed:
    AppendTape = "Cannot write to Paper Tape"
End Function

Private Sub Handle(ByVal cmd As String)
    Dim message As String
    Select Case cmd
    Case "close"
        panel.endExecute()
        Exit Sub
    Case "append"
        message = AppendTape()
    Case Else
        Press cmd
    End Select
    RefreshPanel message
    panel.getControl("LCD").setFocus()
End Sub

Sub Action_actionPerformed(ev As Object)
    Handle ev.ActionCommand
End Sub

Sub Input_keyPressed(ev As Object)
    Dim k As String
    If ev.Modifiers > 1 Then Exit Sub
    k = ev.KeyChar
    Select Case ev.KeyCode
    Case com.sun.star.awt.Key.BACKSPACE
        Handle "back"
    Case com.sun.star.awt.Key.DELETE
        Handle "CE"
    Case Else
        Select Case LCase(k)
        Case "0" To "9", "+", "-", "*", "/", "^", ".", "="
            Handle k
        Case ","
            Handle "."
        Case "c"
            Handle "AC"
        Case "s"
            Handle "sign"
        End Select
    End Select
End Sub

Sub Input_keyReleased(ev As Object)
End Sub

Sub Input_disposing(ev As Object)
End Sub

Sub Action_disposing(ev As Object)
End Sub
