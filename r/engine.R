max_input <- 512L
max_depth <- 32L

reject <- function(...) stop(..., call. = FALSE)

scalar <- function(x) {
    if (!is.numeric(x) || length(x) != 1L || !is.null(dim(x)) || !is.finite(x))
        reject("Number outside the finite range")
    if (x == 0) 0 else as.double(x)
}

display_number <- function(x) sprintf("%.12g", scalar(x))

tokens <- function(text) {
    if (!is.character(text) || length(text) != 1L || is.na(text))
        reject("Enter one expression")
    if (nchar(text) > max_input) reject("Limit is ", max_input, " characters")
    text <- chartr("−×÷", "-*/", text)
    number <- "(?:[0-9]+(?:[.][0-9]*)?|[.][0-9]+)(?:[Ee][+-]?[0-9]+)?"
    # The last alternative preserves every stray non-whitespace character.
    pattern <- paste0(number, "|[a-zA-Z][a-zA-Z0-9]*|\\S")
    match <- gregexpr(pattern, text, perl = TRUE)
    c(regmatches(text, match)[[1L]], "")
}

divide <- function(x, y) {
    if (y == 0) reject("Division by zero")
    x / y
}

binary <- function(op, x, y) {
    scalar(switch(op,
        "+" = x + y, "-" = x - y, "*" = x * y, "/" = divide(x, y),
        "^" = {
            if (x < 0 && y != trunc(y)) reject("Negative base needs an integer power")
            if (x == 0 && y <= 0) reject("Zero needs a positive power")
            x ^ y
        }
    ))
}

trig <- function(name, x, mode) {
    half_turns <- x / if (mode == "DEG") 180 else pi
    if (abs(half_turns) > 1e9) reject("Angle exceeds one billion half-turns")
    if (name == "tan") {
        pole <- floor(half_turns) + 0.5
        tolerance <- 4 * .Machine$double.eps * max(1, abs(half_turns))
        if (abs(half_turns - pole) <= tolerance)
            reject("Tangent undefined at an odd quarter-turn")
    }
    if (mode == "DEG")
        switch(name, sin = sinpi(half_turns), cos = cospi(half_turns), tan = tanpi(half_turns))
    else
        switch(name, sin = sin(x), cos = cos(x), tan = tan(x))
}

unary <- function(name, x, mode) {
    scalar(switch(name,
        square = x * x,
        sqrt = {
            if (x < 0) reject("Square root needs a nonnegative number")
            sqrt(x)
        },
        inv = divide(1, x),
        fact = {
            if (x < 0 || trunc(x) != x || x > 170)
                reject("Factorial needs an integer from 0 to 170")
            factorial(x)
        },
        ln = , log10 = {
            if (x <= 0) reject("Logarithm needs a positive number")
            if (name == "ln") log(x) else log10(x)
        },
        exp = exp(x),
        sin = , cos = , tan = trig(name, x, mode),
        asin = , acos = , atan = {
            if (name != "atan" && abs(x) > 1) reject("Input must be between -1 and 1")
            radians <- switch(name, asin = asin(x), acos = acos(x), atan = atan(x))
            if (mode == "DEG") radians * (180 / pi) else radians
        },
        reject("Unknown function")
    ))
}

calculate <- function(text, mode = "DEG", ans = NULL) {
    if (!identical(mode, "DEG") && !identical(mode, "RAD")) reject("Unknown mode")
    stream <- tokens(text)
    pos <- 1L
    peek <- function() stream[[pos]]
    take <- function() {
        token <- peek()
        pos <<- pos + 1L
        token
    }
    group <- function(depth) {
        value <- expression_at(1L, depth + 1L)
        if (take() != ")") reject("Missing closing parenthesis")
        value
    }

    # Precedence climbing. A prefix sign accepts a power on its right.
    precedence <- c("+" = 1L, "-" = 1L, "*" = 2L, "/" = 2L, "^" = 3L)
    expression_at <- function(min_precedence, depth) {
        if (depth > max_depth) reject("Expression nested too deeply")
        token <- take()
        if (token %in% c("-", "+")) {
            value <- expression_at(3L, depth + 1L)
            if (token == "-") value <- -value
        } else if (token == "(") {
            value <- group(depth)
        } else if (grepl("^[0-9.]", token) && token != ".") {
            value <- scalar(as.numeric(token))
        } else if (token %in% c("pi", "π")) {
            value <- pi
        } else if (token == "e") {
            value <- exp(1)
        } else if (token == "Ans") {
            if (is.null(ans)) reject("Evaluate a result before using Ans")
            value <- scalar(ans)
        } else if (grepl("^[A-Za-z]", token) && peek() == "(") {
            take()
            argument <- group(depth)
            value <- unary(token, argument, mode)
        } else {
            reject("Expected a number, constant or function")
        }
        while (peek() == "!") {
            take()
            value <- unary("fact", value, mode)
        }
        while (peek() %in% names(precedence)) {
            op <- peek()
            level <- precedence[[op]]
            if (level < min_precedence) break
            take()
            # Only powers can take a right operand of equal precedence.
            rhs <- expression_at(level + (op != "^"), depth + 1L)
            value <- binary(op, value, rhs)
        }
        value
    }

    result <- expression_at(1L, 0L)
    if (peek() != "") reject("Unexpected input after expression")
    scalar(result)
}
