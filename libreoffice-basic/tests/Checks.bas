Option Explicit
Private total As Long, failures As Long

Sub Run()
    On Error GoTo Unexpected
    Open Environ("RESULT_FILE") For Output As #1
    CheckResult "2 + 3 * 4 =", 20
    CheckResult "2 ^ 3 =", 8
    CheckResult "2 . 4 . 5", 2.45
    CheckResult "0 . 5 sign", -0.5
    CheckResult "9 + 8 CE 7 =", 16
    CheckResult "2 + * 3 = =", 6
    CheckResult "1 2 back 5", 15
    CheckResult "1 + 2 = 7", 7
    CheckResult "1 + 2 = * 3 =", 9
    AssertTrue FormulaText() = "(1 + 2) × 3", "group completed expression"
    AssertTrue Readout() = "9", "render integer"
    CheckResult "1 + 2 square =", 5
    CheckResult "1 / 3 = * 3 =", 1
    CheckResult "3 0 sin", 0.5
    CheckResult "1 8 0 sin", 0
    CheckResult "9 0 sign cos", 0
    CheckResult "RAD pi tan", 0
    CheckError "9 0 cos recip", 0
    CheckResult "RAD pi cos", -1
    CheckResult ". 5 asin", 30
    CheckResult "RAD 1 asin", 2 * Atn(1)
    CheckResult "RAD 1 sign acos", 4 * Atn(1)
    CheckResult "1 atan", 45
    CheckResult "4 5 tan", 1
    CheckResult "1 0 0 0 log", 3
    CheckResult "e ln", 1
    CheckResult "1 exp", Exp(1)
    CheckResult "0 fact", 1
    CheckResult "5 fact", 120
    CheckResult "4 root recip", 0.5
    CheckResult "2 sign ^ 3 =", -8
    CheckResult "0 sign", 0
    AssertTrue Readout() = "0", "zero sign"
    CheckResult ". 5 sign back back", 0
    AssertTrue Readout() = "0", "backspace to zero"
    CheckResult "7 /", 7
    AssertTrue FormulaText() = "7 ÷", "pending divide"
    CheckError "8 / 0 =", 0
    Keys "CE 2 ="
    AssertTrue number = 4 And warning = "", "division recovery"
    CheckError "9 sign root", -9
    Keys "sign root"
    AssertTrue number = 3 And warning = "", "domain recovery"
    CheckError "1 0 ^ 1 0 1 =", 101
    Keys "back ="
    AssertTrue number = 1E+10 And warning = "", "power recovery"
    CheckError "9 0 tan", 90
    CheckError "2 7 0 tan", 270
    CheckError "RAD pi / 2 = tan", 2*Atn(1)
    CheckError "7 0 fact", 70
    CheckError "1 sign fact", -1
    CheckError "1 . 5 fact", 1.5
    CheckError "0 recip", 0
    CheckError "0 ln", 0
    CheckError "2 asin", 2
    CheckError "3 sign ^ . 5 =", 0.5
    CheckError "0 ^ 0 =", 0
    CheckError "1 0 0 0 exp", 1000
    CheckError "1 0 ^ 1 0 0 sign = square", 1E-100
    CheckResult "6 9 fact", 1.711224524281413E+98
    AssertTrue InStr(Readout(), "E") > 0, "scientific notation"
    Print #1, "Checks"; total; " failures"; failures
    If failures = 0 Then Print #1, "PASS"
    Close #1
    Exit Sub
Unexpected:
    Print #1, "Unexpected error "; Err; Error$; " at "; Erl
    Close #1
End Sub

Sub Keys(ByVal sequence As String)
    Dim key As Variant
    For Each key In Split(sequence, " ")
        Press CStr(key)
    Next key
End Sub

Sub CheckResult(ByVal sequence As String, ByVal expected As Double)
    ResetEngine
    Keys sequence
    AssertTrue warning = "" And Near(number, expected), sequence
End Sub

Sub CheckError(ByVal sequence As String, ByVal expected As Double)
    ResetEngine
    Keys sequence
    AssertTrue warning <> "" And Near(number, expected), sequence
End Sub

Function Near(ByVal x As Double, ByVal y As Double) As Boolean
    Near = Abs(x-y) <= Abs(y) * 1E-13
End Function

Sub AssertTrue(ByVal ok As Boolean, ByVal label As String)
    total = total + 1
    If Not ok Then
        failures = failures + 1
        Print #1, "FAILED "; label; " got "; number; " "; warning
    End If
End Sub
