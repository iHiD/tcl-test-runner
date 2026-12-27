#!/bin/sh

# Synopsis:
# Test bin/run-program.sh by running a program with a stand-in for the caller
# on the other end of the two named pipes.

# Output:
# The result of each test, and a non-zero exit code if any test fails.

# Example:
# ./bin/run-program-tests.sh

tclsh program-tests/run_program.test
