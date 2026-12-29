# Runs main.tcl from the current folder, with each print sent to the caller by
# stdout_per_line.tcl, and each line it runs sent by trace_lines.tcl.

source [file join [file dirname [info script]] stdout_per_line.tcl]
source [file join [file dirname [info script]] trace_lines.tcl]

# tclsh would print an uncaught error's stack and exit with 1. This does the
# same, and leaves out the entries for this file sourcing main.tcl.
if {[catch {uplevel #0 {source main.tcl}} message options]} {
    set stack [dict get $options -errorinfo]
    set end [string first "\n    invoked from within\n\"source main.tcl\"" $stack]
    if {$end >= 0} {
        set stack [string range $stack 0 [expr {$end - 1}]]
    }
    puts stderr $stack
    exit 1
}
