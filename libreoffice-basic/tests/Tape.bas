Option Explicit

' Runs only in the temporary application's macro library, after each dialog closes.
Private Sub AssertRow(sheet As Object, ByVal row As Long, ByVal trace As String, ByVal mode As String, ByVal value As Double)
    Dim cell As Object
    cell = sheet.getCellByPosition(2, row)
    If sheet.getCellByPosition(0,row).String <> trace Or _
       sheet.getCellByPosition(1,row).String <> mode Or _
       cell.Type <> com.sun.star.table.CellContentType.VALUE Or _
       Abs(cell.Value - value) > 1E-13 Then
        Print #1, "Unexpected row "; row+1; " "; sheet.getCellByPosition(0,row).String; " "; _
            sheet.getCellByPosition(1,row).String; " "; cell.String
        Error 5
    End If
End Sub

Sub Inspect()
    Dim doc As Object, sheet As Object, button As Object, pos As Variant
    Dim phase As Integer, path As String
    path = Environ("HOME") & "/test-"
    phase = 1
    If FileExists(path & "1") Then phase = 2
    Open path & phase For Output As #1
    On Error GoTo Failed
    doc = ThisComponent
    If doc.URL <> "" Or doc.Sheets.Count <> 1 Then Error 5
    sheet = doc.Sheets.getByName("Paper Tape")
    AssertRow sheet, 2, "sin(30°)", "DEG", 0.5
    AssertRow sheet, 3, "8 ÷ 2", "RAD", 4
    If phase = 1 Then
        If sheet.getCellByPosition(0,4).Type <> 0 Then Error 5
        ' Leave a partially occupied row between batches.
        sheet.getCellByPosition(1,4).String = "Keep"
        button = doc.CurrentController.getControl(sheet.DrawPage.Forms.getByIndex(0).getByIndex(0))
        pos = button.getAccessibleContext().getLocationOnScreen()
        Print #1, pos.X + 15; pos.Y + 10
    Else
        If sheet.getCellByPosition(1,4).String <> "Keep" Then Error 5
        AssertRow sheet, 5, "(2 + 3) × 4", "DEG", 20
        If sheet.getCellByPosition(0,6).Type <> 0 Then Error 5
        doc.setModified(False)
    End If
    Print #1, "PASS"
    Close #1
    Exit Sub
Failed:
    Print #1, "Tape check failed at "; Erl; " "; Error$
    Close #1
End Sub
