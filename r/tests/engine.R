source("engine.R")
near <- function(actual, expected)
    stopifnot(isTRUE(all.equal(actual, expected, tolerance = 1e-12)))
fails <- function(expr) stopifnot(inherits(try(expr, silent = TRUE), "try-error"))

cases <- c("2+3*4" = 14, "(2+3)*4" = 20, "2^3^2" = 512, "-2^2" = -4,
           "1e-3*1000" = 1, "+.5E+1" = 5, "2^-2" = .25, "3--2" = 5,
           "10-4-1" = 5, "8/2*2" = 8, " 2. × 6 ÷ 3 − 4 " = 0,
           "sin(30)" = .5, "cos(180)" = -1, "asin(0.5)" = 30, "tan(45)" = 1,
           "acos(0)" = 90, "atan(1)" = 45, "log10(1000)" = 3, "ln(e)" = 1,
           "exp(1)" = exp(1), "0!" = 1, "5!" = 120, "fact(5)" = 120,
           "2^3!" = 64, "square(sqrt(3)) + inv(2)" = 3.5)
for (input in names(cases)) near(calculate(input), cases[[input]])
near(calculate("cos(π)", "RAD"), -1)
near(calculate("sin(pi / 2)", "RAD"), 1)
near(calculate("asin(.5)", "RAD"), pi / 6)
near(calculate("tan(pi/4)", "RAD"), 1)
near(calculate("Ans*3", ans = 1 / 3), 1)
stopifnot(identical(display_number(calculate("-0")), "0"))
for (input in c("", " ", "1+2foo", "(1", "1)", "1..3", ".", "1+", "e3",
                ".5e-", "2 3", "2pi", "sin()", "3;4", "x<-2", "system(1)",
                "Ans", "1/0", "inv(0)", "ln(0)", "sqrt(-1)", "log10(-1)",
                "asin(1.1)", "acos(-2)", "(-1)!", "fact(.5)", "171!", "0^-1",
                "(-1)^.5", "1e333", "exp(1000)", "1e308*2", "tan(90)",
                "tan(-270)", "sin(1e20)", strrep("1", 513),
                paste0(strrep("(", 33), "1", strrep(")", 33)),
                paste0(strrep("-", 33), "1"), paste0(strrep("2^", 33), "1")))
    fails(calculate(input))
fails(calculate("tan(3*pi/2)", "RAD"))
for (bad in list(1:2, numeric(), NA, NaN, Inf, "1", matrix(1)))
    fails(calculate("Ans", ans = bad))
near(calculate(paste0(strrep("(", 32), "1", strrep(")", 32))), 1)
near(calculate(paste0(strrep("1+", 255), "1 ")), 256)
cat("Engine tests passed\n")
