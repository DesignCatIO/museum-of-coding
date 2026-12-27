# The engine has no Tk dependency. Only the keyboard and buttons supply tokens.
package require Tcl 8.6

namespace eval calc {
    variable pi [expr {acos(-1.0)}]
    variable mode DEG
    variable memory ""
    variable symbols {+ + - − * × / ÷ ^ ^}
}

proc calc::clear {} {
    variable s
    array set s {value 0.0 entry {} phase result left {} op {} trail {} problem {}}
}
calc::clear

proc calc::problem {message} {
    return -code error -errorcode CALC $message
}

proc calc::number {value} {
    if {$value == 0} {return 0}
    return [format %.12g $value]
}

proc calc::display {} {
    variable s
    if {$s(entry) ne ""} {return $s(entry)}
    return [number $s(value)]
}

proc calc::pending {} {
    variable s
    variable symbols
    if {$s(op) eq ""} {return $s(trail)}
    return "[number $s(left)] [dict get $symbols $s(op)]"
}

proc calc::binary {a op b} {
    switch -- $op {
        + {return [expr {$a + $b}]}
        - {return [expr {$a - $b}]}
        * {return [expr {$a * $b}]}
        / {
            if {$b == 0} {problem "Cannot divide by zero"}
            return [expr {$a / $b}]
        }
        ^ {
            if {$a == 0 && $b <= 0} {problem "Zero needs a positive exponent"}
            if {$a < 0 && $b != floor($b)} {problem "Use an integer exponent"}
            return [expr {pow($a, $b)}]
        }
        default {problem "Unknown operation"}
    }
}

proc calc::unary {op x} {
    variable mode
    variable pi
    switch -- $op {
        pi     {return $pi}
        e      {return [expr {exp(1.0)}]}
        sign   {return [expr {-$x}]}
        square {return [expr {$x * $x}]}
        sqrt {
            if {$x < 0} {problem "Root needs a nonnegative number"}
            return [expr {sqrt($x)}]
        }
        inv {return [binary 1.0 / $x]}
        fact {
            if {$x < 0 || $x != floor($x)} {problem "Use a nonnegative integer"}
            if {$x > 170} {problem "Overflow • maximum is 170!"}
            set result 1.0
            for {set i 2} {$i <= $x} {incr i} {
                set result [expr {$result * $i}]
            }
            return $result
        }
        ln - log {
            if {$x <= 0} {problem "Log needs a positive number"}
            return [expr {$op eq "ln" ? log($x) : log10($x)}]
        }
        exp {return [expr {exp($x)}]}
        sin - cos - tan {
            if {$mode eq "DEG"} {
                set x [expr {fmod($x, 360.0) * ($pi / 180.0)}]
            } elseif {abs($x) > 1e12} {
                problem "Angle exceeds 10¹² radians"
            }
            if {$op eq "sin"} {return [expr {sin($x)}]}
            if {$op eq "cos"} {return [expr {cos($x)}]}
            # A multiple of pi/2 loses absolute precision as the angle grows.
            if {abs(cos($x)) < 1e-14 + 5e-16 * abs($x)} {
                problem "Tangent undefined here"
            }
            return [expr {tan($x)}]
        }
        asin - acos - atan {
            if {$op ne "atan" && abs($x) > 1} {problem "Use a number from −1 to 1"}
            switch $op {
                asin {set angle [expr {asin($x)}]}
                acos {set angle [expr {acos($x)}]}
                atan {set angle [expr {atan($x)}]}
            }
            return [expr {$mode eq "DEG" ? $angle * (180.0 / $pi) : $angle}]
        }
        default {problem "Unknown function"}
    }
}

# entry preserves the editable decimal spelling, including a trailing dot.
# Results and memory stay doubles, never parsed back from the readout.
proc calc::edit {entry} {
    variable s
    set s(value) [expr {double($entry)}]
    set s(entry) $entry
    set s(phase) editing
    set s(trail) ""
}

proc calc::result {value trail} {
    variable s
    if {abs($value) >= Inf} {problem "Overflow • result too large"}
    set s(value) [expr {$value == 0 ? 0.0 : $value}]
    set s(entry) ""
    set s(phase) result
    set s(trail) $trail
}

proc calc::applyKey {key} {
    variable s
    variable memory
    set x $s(value)
    set entry $s(entry)
    if {[regexp {^[0-9.]$} $key]} {
        if {$s(problem) ne "" || $entry eq ""} {set entry 0}
        if {$key eq "."} {
            if {[string first . $entry] >= 0} {return}
        } else {
            if {[regexp -all {[0-9]} $entry] >= 15} {problem "Maximum of 15 digits"}
            if {$entry eq "0"} {set entry ""}
        }
        edit $entry$key
        return
    }
    switch -- $key {
        AC {clear}
        CE {edit 0}
        back {
            set entry [string range $entry 0 end-1]
            if {$entry in {{} - -0}} {set entry 0}
            edit $entry
        }
        MS {set memory $x}
        MC {set memory ""}
        MR {
            if {$memory eq ""} {problem "Memory empty"}
            result $memory "Memory recall"
        }
        sign {
            if {$entry eq ""} {
                result [unary sign $x] "± [number $x]"
            } elseif {$x != 0} {
                if {$x < 0} {
                    edit [string range $entry 1 end]
                } else {
                    edit -$entry
                }
            }
        }
        + -
        - -
        * -
        / -
        ^ -
        = {
            if {$s(op) ne "" && $s(phase) ne "waiting"} {
                set trail "[pending] [number $x] ="
                result [binary $s(left) $s(op) $x] $trail
                set s(op) ""
                set s(left) ""
            }
            if {$key ne "="} {
                set s(op) $key
                set s(left) $s(value)
                set s(entry) ""
                set s(phase) waiting
            } elseif {$s(phase) eq "editing"} {
                result $x ""
            }
        }
        default {
            set trail "${key}([number $x])"
            if {$key in {pi e}} {set trail "Constant"}
            result [unary $key $x] $trail
        }
    }
}

proc calc::press {key} {
    variable s
    try {
        applyKey $key
        set s(problem) ""
    } trap CALC {message} {
        set s(problem) $message
    } trap ARITH {} {
        set s(problem) "Numeric range error"
    }
}
