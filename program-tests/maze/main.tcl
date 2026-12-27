source maze.tcl

proc walk {steps} {
    for {set step 0} {$step < $steps} {incr step} {
        move
    }
}

walk 2
if {[can_move]} {
    puts "The way ahead is free."
} else {
    puts "The way ahead is blocked."
}
turn_left
exit 3
