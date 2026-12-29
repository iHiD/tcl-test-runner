source maze.tcl

proc walk {steps} {
    for {set step 1} {$step <= $steps} {incr step} {
        move
    }
    set walked [expr {$steps * 2}]
}

proc next_count {n} {
    return [expr {$n + 1}]
}

set total [next_count 2]
walk $total
turn_left
set name "a\tb"
