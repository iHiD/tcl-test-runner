# Sends an error that stops main.tcl to the caller, as @error_raised and one
# @error_frame_added for each place in main.tcl that was running.
# program/run-program.tcl sources it before main.tcl.

namespace eval ::ReportErrors {
    variable ENTRY_FILE main.tcl
    # The file and line where each proc was defined, because Tcl gives a line
    # inside a proc as a line of its body.
    variable procs [dict create]
}

# Runs as each proc is defined. The nearest frame from a file is the proc command.
proc ::ReportErrors::defined {command op} {
    variable procs
    for {set level [expr {[info frame] - 1}]} {$level > 0} {incr level -1} {
        set frame [info frame $level]
        if {[dict get $frame type] eq "source"} {
            dict set procs [string trimleft [lindex $command 1] :] \
                [list [file tail [dict get $frame file]] [dict get $frame line]]
            return
        }
    }
}
trace add execution proc enter ::ReportErrors::defined

proc ::ReportErrors::send {name args} {
    set fields [list @$name]
    foreach field $args {
        lappend fields [string map [list \\ \\\\ \t \\t \n \\n \r \\r] $field]
    }
    set calls [open $::env(INTEROP_CALLS) w]
    chan configure $calls -translation lf -encoding utf-8
    puts $calls [join $fields \t]
    close $calls
}

# The places in main.tcl in a stack that Tcl printed, innermost first, as
# pairs of a line and a proc, which is empty at the top level.
proc ::ReportErrors::places {stack} {
    variable ENTRY_FILE
    variable procs
    set places {}
    foreach {- kind name line} [regexp -all -inline {\((procedure|file) "([^"]+)" line (\d+)\)} $stack] {
        if {$kind eq "file"} {
            if {[file tail $name] eq $ENTRY_FILE} {
                lappend places [list $line ""]
            }
            continue
        }
        set name [string trimleft $name :]
        if {![dict exists $procs $name]} {
            continue
        }
        lassign [dict get $procs $name] file start
        if {$file eq $ENTRY_FILE} {
            lappend places [list [expr {$start + $line - 1}] $name]
        }
    }
    return $places
}

# Tcl's parser gives these messages, and no error code.
proc ::ReportErrors::kind {message code} {
    if {$code eq "NONE" && [regexp {^(missing close-(brace|bracket)|missing "|extra characters after close-(brace|quote))} $message]} {
        return syntax
    }
    return runtime
}

# The error code is the error's type. Its last word is dropped when it only
# repeats the message, as in {ARITH DIVZERO {divide by zero}}.
proc ::ReportErrors::type {message code} {
    if {$code eq "NONE"} {
        return ""
    }
    if {[lindex $code end] eq $message} {
        set code [lrange $code 0 end-1]
    }
    return $code
}

proc ::ReportErrors::report {message options stack} {
    variable ENTRY_FILE
    if {![info exists ::env(INTEROP_CALLS)]} {
        return
    }
    set code [dict get $options -errorcode]
    set kind [kind $message $code]
    set places [places $stack]
    set line [lindex $places 0 0]
    send error_raised $kind $line [type $message $code] $message file $ENTRY_FILE raw $stack
    if {$kind eq "syntax"} {
        return
    }
    foreach place $places {
        send error_frame_added [lindex $place 0] $ENTRY_FILE [lindex $place 1]
    }
}
