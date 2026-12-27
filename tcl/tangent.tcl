#!/usr/bin/env wish8.6
package require Tk 8.6
source -encoding utf-8 [file join [file dirname [info script]] engine.tcl]

namespace eval ui {
    variable case #d9d8ce
    variable ink #1a3342
    variable glass #dce5ce
    variable colors {
        digit {#fbfaf3 #ffffff #182834}
        math  {#c2d1db #d6e3ed #132e45}
        op    {#386176 #467790 #ffffff}
        clear {#b04c32 #c95b3f #ffffff}
        enter {#106559 #198274 #ffffff}
        aux   {#e9e7dc #f9f8ef #293840}
    }
    variable keys
}

proc ui::refresh {} {
    variable ink
    variable readout
    variable trail
    variable stored
    variable marker
    set readout [calc::display]
    set trail [calc::pending]
    set marker ""
    set stored "Empty"
    if {$calc::memory ne ""} {
        set marker M
        set stored [calc::number $calc::memory]
    }
    if {$calc::s(problem) ne ""} {
        set trail "Error • $calc::s(problem)"
        .lcd.trail configure -fg #932d18
        .lcd.value configure -fg #932d18
    } else {
        .lcd.trail configure -fg $ink
        .lcd.value configure -fg #14291e
    }
}

proc ui::press {key} {
    variable keys
    focus $keys($key)
    calc::press $key
    refresh
}

proc ui::memory {} {
    variable case
    variable ink
    if {[winfo exists .mem]} {
        wm deiconify .mem
        raise .mem
        focus .mem.recall
        return
    }
    toplevel .mem -bg $case -padx 10 -pady 10
    wm title .mem "Tangent • Memory"
    wm transient .mem .
    wm resizable .mem 0 0
    label .mem.note -text "Double-click the value to recall" -fg $ink
    label .mem.value -textvariable ::ui::stored -width 20 -anchor e -padx 8 -pady 6 \
        -relief sunken -bd 2 -bg #fbfaf3 -font TkFixedFont -cursor hand2
    bind .mem.value <Double-Button-1> [list ui::press MR]
    button .mem.recall -text Recall -command [list ui::press MR]
    button .mem.close -text Close -command [list destroy .mem]
    grid .mem.note -columnspan 2 -sticky w
    grid .mem.value -columnspan 2 -sticky ew -pady 6
    grid .mem.recall .mem.close -sticky ew
    grid columnconfigure .mem {0 1} -weight 1 -uniform actions
    bind .mem <Escape> [list destroy .mem]
    focus .mem.recall
}

proc ui::buttonFor {parent key caption style} {
    variable keys
    variable colors
    lassign [dict get $colors $style] base active fg
    set w $parent.k[llength [winfo children $parent]]
    set keys($key) $w
    set command [list ui::press $key]
    if {$key eq "memory"} {set command [list ui::memory]}
    button $w -text $caption -command $command -fg $fg -bg $base \
        -activebackground $active -activeforeground $fg -padx 5 -pady 4 \
        -font [dict get {digit Number op Number math Key aux Key enter Number clear Key} $style]
    return $w
}

proc ui::build {} {
    variable case
    variable ink
    variable glass
    wm title . "Tangent • Scientific calculator"
    tk appname Tangent
    . configure -bg $case -padx 10 -pady 8
    option add *background $case
    option add *highlightBackground $case
    option add *highlightColor #125b99
    option add *Button.highlightThickness 2
    option add *Button.borderWidth 2
    option add *Button.takeFocus 1
    foreach {name base size} {Brand TkDefaultFont 14 Key TkDefaultFont 10
                              Number TkDefaultFont 12 Display TkFixedFont 23} {
        font create $name {*}[font actual $base] -size $size -weight bold
    }

    frame .badge
    canvas .badge.mark -width 36 -height 22 -highlightthickness 0 -bg $ink
    .badge.mark create line 3 11 33 11 -fill #799095
    .badge.mark create line 3 11 10 -4 18 11 26 26 33 11 -smooth 1 -width 2 -fill #ffe6aa
    label .badge.name -text Tangent -font Brand -fg $ink
    frame .badge.rule -relief groove -bd 2 -height 4
    label .badge.model -text "TK-86" -font TkFixedFont -fg $ink
    grid .badge.mark .badge.name .badge.rule .badge.model -padx 3
    grid .badge.rule -sticky ew
    grid columnconfigure .badge 2 -weight 1
    grid .badge -sticky ew -pady {0 6}

    frame .lcd -relief sunken -bd 3 -padx 8 -pady 4 -bg $glass
    label .lcd.marker -textvariable ::ui::marker -font Key -fg #215746 -bg $glass
    label .lcd.trail -textvariable ::ui::trail -font TkFixedFont -width 1 -anchor e -bg $glass
    label .lcd.value -textvariable ::ui::readout -font Display -width 20 -anchor e -bg $glass
    grid .lcd.marker .lcd.trail -sticky ew
    grid .lcd.value -columnspan 2 -sticky ew
    grid columnconfigure .lcd 1 -weight 1
    grid .lcd -sticky ew -padx 2

    frame .tools
    frame .tools.angle -relief groove -bd 2
    foreach mode {DEG RAD} {
        radiobutton .tools.angle.[string tolower $mode] -text $mode -value $mode -variable ::calc::mode \
            -font Key -fg $ink -activeforeground $ink -selectcolor white -takefocus 1
    }
    grid .tools.angle.deg .tools.angle.rad -padx 2
    grid .tools.angle -row 0 -column 0 -padx {2 6} -sticky nsew
    set col 0
    foreach {key label} {MS MS MR MR MC MC memory Memory…} {
        grid [buttonFor .tools $key $label aux] -column [incr col] -row 0 -sticky ew
        grid columnconfigure .tools $col -weight 1
    }
    grid .tools -sticky ew -pady 7

    frame .pad
    set row 0
    foreach line {
        {sin sin math  cos cos math  tan tan math  asin asin math  acos acos math  atan atan math}
        {square x² math  sqrt √x math  inv 1/x math  ln ln math  log log math  exp eˣ math}
        {pi π math  7 7 digit  8 8 digit  9 9 digit  / ÷ op  AC AC clear}
        {e e math  4 4 digit  5 5 digit  6 6 digit  * × op  CE CE aux}
        {fact x! math  1 1 digit  2 2 digit  3 3 digit  - − op  back ← aux}
        {^ xʸ math  0 0 digit  . . digit  sign ± digit  + + op  = = enter}
    } {
        set col 0
        foreach {key caption style} $line {
            grid [buttonFor .pad $key $caption $style] -column $col -row $row -sticky nsew
            incr col
        }
        grid rowconfigure .pad $row -weight 1 -uniform row -minsize 44
        incr row
    }
    grid columnconfigure .pad {0 1 2 3 4 5} -weight 1 -uniform column
    grid .pad -sticky nsew
    grid columnconfigure . 0 -weight 1
    grid rowconfigure . 3 -weight 1
    refresh
    update idletasks
    wm minsize . [winfo reqwidth .] [winfo reqheight .]
    focus $::ui::keys(0)
}

proc ui::keyboard {} {
    # One bind tag precedes the widget class, so Return always evaluates once.
    foreach w [concat [winfo children .pad] [winfo children .tools] \
                       [winfo children .tools.angle] .] {
        bindtags $w [linsert [bindtags $w] 0 TangentKeys]
    }
    set bindings {
        period . KP_Decimal . plus + minus - asterisk * slash / asciicircum ^
        KP_Add + KP_Subtract - KP_Multiply * KP_Divide / equal = Return = KP_Enter =
        BackSpace back Delete CE Escape AC F9 sign exclam fact
    }
    for {set n 0} {$n <= 9} {incr n} {
        lappend bindings $n $n KP_$n $n
    }
    foreach {sym key} $bindings {
        bind TangentKeys <KeyPress-$sym> "[list ui::press $key]\nbreak"
    }
}

ui::build
ui::keyboard
