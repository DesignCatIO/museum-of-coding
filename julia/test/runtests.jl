using Test
include(joinpath(@__DIR__, "..", "src", "Notebook.jl"))
using .Notebook

@testset "Grammar and exact dispatch" begin
    for (text, expected) in [
        "2+3*4"=>14, "(2+3)*4"=>20, "2^3^2"=>512, "-2^2"=>-4,
        "1e-3*1000"=>1, "−.50E+1 × (3 ÷ 2)"=>-15//2, "2^-2"=>1//4,
        "+2^(-1+3)"=>4, "0!"=>1, "5!"=>120, "3!^2"=>36,
        "inv(square(3))"=>1//9, "sqrt(4/9)"=>2//3, "0.1+0.2"=>3//10,
        "fact(5)"=>120, "2*-(-3)"=>6
    ]
        answer = calculate(text)
        @test answer isa Rational{BigInt}
        @test answer == expected
    end
    @test exact(calculate("1/3")) == "1//3"
    @test decimal(calculate("1/3")) == "0.3333333333333"
    @test decimal(calculate("-sin(0)")) == "0"
    @test occursin("e+", decimal(calculate("170!")))
    @test exact(calculate("sqrt(2)")) == ""
    @test calculate("2^.5") ≈ sqrt(2)
    @test calculate("sqrt(2)") ≈ sqrt(2)
end

@testset "Angles and transcendental functions" begin
    s = Sheet()
    for (text, expected) in [
        "sin(30)"=>0.5, "tan(45)"=>1, "asin(.5)"=>30, "acos(0)"=>90,
        "atan(1)"=>45, "cos(60)"=>0.5, "ln(e)"=>1, "log10(1000)"=>3,
        "log(1000)"=>3, "exp(1)"=>exp(1), "ln(exp(1.2))"=>1.2
    ]
        @test calculate(text, s) ≈ expected atol=1e-12
    end
    s.mode = RAD
    @test calculate("cos(π)", s) ≈ -1
    @test calculate("sin(pi/6)", s) ≈ 0.5
    @test calculate("asin(0.5)", s) ≈ π/6
    @test calculate("atan(1)", s) ≈ π/4
    @test calculate("acos(.5)", s) ≈ π/3
    @test calculate("tan(pi/4)", s) ≈ 1
    for expr in ("tan(π/2)", "tan(-3*pi/2)", "tan(5*pi/2)")
        @test_throws CalcError calculate(expr, s)
    end
end

@testset "Invalid expressions and boundaries" begin
    for text in [
        "", " ", "1;exit()", "2π", "2+3xyz", "(3", "5+2)", "1.2.3", "1e",
        "1e+", "1.0.1", "3 +", "3**4", ".", "unknown(2)", "()", "sin()",
        "Ans", "Out1", "Out", "⁷", "1/0", "0^-1", "(-3)!", "1.5!", "171!",
        "sqrt(-1)", "(-1)^.5", "inv(0)", "asin(2)", "acos(-2)", "ln(0)",
        "log10(-5)", "tan(90)", "tan(-270)", "exp(800)", "10^309", "1e309",
        "1e-324", "1e999999999999999999999", "2^4097", "sin(1e20)", "1"^257,
        "("*"("^32*"1"*")"^33, "-"^33*"1", "1^"^33*"1"
    ]
        @test_throws CalcError calculate(text)
    end
end

@testset "Immutable history and transitions" begin
    sheet = Sheet()
    edit!(sheet, "1/3")
    @test submit!(sheet)
    row = only(sheet.rows)
    @test sheet.draft == ""
    @test edit!(sheet, "*3") == "Ans*3"
    @test submit!(sheet)
    @test sheet.rows[end].value == 1
    @test edit!(sheet, "7") == "7"
    clear!(sheet)
    @test sheet.draft == ""
    sheet.mode = RAD
    edit!(sheet, recall(1) * "×3")
    @test submit!(sheet)
    @test sheet.rows[end].value == 1
    @test sheet.rows[1] === row
    @test (row.mode, row.expression, row.value) == (DEG, "1/3", 1//3)
    @test sheet.rows[end].mode == RAD
    for bad in ("1/0", "sqrt(-1)", "exp(999)", "tan(π/2)")
        count = length(sheet.rows)
        edit!(sheet, bad)
        @test !submit!(sheet)
        @test sheet.draft == bad && !isempty(sheet.error)
        @test length(sheet.rows) == count
        @test calculate("Ans", sheet) == 1
        edit!(sheet, "sqrt(1)")
        @test sheet.error == ""
        @test submit!(sheet)
    end
    edit!(sheet, "sqrt(2)")
    @test submit!(sheet)
    @test calculate("Ans", sheet) === sqrt(2)
end
