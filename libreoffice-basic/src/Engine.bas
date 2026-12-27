Option Explicit

' The displayed entry and the saved left-hand register are independent.
Public number As Double, entry As String, expression As String
Public pending As String, angle As String, warning As String
Private register As Double, history As String, waiting As Boolean
Private Const maxValue = 1E+100
Private Const minValue = 1E-100

Private Function circlePi() As Double
    circlePi = 4 * Atn(1)
End Function

Sub ResetEngine()
    angle = "DEG"
    Press "AC"
End Sub

Function Render(ByVal n As Double) As String
    If n = 0 Then
        Render = "0"
    ElseIf Abs(n) >= 1E+12 Or Abs(n) < 0.000001 Then
        Render = Format(n, "0.##########E+00")
    Else
        Render = Format(n, "0." & String(11 - Int(Log(Abs(n))/Log(10)), "#"))
    End If
End Function

Function Readout() As String
    If entry = "" Then
        Readout = Render(number)
    Else
        Readout = entry
    End If
End Function

Function Symbol(ByVal op As String) As String
    Select Case op
    Case "*"
        Symbol = "×"
    Case "/"
        Symbol = "÷"
    Case "-"
        Symbol = "−"
    Case Else
        Symbol = op
    End Select
End Function

Function FormulaText() As String
    If pending = "" Then
        FormulaText = expression
    Else
        FormulaText = history & " " & Symbol(pending)
        If Not waiting Then FormulaText = FormulaText & " " & expression
    End If
End Function

Private Function WithinLimits(ByVal n As Double) As Boolean
    If Not (Abs(n) <= maxValue) Then
        warning = "Overflow   ·   Limit is 10¹⁰⁰"
    ElseIf n <> 0 And Abs(n) < minValue Then
        warning = "Underflow   ·   Below 10⁻¹⁰⁰"
    Else
        WithinLimits = True
    End If
End Function

Private Function Combine(ByVal a As Double, ByVal op As String, ByVal b As Double) As Double
    Select Case op
    Case "+"
        Combine = a + b
    Case "-"
        Combine = a - b
    Case "*"
        Combine = a * b
    Case "/"
        If b = 0 Then
            warning = "Cannot divide by zero"
        Else
            Combine = a / b
        End If
    Case "^"
        If a = 0 And b <= 0 Then
            warning = "Zero needs a positive exponent"
        ElseIf a < 0 And b <> Fix(b) Then
            warning = "Use an integer exponent for negative bases"
        ElseIf a = 0 Then
            Combine = 0
        ElseIf b * Log(Abs(a)) > 231 Then
            warning = "Power exceeds range"
        ElseIf b * Log(Abs(a)) < -231 Then
            warning = "Power below range"
        Else
            Combine = a ^ b
        End If
    End Select
End Function

Private Function Unary(ByVal op As String, ByVal x As Double) As Double
    Dim r As Double, factor As Double, k As Integer, quarterTurns As Double
    factor = 1
    If angle = "DEG" Then factor = circlePi / 180
    Select Case op
    Case "square"
        r = x * x
    Case "root"
        If x < 0 Then
            warning = "Square root needs a nonnegative value"
        Else
            r = Sqr(x)
        End If
    Case "recip"
        r = Combine(1, "/", x)
    Case "fact"
        If x < 0 Or x <> Fix(x) Then
            warning = "Factorial needs a whole number ≥ 0"
        ElseIf x > 69 Then
            warning = "Overflow   ·   Factorial limit is 69"
        Else
            r = 1
            For k = 2 To x
                r = r * k
            Next k
        End If
    Case "ln", "log"
        If x <= 0 Then
            warning = "Logarithms need a positive value"
        Else
            r = Log(x)
            If op = "log" Then r = r / Log(10)
        End If
    Case "exp"
        If Abs(x) > 231 Then
            warning = "Exponential outside range"
        Else
            r = Exp(x)
        End If
    Case "sin", "cos", "tan"
        If angle = "DEG" Then
            quarterTurns = x / 90
        Else
            quarterTurns = x / (circlePi / 2)
        End If
        x = x * factor
        If Abs(x) > 1000000 Then
            warning = "Reduce angle below 10⁶ radians"
        ElseIf quarterTurns = Fix(quarterTurns) Then
            ' Avoid converting exact zeros into small nonzero divisors.
            Select Case CLng(quarterTurns) Mod 4
            Case 0, 2, -2
                If op = "cos" Then r = Sgn(Cos(x))
            Case Else
                If op = "sin" Then r = Sgn(Sin(x))
                If op = "tan" Then warning = "Tangent undefined at this angle"
            End Select
        ElseIf op = "sin" Then
            r = Sin(x)
        ElseIf op = "cos" Then
            r = Cos(x)
        ElseIf Abs(Cos(x)) < 1E-12 + Abs(x)*2E-16 Then
            warning = "Tangent undefined at this angle"
        Else
            r = Tan(x)
        End If
    Case "asin", "acos"
        If Abs(x) > 1 Then
            warning = "Inverse sine and cosine need −1 to 1"
        Else
            If Abs(x) = 1 Then
                r = Sgn(x) * circlePi / 2
            Else
                r = Atn(x / Sqr((1-x)*(1+x)))
            End If
            If op = "acos" Then r = circlePi / 2 - r
            r = r / factor
        End If
    Case "atan"
        r = Atn(x) / factor
    Case Else
        warning = "Unknown key"
    End Select
    Unary = r
End Function

Private Function Wrapped(ByVal op As String) As String
    Dim arg As String
    arg = expression
    If Len(arg) > 36 Then arg = Render(number)
    Select Case op
    Case "square"
        Wrapped = "(" & arg & ")²"
    Case "root"
        Wrapped = "√(" & arg & ")"
    Case "recip"
        Wrapped = "1/(" & arg & ")"
    Case "fact"
        Wrapped = "(" & arg & ")!"
    Case "sin", "cos", "tan"
        If angle = "DEG" Then arg = arg & "°"
        Wrapped = op & "(" & arg & ")"
    Case Else
        Wrapped = op & "(" & arg & ")"
    End Select
End Function

Private Sub EnterDigits(ByVal key As String)
    Dim nextEntry As String
    nextEntry = entry
    If key = "back" Then
        If nextEntry = "" Then Exit Sub
        nextEntry = Left(nextEntry, Len(nextEntry)-1)
        If nextEntry = "" Or nextEntry = "-" Then nextEntry = "0"
        If Left(nextEntry, 1) = "-" And Val(nextEntry) = 0 Then nextEntry = Mid(nextEntry, 2)
    ElseIf key = "." Then
        If InStr(nextEntry, ".") > 0 Then Exit Sub
        If nextEntry = "" Then nextEntry = "0"
        nextEntry = nextEntry & "."
    Else
        If nextEntry = "0" Then nextEntry = ""
        nextEntry = nextEntry & key
    End If
    If Len(Replace(Replace(nextEntry, ".", ""), "-", "")) > 15 Then
        warning = "Entry limit is 15 digits"
        Exit Sub
    End If
    entry = nextEntry
    number = Val(entry)
    expression = entry
    waiting = False
End Sub

Sub Press(ByVal key As String)
    On Error GoTo Failed
    Dim candidate As Double, trace As String
    warning = ""
    Select Case key
    Case "DEG", "RAD"
        angle = key
        Exit Sub
    Case "AC", "CE"
        If key = "AC" Then
            pending = ""
            history = ""
            register = 0
        End If
        entry = ""
        number = 0
        expression = "0"
    Case "0" To "9", ".", "back"
        EnterDigits key
        Exit Sub
    Case "sign"
        If number = 0 Then Exit Sub
        number = -number
        If entry <> "" Then
            If Left(entry, 1) = "-" Then
                entry = Mid(entry, 2)
            Else
                entry = "-" & entry
            End If
            expression = entry
        Else
            expression = Render(number)
        End If
    Case "pi", "e"
        number = circlePi
        expression = "π"
        If key = "e" Then
            number = Exp(1)
            expression = "e"
        End If
        entry = ""
    Case "+", "-", "*", "/", "^", "="
        If waiting Then
            If key <> "=" Then pending = key
            Exit Sub
        End If
        If pending <> "" Then
            candidate = Combine(register, pending, number)
            If warning <> "" Then Exit Sub
            If Not WithinLimits(candidate) Then Exit Sub
            trace = FormulaText()
            number = candidate
            expression = trace
        End If
        entry = ""
        pending = ""
        If key = "=" Then Exit Sub
        register = number
        history = expression
        If InStr(history, " ") Then history = "(" & history & ")"
        If Len(history) > 36 Then history = Render(register)
        pending = key
        waiting = True
        Exit Sub
    Case Else
        candidate = Unary(key, number)
        If warning <> "" Then Exit Sub
        If Not WithinLimits(candidate) Then Exit Sub
        expression = Wrapped(key)
        number = candidate
        entry = ""
    End Select
    waiting = False
    Exit Sub
Failed:
    warning = "Calculation outside numeric range"
End Sub
