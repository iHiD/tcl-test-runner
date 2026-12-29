source [file join [file dirname [info script]] interop.tcl]

proc move {} {
    Interop::exec move
    return
}

proc turn_left {} {
    Interop::exec turn_left
    return
}

proc can_move {} {
    return [expr {[Interop::exec can_move] eq "true"}]
}
