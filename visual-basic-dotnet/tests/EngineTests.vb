Option Strict On
Imports System.Globalization
Imports ControlDesk.Key

Module EngineTests
    Private ReadOnly desk As New Calculator()
    Private checks As Integer

    Private Sub Check(ok As Boolean, description As String)
        checks += 1
        If Not ok Then Throw New Exception($"{description} [{desk.Pending} {desk.Display}] {desk.Problem}")
    End Sub

    Private Sub Run(ParamArray keys As Key())
        For Each index In keys
            desk.Press(index)
        Next
    End Sub

    Private Sub Expect(expected As Double, ParamArray keys As Key())
        Run(keys)
        Dim distance = Math.Abs(desk.Value - expected)
        Check(desk.Problem = "" AndAlso distance <= 1.0E-13 * Math.Max(1.0, Math.Abs(expected)),
              $"Expected {expected}")
    End Sub

    Private Sub Reject(index As Key)
        Dim previous = desk.Value
        Dim pending = desk.Pending
        Run(index)
        Check(desk.Problem <> "" AndAlso desk.Value = previous AndAlso desk.Pending = pending, $"Reject {index}")
    End Sub

    Public Sub Main()
        CultureInfo.CurrentCulture = CultureInfo.GetCultureInfo("de-DE")
        Expect(20, Two, Plus, Three, Times, Four, Equal)
        Expect(20, Equal)
        Expect(10, Divide, Two, Equal)
        Expect(8, Two, Power, Three, Equal)
        Expect(6, Two, Plus, Times, Three, Equal)
        Expect(9, Nine, Plus, Equal)
        Expect(-0.5, Zero, Point, Point, Five, Sign)
        Check(desk.Display = "-0.5", "Invariant decimal")
        Expect(0, Back)
        Check(desk.Display = "0.", "No negative zero")
        Expect(7, AllClear, Five, Plus, Nine, ClearEntry, Two, Equal)
        Expect(3.75, One, Point, Five, Plus, Two, Point, Two, Five, Equal)
        Expect(7.5, MemoryStore, Plus, Eight, ClearEntry, MemoryRecall, Equal)
        Expect(11.25, MemoryAdd, AllClear, MemoryRecall)
        Run(MemoryClear)
        Reject(MemoryRecall)
        Expect(0.5, Three, Zero, Sin)
        Expect(30, Asin)
        Expect(60, Zero, Point, Five, Acos)
        Expect(45, One, Atan)
        Expect(1, Four, Five, Tan)
        Expect(-1, One, Eight, Zero, Cos)
        Run(Nine, Zero)
        Reject(Tan)
        desk.Degrees = False
        Expect(-1, Pi, Cos)
        Expect(Math.PI / 6, Point, Five, Asin)
        Expect(0.5, Sin)
        Expect(Math.PI / 4, One, Atan)
        Expect(Math.PI / 2, Zero, Acos)
        Reject(Tan)
        Expect(3, One, Zero, Zero, Zero, Log10)
        Expect(1, Euler, Ln)
        Expect(Math.E, Exp)
        Expect(1, Zero, Factorial)
        Expect(120, Five, Factorial)
        Expect(5, Three, Square, Plus, Four, Square, Equal, Root)
        Expect(1, Three, Reciprocal, Times, Three, Equal)
        Check(desk.Value = 1, "Retain binary precision")
        Run(Seven, Divide, Zero)
        Reject(Equal)
        Expect(3.5, Two, Equal)
        Run(Four, Sign)
        Reject(Root)
        Reject(Factorial)
        Reject(Ln)
        Expect(2, Sign, Root)
        Run(Point, Five)
        Reject(Factorial)
        Run(Two)
        Reject(Asin)
        Reject(Acos)
        Run(Zero)
        Reject(Log10)
        Reject(Reciprocal)
        Run(Two, Sign, Power, Point, Five)
        Reject(Equal)
        Expect(4, ClearEntry, Two, Equal)
        Run(One, Seven, One)
        Reject(Factorial)
        Run(Back, Zero, Factorial)
        Check(desk.Display.Contains("E+") AndAlso desk.Problem = "", "Scientific result")
        Reject(Square)
        Run(Nine, Nine, Nine)
        Reject(Exp)
        Expect(1, AllClear, One, Equal)
        Run(One, Two, Three, Four, Five, Six, Seven, Eight, Nine, Zero, One, Two, Three, Four, Five)
        Reject(Six)
        Reject(Seven)
        Expect(12345678901234.0, Back)
        Reject(Tan)
        Console.WriteLine($"{checks} engine checks passed")
    End Sub
End Module
