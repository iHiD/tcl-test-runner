# Runs main.tcl from the current folder, with each print sent to the caller by
# stdout_per_line.tcl, each line it runs sent by trace_lines.tcl, and its error
# sent by report_errors.tcl if it stops with one.

source [file join [file dirname [info script]] stdout_per_line.tcl]
# The tracer comes last, because Tcl loses the place in the file of any proc
# defined while the trace is on.
source [file join [file dirname [info script]] report_errors.tcl]
source [file join [file dirname [info script]] trace_lines.tcl]

# tclsh would print an uncaught error's stack and exit with 1. This does the
# same, and leaves out the entries for this file sourcing main.tcl.
if {[catch {uplevel #0 {source main.tcl}} message options]} {
    set stack [dict get $options -errorinfo]
    set end [string first "\n    invoked from within\n\"source main.tcl\"" $stack]
    if {$end >= 0} {
        set stack [string range $stack 0 [expr {$end - 1}]]
    }
    ::ReportErrors::report $message $options $stack
    puts stderr $stack
    exit 1
}
