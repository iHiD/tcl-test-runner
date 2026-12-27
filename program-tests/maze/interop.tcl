namespace eval ::Interop {
    variable calls [open $::env(INTEROP_CALLS) w]
    variable replies [open $::env(INTEROP_REPLIES) r]
    chan configure $calls -buffering line -translation lf -encoding utf-8
    chan configure $replies -translation lf -encoding utf-8
}

proc ::Interop::caller_line {} {
    for {set level [expr {[info frame] - 1}]} {$level > 0} {incr level -1} {
        set frame [info frame $level]
        if {[dict exists $frame file] && [file tail [dict get $frame file]] eq "main.tcl"} {
            return [dict get $frame line]
        }
    }
    return 0
}

proc ::Interop::exec {name args} {
    variable calls
    variable replies
    puts $calls [join [list $name [caller_line] {*}$args] \t]

    if {[gets $replies reply] < 0} {
        set reply ""
    }
    set tab [string first \t $reply]
    if {$tab < 0} {
        set status $reply
        set value ""
    } else {
        set status [string range $reply 0 [expr {$tab - 1}]]
        set value [string range $reply [expr {$tab + 1}] end]
    }
    if {$status eq "done"} {
        ::exit 0
    }
    if {$status ne "ok"} {
        ::exit 1
    }
    return $value
}

::Interop::exec program_started
