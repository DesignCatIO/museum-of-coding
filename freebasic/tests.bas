#include "engine.bi"

dim shared as integer checks
dim shared as Calculator machine

sub feed(byval commands as string)
    while commands <> ""
        dim spaceAt as integer = instr(commands & " ", " ")
        press(machine, left(commands, spaceAt - 1))
        commands = mid(commands, spaceAt + 1)
    wend
end sub

sub check(byval ok as boolean, byval description as string)
    checks += 1
    if not ok then
        print "FAILED: "; description; "   x="; machine.x; "   "; machine.problem
        end 1
    end if
end sub

sub result(byval commands as string, byval expected as double)
    feed(commands)
    check(machine.problem = "" and abs(machine.x - expected) <= 1e-12*(1+abs(expected)), commands)
end sub

sub reject(byval commands as string, byval reason as string, byval retained as string)
    feed(commands)
    check(machine.problem = reason and readout(machine) = retained, commands)
end sub

result("2 + 3 * 4 =", 20)
result("=", 20)
result("/ 4 =", 5)
result("2 ^ 3 =", 8)
result("0 . 5 . NEG", -0.5)
result("DEL 2", -0.2)
result("AC 9 - 3 CE 4 =", 5)
result("AC 8 * / 2 =", 4)
result("AC 2 + 9 ROOT =", 5)
result("AC 2 + NEG 3 =", -1)
result("AC 3 0 SIN", 0.5)
result("AC . 5 2ND SIN", 30)
check(not machine.shifted, "shift consumed")
result("SIN", 0.5)
result("AC 0 2ND COS", 90)
result("AC 1 2ND TAN", 45)
result("AC 4 5 TAN", 1)
result("MODE PI COS", -1)
result("AC . 5 2ND SIN", piValue / 6)
result("MODE AC 1 0 0 0 LOG", 3)
result("AC e LN", 1)
result("AC 0 FACT", 1)
result("AC 5 FACT", 120)
result("AC 2 INV SQR", 0.25)
result("AC 1 / 3 = * 3 =", 1)
result("AC 0 NEG =", 0)
check(readout(machine) = "0", "clean zero")
result("AC 1 2 3 4 5 6 7 8 9 0 1 2 3", 123456789012.0)
reject("AC 7 / 0 =", "DIVIDE BY ZERO", "7")
result("2 =", 3.5)
reject("AC 9 NEG ROOT", "ROOT DOMAIN", "-9")
result("NEG ROOT", 3)
reject("AC 0 LOG", "LOG DOMAIN", "0")
reject("AC 0 INV", "DIVIDE BY ZERO", "0")
reject("AC 3 2ND SIN", "TRIG DOMAIN", "3")
reject("AC 2 NEG FACT", "INTEGER >= 0 ONLY", "-2")
reject("AC 2 . 5 FACT", "INTEGER >= 0 ONLY", "2.5")
reject("AC 1 7 1 FACT", "OVERFLOW", "171")
reject("AC 2 7 0 TAN", "TAN UNDEFINED", "270")
feed("AC MODE PI / 2 = TAN")
check(machine.problem = "TAN UNDEFINED", "radian tangent pole")
reject("AC 2 NEG ^ . 5 =", "POWER DOMAIN", "-2")
result("CE 3 =", -8)
reject("AC 9 9 9 EXP", "OVERFLOW", "999")
result("0 EXP", 1)
reject("AC 1 0 ^ 4 0 0 =", "OVERFLOW", "10")
result("2 =", 100)
reject("AC 9 9 9 NEG EXP", "UNDERFLOW", "-999")
feed("AC 1 7 0 FACT")
check(machine.problem = "" and instr(readout(machine), "E+") > 0, "large format")
print checks; " checks passed"
