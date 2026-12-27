source("engine.R")
source("session.R")
source("window.R")

app <- open_workbench()
invisible(tkwait.window(app$window))
