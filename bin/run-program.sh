#!/bin/sh

# Synopsis:
# Run a student's program once.
# The caller sets INTEROP_CALLS and INTEROP_REPLIES to the paths of two named
# pipes, and the program's library uses them.

# Arguments:
# $1: path to the directory that holds main.tcl

# Output:
# The program's own output, error output and exit code.

# Example:
# ./bin/run-program.sh path/to/program/directory/

set -eu

if [ -z "${1:-}" ]; then
  >&2 echo "usage: ./bin/run-program.sh path/to/program/directory/"
  exit 1
fi

# The program inherits this open end of the calls pipe, so a caller that reads
# the pipe until it closes also reads the program's calls.
if [ -n "${INTEROP_CALLS:-}" ]; then
    exec 9> "${INTEROP_CALLS}"
    printf '@launched\ttests.results_per_test\ttests.task_ids\tprograms.stdout\tprograms.executed_lines\tprograms.stdout_per_line\tprograms.structured_errors\n' >&9
fi

# program/run-program.tcl runs main.tcl, and sends each print, each line of it
# that runs, and its error if it stops with one, to the caller.
program_dir="$(cd "$(dirname "${0}")/../program" && pwd)"

cd "${1}"
exec tclsh "${program_dir}/run-program.tcl"
