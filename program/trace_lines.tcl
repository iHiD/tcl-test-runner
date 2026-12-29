# Sends each line of main.tcl that runs, and the variables each line
# changes, to the caller. program/run-program.tcl sources it before main.tcl.

namespace eval ::TraceLines {
    variable LINE_LIMIT 10000
    variable VALUE_LIMIT 100
    variable ENTRY_FILE main.tcl

    variable calls [open $::env(INTEROP_CALLS) w]
    chan configure $calls -buffering line -translation lf -encoding utf-8

    variable lines 0
    # One scope for each level of the stack: the line it is on and its
    # variables as they were when it last looked.
    variable scopes [dict create]
    variable last_level -1
    # The variables Tcl itself sets, such as argv and env, and the two it sets
    # when an error stops the program.
    variable builtins [concat [info globals] errorCode errorInfo]
    # Tcl steps into an alias, such as the puts of stdout_per_line.tcl, twice
    # with the same frame, and that is one run of the command.
    variable last_enter {}
}

proc ::TraceLines::record {name args} {
    variable calls
    set fields [list @$name]
    foreach field $args {
        lappend fields [string map [list \\ \\\\ \t \\t \n \\n \r \\r] $field]
    }
    puts $calls [join $fields \t]
}

proc ::TraceLines::shown {level name} {
    variable VALUE_LIMIT
    upvar #$level $name variable
    if {[array exists variable]} {
        set value [array get variable]
    } elseif {[info exists variable]} {
        set value $variable
    } else {
        return -code continue
    }
    return [string range $value 0 [expr {$VALUE_LIMIT - 1}]]
}

proc ::TraceLines::variables {level} {
    variable builtins
    set names [uplevel #$level {info vars}]
    if {$level == 0} {
        set names [lmap name $names {expr {$name in $builtins ? [continue] : $name}}]
    }
    set variables [dict create]
    foreach name $names {
        dict set variables $name [shown $level $name]
    }
    return $variables
}

proc ::TraceLines::record_changes {level} {
    variable scopes
    if {![dict exists $scopes $level line]} {
        return
    }
    set line [dict get $scopes $level line]
    set before [dict get $scopes $level variables]
    set now [variables $level]
    dict for {name value} $now {
        if {![dict exists $before $name] || [dict get $before $name] ne $value} {
            record variable_changed $line $name $value
        }
    }
    dict set scopes $level variables $now
}

# Several commands can share a line, as in "set total [next_count 2]", and
# they are one run of it. When a command on the line runs again, as in a
# loop, the line has started again.
proc ::TraceLines::enter {level line command} {
    variable scopes
    variable last_level
    variable lines
    variable LINE_LIMIT

    # A command one level deeper than the last is the first in a new call.
    if {$level > $last_level} {
        dict set scopes $level [dict create variables [dict create]]
    }
    set last_level $level
    if {[dict exists $scopes $level line] && [dict get $scopes $level line] == $line
            && $command ni [dict get $scopes $level commands]} {
        dict lappend scopes $level commands $command
        return
    }
    if {[incr lines] > $LINE_LIMIT} {
        stop $line
        return
    }
    record line_started $line
    dict set scopes $level line $line
    dict set scopes $level commands [list $command]
}

proc ::TraceLines::leave {level} {
    variable last_level
    set last_level $level
    record_changes $level
}

proc ::TraceLines::stop {line} {
    trace remove execution ::source {enterstep leavestep} ::TraceLines::step
    record lines_stopped $line
}

# Tcl calls this before and after every command that main.tcl runs, and the
# commands those run in turn. The frame below this one is the command's.
proc ::TraceLines::step {args} {
    variable ENTRY_FILE
    variable last_enter
    set frame [info frame -2]
    if {[dict get $frame type] ne "source" || [file tail [dict get $frame file]] ne $ENTRY_FILE} {
        return
    }
    set level [expr {[info level] - 1}]
    if {[lindex $args end] eq "enterstep"} {
        set key [list $level [dict get $frame line] [dict get $frame cmd]]
        if {$key eq $last_enter} {
            return
        }
        set last_enter $key
        enter {*}$key
    } else {
        set last_enter {}
        leave $level
    }
}

trace add execution ::source {enterstep leavestep} ::TraceLines::step

# Tcl also steps through every command of the world's library, which costs
# far more than the program itself: each call sends a message and walks the
# stack to find its line. Once interop.tcl is loaded, its procs move into an
# interpreter of their own, where nothing is traced. Their info and exit are
# this interpreter's, so the line they find for a call is still main.tcl's.
proc ::TraceLines::isolate_interop {command code result op} {
    if {$code != 0 || [file tail [lindex $command end]] ne "interop.tcl"
            || ![namespace exists ::Interop]} {
        return
    }
    set child [interp create]
    $child eval {namespace eval ::Interop {}}
    foreach name [info vars ::Interop::*] {
        if {[array exists $name]} {
            continue
        }
        set value [set $name]
        if {$value in [chan names]} {
            interp share {} $value $child
        }
        $child eval [list set $name $value]
    }
    foreach command {info exit} {
        $child hide $command
        $child alias $command $command
    }
    foreach name [info procs ::Interop::*] {
        set params {}
        foreach param [info args $name] {
            if {[info default $name $param default]} {
                lappend params [list $param $default]
            } else {
                lappend params $param
            }
        }
        $child eval [list proc $name $params [info body $name]]
        rename $name {}
        interp alias {} $name $child $name
    }
}
trace add execution ::source leave ::TraceLines::isolate_interop
