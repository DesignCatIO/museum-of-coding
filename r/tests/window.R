stopifnot(Sys.getenv("DISPLAY") == Sys.getenv("R_TEST_DISPLAY"),
          nzchar(Sys.getenv("DISPLAY")), nzchar(Sys.getenv("DBUS_SESSION_BUS_ADDRESS")),
          !nzchar(Sys.getenv("WAYLAND_DISPLAY")), !nzchar(Sys.getenv("WAYLAND_SOCKET")))
source("engine.R")
source("session.R")
source("window.R")
stopifnot(tclvalue(tcl("tk", "windowingsystem")) == "x11")

check_window <- function() {
    app <- open_workbench()
    on.exit(tkdestroy(app$window))
    tcl("update")
    tkfocus("-force", app$input)
    tcl("update")
    key <- function(name) tkevent.generate(app$input, paste0("<KeyPress-", name, ">"))
    click <- function(...) {
        for (name in c(...)) tkinvoke(app$keys[[name]])
    }
    status <- function() tclvalue(tkcget(app$status, "-text"))
    input <- function() tclvalue(tkget(app$input))
    output <- function() tclvalue(tkget(app$output, "1.0", "end"))
    info <- function(w, attr) as.integer(tkwinfo(attr, w))
    width <- info(app$window, "width")
    height <- info(app$window, "height")
    stopifnot(as.integer(tkwm.minsize(app$window)) == c(width, height))
    for (widget in c(app$keys, app$actions, app$modes, list(app$input, app$stats))) {
        stopifnot(info(widget, "ismapped") == 1,
                  info(widget, "width") >= info(widget, "reqwidth"),
                  info(widget, "height") >= info(widget, "reqheight"),
                  info(widget, "rootx") + info(widget, "width") <= width,
                  info(widget, "rooty") + info(widget, "height") <= height)
    }
    stopifnot(tclvalue(tkfocus()) == app$input$ID)
    for (n in c("2", "4", "9")) {
        key(n)
        key("Return")
        tkinvoke(app$actions$add)
    }
    stopifnot(identical(app$session()$sample, c(2, 4, 9)),
              grepl("mean = 5", tclvalue(tkcget(app$stats, "-text"))))
    tkinvoke(app$actions$remove)
    click("Insert mean", "×", "2", "=")
    stopifnot(app$session()$ans == 6)
    key("slash")
    key("0")
    key("Return")
    tkinvoke(app$actions$add)
    stopifnot(input() == "Ans/0", status() == "Division by zero",
              identical(app$session()$sample, c(2, 4)), app$session()$ans == 6)
    click("⌫", "3")
    key("Return")
    stopifnot(status() == "", app$session()$ans == 2, app$session()$count == 5)
    tkinvoke(app$modes$RAD)
    click("cos", "π", ")", "=")
    stopifnot(app$session()$ans == -1, grepl("# RAD\n[6] -1", output(), fixed = TRUE))
    tkinvoke(app$modes$DEG)
    click("sin", "3", "0", ")", "=")
    stopifnot(abs(app$session()$ans - .5) < 1e-12)
    key("1")
    key("2")
    key("Left")
    key("BackSpace")
    stopifnot(input() == "2")
    key("Escape")
    tkinsert(app$input, 0, strrep("1", 513))
    stopifnot(input() == "", nzchar(status()))
    click("Clear", "1", "0", "xʸ", "3", "0", "0", "=")
    stopifnot(grepl("[8] 1e+300", output(), fixed = TRUE))
    tcl("update")
    stopifnot(tclvalue(tkfocus()) == app$input$ID)
    cat("Tk tests passed at", width, "x", height, "\n")

    # Use the measured button centers to exercise the launcher with xdotool.
    center <- function(w) c(info(w, "rootx") + info(w, "width") %/% 2,
                            info(w, "rooty") + info(w, "height") %/% 2)
    cat(center(app$modes$RAD), center(app$keys[["⌫"]]), center(app$actions$add),
        "\n", file = file.path(Sys.getenv("XDG_RUNTIME_DIR"), "coordinates"))
}
check_window()
