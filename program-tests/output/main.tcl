source maze.tcl

proc walk {} {
    puts "walking"
    move
}

puts "start"
walk
puts "a\tb"; turn_left; puts -nonewline "c\\1"
chan puts stdout "d"
puts stderr "to the error output"
exec echo "from a subprocess" >@ stdout
