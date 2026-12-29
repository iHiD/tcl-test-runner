source maze.tcl

proc steps_left {walked} {
    return [expr {10 / $walked}]
}

proc walk {} {
    move
    if {[can_move]} {
        set left [steps_left 0]
    }
}

walk
