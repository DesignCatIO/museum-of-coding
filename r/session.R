new_session <- function() {
    list(ans = NULL, committed = FALSE, error = NULL, count = 0L, sample = numeric())
}

editing <- function(session) {
    session$committed <- FALSE
    session$error <- NULL
    session
}

submit <- function(session, text, mode = "DEG") {
    session <- editing(session)
    result <- tryCatch(calculate(text, mode, session$ans), error = identity)
    if (inherits(result, "error")) {
        session$error <- conditionMessage(result)
    } else {
        session$ans <- result
        session$committed <- TRUE
        session$count <- session$count + 1L
    }
    session
}

prefix_for <- function(session, token) {
    if (session$committed && token %in% c("+", "-", "*", "/", "^", "−", "×", "÷", "!"))
        "Ans"
    else ""
}

add_observation <- function(session) {
    if (session$committed)
        session$sample <- c(session$sample, scalar(session$ans))
    session
}

remove_last <- function(session) {
    n <- length(session$sample)
    if (n) session$sample <- session$sample[-n]
    session
}

mean_operand <- function(session) {
    if (!length(session$sample)) return("")
    # Group the literal so a negative mean binds before exponentiation.
    sprintf("(%.17g)", scalar(mean(session$sample)))
}
