library(tcltk)

open_workbench <- function() {
    s <- new_session()
    angle <- tclVar("DEG")
    paper <- "#ffffff"
    shell <- "#eceef0"
    ink <- "#192638"
    blue <- "#17569b"
    teal <- "#006353"
    muted <- "#4b5c72"
    mono <- "{DejaVu Sans Mono} 11"
    label <- "{DejaVu Sans} 10"
    bold <- "{DejaVu Sans} 10 bold"

    win <- tktoplevel(background = shell)
    tkwm.title(win, "Sample desk — R calculator")
    tkwm.withdraw(win)
    row <- function(bg = shell, pad = 0, stretch = FALSE) {
        frame <- tkframe(win, background = bg)
        tkpack(frame, fill = if (stretch) "both" else "x", expand = stretch,
               padx = 12, pady = pad)
        frame
    }

    header <- row(pad = 9)
    tkpack(tklabel(header, text = "R", bg = blue, fg = paper, padx = 7,
                   font = "{DejaVu Serif} 14 bold"), side = "left")
    tkpack(tklabel(header, text = "Sample desk", bg = shell, fg = ink,
                   font = "{DejaVu Sans} 13 bold"), side = "left", padx = 7)
    mode_keys <- list()
    for (mode in c("RAD", "DEG")) {
        radio <- tkradiobutton(header, text = mode, value = mode, variable = angle,
            indicatoron = FALSE, selectcolor = "#bed9fa", bg = "#e2e5e9",
            activebackground = "#cfe3fa", fg = ink, font = bold, width = 5,
            highlightbackground = shell, highlightcolor = blue, bd = 1,
            command = function() tkfocus(entry))
        tkpack(radio, side = "right")
        mode_keys[[mode]] <- radio
    }

    console <- row(paper, stretch = TRUE)
    out <- tktext(console, height = 8, width = 40, font = mono, bg = paper, fg = ink,
                  relief = "flat", highlightthickness = 0, padx = 10, pady = 7,
                  wrap = "char", takefocus = FALSE)
    scroll <- tkscrollbar(console, command = function(...) tkyview(out, ...))
    tkconfigure(out, yscrollcommand = function(...) tkset(scroll, ...))
    tkpack(scroll, side = "right", fill = "y")
    tkpack(out, fill = "both", expand = TRUE)
    tktag.configure(out, "command", foreground = blue)
    tktag.configure(out, "index", foreground = muted)
    tktag.configure(out, "number", foreground = teal, font = paste(mono, "bold"))
    tkinsert(out, "end", "# Evaluate with Enter or =\n# Add observation saves a result to the sample.", "index")
    tkconfigure(out, state = "disabled")

    prompt <- row(paper)
    tkpack(tklabel(prompt, text = ">", fg = blue, bg = paper, padx = 9,
                   font = "{DejaVu Sans Mono} 15 bold"), side = "left")
    entry <- tkentry(prompt, width = 30, bg = paper, fg = ink, font = "{DejaVu Sans Mono} 14",
                     relief = "flat", highlightcolor = blue, highlightbackground = "#8e9fae",
                     highlightthickness = 2, insertbackground = ink)
    tkpack(entry, fill = "x", expand = TRUE, ipady = 5, side = "left")
    status <- tklabel(row(), text = "", fg = "#9a2313", bg = shell, font = label,
                      anchor = "w", width = 1)
    tkpack(status, fill = "x", pady = 2)

    strip <- row("#dae6e8")
    stats <- tklabel(strip, text = "", font = mono, anchor = "w", width = 39, fg = "#124842",
                     bg = "#dae6e8", padx = 7, pady = 7)
    tkpack(stats, side = "left", fill = "x", expand = TRUE)
    actions <- list()
    button <- function(parent, title, run, bg = "#d9dde1", fg = ink, font = bold) {
        tkbutton(parent, text = title, command = run, bg = bg, fg = fg, font = font,
                 bd = 1, relief = "raised", highlightthickness = 1, highlightcolor = blue,
                 activebackground = "#c2d8ef", activeforeground = ink,
                 disabledforeground = "#677280", highlightbackground = tkcget(parent, "-bg"),
                 padx = 5, pady = 5)
    }
    actions$remove <- button(strip, "Remove last", function() {
        s <<- remove_last(s)
        refresh()
        tkfocus(entry)
    })
    actions$add <- button(strip, "Add observation", function() {
        s <<- add_observation(s)
        refresh()
        tkfocus(entry)
    }, bg = "#bedcd6", fg = "#004e40")
    tkpack(actions$remove, actions$add, side = "right", padx = 2, pady = 4)

    refresh <- function() {
        n <- length(s$sample)
        avg <- if (n) display_number(mean(s$sample)) else "—"
        tkconfigure(stats, text = paste0("n = ", n, "   mean = ", avg))
        tkconfigure(actions$remove, state = if (n) "normal" else "disabled")
        tkconfigure(keys[["Insert mean"]], state = if (n) "normal" else "disabled")
        tkconfigure(actions$add, state = if (s$committed) "normal" else "disabled")
        tkconfigure(status, text = if (is.null(s$error)) "" else s$error)
    }
    write_result <- function(text) {
        tkconfigure(out, state = "normal")
        if (s$count == 1L) tkdelete(out, "1.0", "end")
        if (s$count > 1L) tkinsert(out, "end", "\n")
        tkinsert(out, "end", paste0("> ", text), "command",
                 paste0("  # ", tclvalue(angle), "\n[", s$count, "] "), "index",
                 display_number(s$ans), "number")
        tkconfigure(out, state = "disabled")
        tksee(out, "end")
    }

    evaluate <- function() {
        text <- tclvalue(tkget(entry))
        result <- submit(s, text, tclvalue(angle))
        if (result$committed) tkdelete(entry, 0, "end")
        s <<- result
        if (s$committed) write_result(text)
        refresh()
        tkfocus(entry)
    }
    clear <- function() {
        tkdelete(entry, 0, "end")
        s <<- editing(s)
        refresh()
        tkfocus(entry)
    }
    press <- function(key) {
        tkfocus(entry)
        if (key == "=") return(evaluate())
        if (key == "Clear") return(clear())
        if (key == "⌫") return(tkevent.generate(entry, "<BackSpace>"))
        part <- switch(key, "Insert mean" = mean_operand(s), "x²" = "square(",
            "√x" = "sqrt(", "1/x" = "inv(", "x!" = "!", "xʸ" = "^",
            "sin" = , "cos" = , "tan" = , "asin" = , "acos" = , "atan" = ,
            "ln" = , "log10" = , "exp" = paste0(key, "("), key)
        if (as.logical(tkselection.present(entry)))
            tkdelete(entry, "sel.first", "sel.last")
        tkinsert(entry, "insert", paste0(prefix_for(s, part), part))
        tkxview(entry, "insert")
    }

    pad <- row(pad = 9)
    layout <- rbind(
        c("sin",  "cos",  "tan", "xʸ",  "(", ")", "⌫", "Clear"),
        c("asin", "acos", "atan","x²",  "7", "8", "9", "÷"),
        c("ln",   "log10","exp", "√x",  "4", "5", "6", "×"),
        c("π",    "e",    "x!",  "1/x", "1", "2", "3", "−"),
        c("Ans",  "Insert mean", "", "E", "0", ".", "=", "+")
    )
    keys <- list()
    callback <- function(key) {
        force(key)
        function() press(key)
    }
    for (col in seq_len(ncol(layout))) {
        tkgrid.columnconfigure(pad, col - 1L, weight = 1, uniform = "key")
        for (i in seq_len(nrow(layout))) {
            key <- layout[i, col]
            if (!nzchar(key)) next
            digit <- key %in% c(0:9, ".")
            operation <- key %in% c("+", "−", "×", "÷", "xʸ")
            bg <- if (key == "=") blue else if (digit) "#fafbfc" else
                if (operation) "#cadcf1" else "#d9dde1"
            fg <- switch(key, "=" = paper, "Clear" = "#912312", ink)
            font <- if (digit || operation || key == "=") "{DejaVu Sans} 13 bold" else bold
            widget <- button(pad, key, callback(key), bg, fg, font)
            keys[[key]] <- widget
            tkgrid(widget, row = i - 1L, column = col - 1L,
                   columnspan = if (key == "Insert mean") 2L else 1L,
                   sticky = "nsew", padx = 1, pady = 1, ipady = 3)
        }
    }

    # Native Entry bindings still insert the actual character and handle edits.
    tkbind(entry, "<KeyPress>", function(A) {
        prefix <- prefix_for(s, A)
        if (nzchar(prefix)) tkinsert(entry, 0, prefix)
    })
    tkconfigure(entry, validate = "key", validatecommand = function(P) {
        if (nchar(P) > max_input) {
            s <<- editing(s)
            refresh()
            tkconfigure(status, text = paste("Limit is", max_input, "characters"))
            return(as.tclObj(0L))
        }
        s <<- editing(s)
        refresh()
        as.tclObj(1L)
    })
    tkbind(entry, "<Return>", evaluate)
    tkbind(entry, "<KP_Enter>", evaluate)
    tkbind(win, "<Escape>", clear)
    tkbind(win, "<Control-q>", function() tkdestroy(win))
    refresh()
    tcl("update", "idletasks")
    tkwm.minsize(win, tkwinfo("reqwidth", win), tkwinfo("reqheight", win))
    tkwm.deiconify(win)
    tkfocus(entry)
    list(window = win, input = entry, output = out, keys = keys, actions = actions,
         modes = mode_keys, stats = stats, status = status, session = function() s)
}
