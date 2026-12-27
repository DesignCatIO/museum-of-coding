Option Strict On
Imports System.Globalization

' The enum values are the indices of the command button array.
Public Enum Key
    Zero
    One
    Two
    Three
    Four
    Five
    Six
    Seven
    Eight
    Nine
    Point
    Sign
    Back
    ClearEntry
    AllClear
    Plus
    Minus
    Times
    Divide
    Power
    Equal
    Square
    Root
    Reciprocal
    Factorial
    Pi
    Euler
    Ln
    Log10
    Exp
    Sin
    Cos
    Tan
    Asin
    Acos
    Atan
    MemoryClear
    MemoryRecall
    MemoryStore
    MemoryAdd
End Enum

Public Class Calculator
    Private Shared ReadOnly Invariant As CultureInfo = CultureInfo.InvariantCulture
    Private Shared ReadOnly Symbols As String() = {"+", "−", "×", "÷", "^"}
    Private Const LimitMessage As String = "15 digits maximum"
    Private entry As String
    Private accumulator As Double
    Private operation As Key?
    Private waiting As Boolean

    Public Property Degrees As Boolean = True
    Public Property Value As Double
        Get
            Return _number
        End Get
        Private Set(number As Double)
            If Double.IsNaN(number) Then Throw New ArithmeticException("Outside real domain")
            If Not Double.IsFinite(number) Then Throw New ArithmeticException("Overflow")
            _number = If(number = 0, 0.0, number)
        End Set
    End Property
    Private _number As Double
    Private stored As Double?
    Private diagnostic As String = ""

    Public ReadOnly Property Problem As String
        Get
            Return diagnostic
        End Get
    End Property
    Public ReadOnly Property Display As String
        Get
            Return If(entry, FormatValue(Value))
        End Get
    End Property
    Public ReadOnly Property Pending As String
        Get
            If Not operation.HasValue Then Return ""
            Return FormatValue(accumulator) & " " & Symbols(operation.Value - Key.Plus)
        End Get
    End Property
    Public ReadOnly Property Memory As String
        Get
            Return If(stored.HasValue, FormatValue(stored.Value), "—")
        End Get
    End Property

    Private Shared Function FormatValue(x As Double) As String
        Return x.ToString("G14", Invariant)
    End Function

    Private Sub Edit(text As String)
        If text = "" OrElse text = "-" Then text = "0"
        If text.TrimStart("-"c).Replace(".", "").Length > 15 Then
            Throw New ArithmeticException(LimitMessage)
        End If
        Value = Double.Parse(text, NumberStyles.Float, Invariant)
        entry = If(Value = 0, text.TrimStart("-"c), text)
        waiting = False
    End Sub

    Private Sub Result(x As Double)
        ' Validate before touching pending state or discarding the editable entry.
        Value = x
        entry = Nothing
        waiting = False
    End Sub

    Private Sub Chain(nextOperation As Key?)
        If Not waiting AndAlso operation.HasValue Then
            Select Case operation.Value
                Case Key.Plus
                    Result(accumulator + Value)
                Case Key.Minus
                    Result(accumulator - Value)
                Case Key.Times
                    Result(accumulator * Value)
                Case Key.Divide
                    If Value = 0 Then Throw New ArithmeticException("Division by zero")
                    Result(accumulator / Value)
                Case Key.Power
                    If accumulator = 0 AndAlso Value <= 0 Then Throw New ArithmeticException("Invalid zero power")
                    Result(Math.Pow(accumulator, Value))
            End Select
        End If
        operation = nextOperation
        accumulator = Value
        waiting = operation.HasValue
        entry = Nothing
    End Sub

    Private Function Radians() As Double
        ' Reduce whole turns before converting, including at the axes.
        If Not Degrees AndAlso Math.Abs(Value) > 1.0E8 Then Throw New ArithmeticException("Angle too large")
        Return If(Degrees, Math.IEEERemainder(Value, 360) * (Math.PI / 180), Value)
    End Function

    Private Function InMode(angle As Double) As Double
        Return If(Degrees, angle * (180 / Math.PI), angle)
    End Function

    Private Function Factorial() As Double
        If Value < 0 OrElse Value <> Math.Truncate(Value) Then Throw New ArithmeticException("Use whole n ≥ 0")
        If Value > 170 Then Throw New ArithmeticException("Maximum is 170!")
        Dim product = 1.0
        For i As Integer = 2 To CInt(Value)
            product *= i
        Next
        Return product
    End Function

    Public Sub Press(index As Key)
        Dim correcting = diagnostic <> "" AndAlso diagnostic <> LimitMessage
        diagnostic = ""
        Try
            Select Case index
                Case Key.Zero To Key.Nine
                    Dim digit = CInt(index).ToString(Invariant)
                    If entry = "0" OrElse correcting Then
                        Edit(digit)
                    Else
                        Edit(entry & digit)
                    End If
                Case Key.Point
                    If entry Is Nothing OrElse correcting Then
                        Edit("0.")
                    ElseIf Not entry.Contains("."c) Then
                        Edit(entry & ".")
                    End If
                Case Key.Sign
                    If entry Is Nothing OrElse Value = 0 Then
                        Result(-Value)
                    Else
                        Edit(If(entry.StartsWith("-"c), entry.Substring(1), "-" & entry))
                    End If
                Case Key.Back
                    If entry IsNot Nothing Then Edit(entry.Substring(0, entry.Length - 1))
                Case Key.ClearEntry
                    Edit("0")
                Case Key.AllClear
                    operation = Nothing
                    Edit("0")
                Case Key.Plus To Key.Power
                    Chain(index)
                Case Key.Equal
                    Chain(Nothing)
                Case Key.Square
                    Result(Value * Value)
                Case Key.Root
                    Result(Math.Sqrt(Value))
                Case Key.Reciprocal
                    If Value = 0 Then Throw New ArithmeticException("Division by zero")
                    Result(1 / Value)
                Case Key.Factorial
                    Result(Factorial())
                Case Key.Pi
                    Result(Math.PI)
                Case Key.Euler
                    Result(Math.E)
                Case Key.Ln, Key.Log10
                    If Value <= 0 Then Throw New ArithmeticException("Log requires x > 0")
                    Result(If(index = Key.Ln, Math.Log(Value), Math.Log10(Value)))
                Case Key.Exp
                    Result(Math.Exp(Value))
                Case Key.Sin
                    Result(Math.Sin(Radians()))
                Case Key.Cos
                    Result(Math.Cos(Radians()))
                Case Key.Tan
                    Dim angle = Radians()
                    If Math.Abs(Math.Cos(angle)) <= 1.0E-14 * Math.Max(1.0, Math.Abs(angle)) Then
                        Throw New ArithmeticException("Tangent undefined")
                    End If
                    Result(Math.Tan(angle))
                Case Key.Asin
                    Result(InMode(Math.Asin(Value)))
                Case Key.Acos
                    Result(InMode(Math.Acos(Value)))
                Case Key.Atan
                    Result(InMode(Math.Atan(Value)))
                Case Key.MemoryStore
                    stored = Value
                Case Key.MemoryRecall
                    If Not stored.HasValue Then Throw New ArithmeticException("Memory empty")
                    Result(stored.Value)
                Case Key.MemoryClear
                    stored = Nothing
                Case Key.MemoryAdd
                    Dim sum = stored.GetValueOrDefault() + Value
                    If Not Double.IsFinite(sum) Then Throw New ArithmeticException("Memory overflow")
                    stored = sum
            End Select
        Catch ex As ArithmeticException
            diagnostic = ex.Message
        End Try
    End Sub
End Class
