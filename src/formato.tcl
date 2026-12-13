# formato.tcl — formatação determinística de números do ARA 355.

namespace eval ::formato {}

proc ::formato::f6 {v} {
    if {$v eq "Inf"} { return "inf" }
    if {$v eq "-Inf"} { return "-inf" }
    set s [format %.6f $v]
    if {$s eq "-0.000000"} { set s "0.000000" }
    return $s
}
proc ::formato::f4 {v} {
    if {$v eq "Inf"} { return "inf" }
    set s [format %.4f $v]
    if {$s eq "-0.0000"} { set s "0.0000" }
    return $s
}
proc ::formato::f2 {v} {
    set s [format %.2f $v]
    if {$s eq "-0.00"} { set s "0.00" }
    return $s
}
# Complexo como "a + bi" / "a - bi" / "a".
proc ::formato::complexo {z} {
    lassign $z re im
    if {abs($im) < 5e-7} { return [::formato::f6 $re] }
    set sinal [expr {$im >= 0 ? "+" : "-"}]
    return "[::formato::f6 $re] $sinal [::formato::f6 [expr {abs($im)}]]i"
}
proc ::formato::lista {valores} {
    set partes {}
    foreach v $valores { lappend partes [::formato::f6 $v] }
    return [join $partes ", "]
}
