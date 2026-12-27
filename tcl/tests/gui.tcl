# Run via gui.sh on a fresh, private X display.
package require Tk 8.6
wm withdraw .
for {set i 0} {$i < 100} {incr i} {
    if {"Tangent" in [winfo interps]} {break}
    after 50
}
if {[send Tangent pid] ne [lindex $argv 0]} {error "Wrong calculator process"}
proc remote {script} {send Tangent $script}
proc expect {script expected} {
    set value [remote $script]
    if {$value ne $expected} {error "$script returned '$value', expected '$expected'"}
}
set main [remote {update; winfo id .}]
remote {focus -force $ui::keys(0)}
proc typeKeys {args} {
    exec xdotool key --window $::main {*}$args
}
proc click {name {count 1}} {
    set widget $name
    if {![string match .* $name]} {set widget [remote [list set ui::keys($name)]]}
    set id [remote [list winfo id $widget]]
    set x [expr {[remote [list winfo width $widget]] / 2}]
    set y [expr {[remote [list winfo height $widget]] / 2}]
    exec xdotool mousemove --window $id $x $y click --repeat $count 1
}

# Validate geometry from actual widget and font metrics at the minimum size.
puts [remote {
    update
    if {[wm minsize .] ne [list [winfo width .] [winfo height .]]} {error "Unexpected size"}
    foreach w [concat [dict values [array get ui::keys]] .tools.angle.rad .tools.angle.deg] {
        if {[winfo width $w] < [winfo reqwidth $w] || [winfo height $w] < [winfo reqheight $w]} {
            error "Clipped $w"
        }
    }
    if {[font measure Display "-1.23456789012e-300"] > [winfo width .lcd.value] - 4} {
        error "Readout too narrow"
    }
    set calls {}
    proc record {command event} {lappend ::calls [lindex $command 1]}
    trace add execution calc::press enter record
    list [winfo geometry .] [package present Tk]
}]
typeKeys 1 2 plus 3 Return
expect {set ui::readout} 15
expect {set calls} {1 2 + 3 =}
expect {expr {[focus] eq $ui::keys(=)}} 1
click MS
click AC
for {set i 0} {$i < 2} {incr i} {
    click memory
    expect {winfo ismapped .mem} 1
    click .mem.close
    expect {winfo exists .mem} 0
}
click memory
click .mem.value 2
expect {set ui::readout} 15
expect {set calls} {1 2 + 3 = MS AC MR}
click .mem.close
remote {focus -force $ui::keys(0)}
click .tools.angle.rad
expect {set calc::mode} RAD
click pi
click cos
expect {set ui::readout} -1
click .tools.angle.deg
typeKeys Escape 3 1 BackSpace 0
click sin
expect {set ui::readout} 0.5
typeKeys 8 slash 0 Return
expect {set ui::trail} {Error • Cannot divide by zero}
typeKeys Delete 2 Return
expect {set ui::readout} 4
expect {set ui::trail} {8 ÷ 2 =}
remote {after idle {destroy .}}
puts "GUI checks passed"
exit
