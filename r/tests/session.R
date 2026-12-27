source("engine.R")
source("session.R")

s <- new_session()
stopifnot(identical(s, add_observation(s)), identical(s, remove_last(s)),
          mean_operand(s) == "", is.null(s$ans))
for (input in c("2", "4", "9")) {
    before <- s$sample
    s <- submit(s, input)
    stopifnot(s$committed, identical(before, s$sample))
    s <- add_observation(s)
}
stopifnot(identical(s$sample, c(2, 4, 9)), calculate(mean_operand(s)) == 5)
s <- remove_last(s)
stopifnot(identical(s$sample, c(2, 4)), calculate(mean_operand(s)) == 3,
          s$count == 3L, s$ans == 9)
stopifnot(identical(add_observation(editing(s))$sample, s$sample))
for (input in c("1/0", "sqrt(-1)", "1+", "exp(999)", "tan(90)")) {
    bad <- submit(s, input)
    stopifnot(!bad$committed, nzchar(bad$error), bad$ans == 9, bad$count == s$count,
              identical(s$sample, add_observation(bad)$sample))
    recovered <- submit(bad, "Ans+1")
    stopifnot(is.null(recovered$error), recovered$ans == 10, recovered$committed)
}

s <- submit(s, "1/3")
stopifnot(prefix_for(s, "3") == "", prefix_for(s, "*") == "Ans",
          prefix_for(editing(s), "-") == "",
          submit(s, paste0(prefix_for(s, "*"), "*3"))$ans == 1)
negative <- add_observation(submit(new_session(), "-1/3"))
stopifnot(calculate(mean_operand(negative)) == negative$ans,
          calculate(paste0(mean_operand(negative), "^2")) > 0)
cat("Session tests passed\n")
