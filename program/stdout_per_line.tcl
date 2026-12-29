# Puts its own puts in place, so that each puts to stdout reaches the caller as
# a stdout_written event with the line of main.tcl that printed it, in place
# of the program's output.

if {![info exists ::env(INTEROP_CALLS)]} return

namespace eval ::StdoutPerLine {
    variable calls [open $::env(INTEROP_CALLS) w]
    chan configure $calls -buffering none -translation lf -encoding utf-8
}

proc ::StdoutPerLine::line {} {
    for {set level [expr {[info frame] - 1}]} {$level > 0} {incr level -1} {
        set frame [info frame $level]
        if {[dict exists $frame file] && [file tail [dict get $frame file]] eq "main.tcl"} {
            return [dict get $frame line]
        }
    }
    return ""
}

proc ::StdoutPerLine::send {text} {
    variable calls
    if {$text eq ""} return
    set text [string map [list \\ \\\\ \t \\t \n \\n \r \\r] $text]
    ::StdoutPerLine::chan_puts -nonewline $calls "@stdout_written\t[line]\t$text\n"
}

# puts ?-nonewline? ?channelId? string
proc ::StdoutPerLine::puts {original args} {
    set newline \n
    set rest $args
    if {[lindex $rest 0] eq "-nonewline" && [llength $rest] > 1} {
        set newline ""
        set rest [lrange $rest 1 end]
    }
    if {[llength $rest] == 1} {
        set rest [list stdout {*}$rest]
    }
    if {[llength $rest] != 2 || [lindex $rest 0] ne "stdout"} {
        tailcall $original {*}$args
    }
    send "[lindex $rest 1]$newline"
}

rename ::puts ::StdoutPerLine::original_puts
rename ::tcl::chan::puts ::StdoutPerLine::chan_puts
interp alias {} ::puts {} ::StdoutPerLine::puts ::StdoutPerLine::original_puts
interp alias {} ::tcl::chan::puts {} ::StdoutPerLine::puts ::StdoutPerLine::chan_puts
