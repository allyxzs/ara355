# gerar_svg.tcl — regenera assets/grafico.svg a partir do código.
# Rode com `make grafico`; o CI regenera e confere com git diff.

encoding system utf-8
fconfigure stdout -encoding utf-8

set raiz [file dirname [file dirname [file normalize [info script]]]]
source [file join $raiz src formato.tcl]
source [file join $raiz src controle.tcl]
source [file join $raiz src svg.tcl]

set destino [file join $raiz assets grafico.svg]
file mkdir [file dirname $destino]
set fh [open $destino w]
fconfigure $fh -translation lf -encoding utf-8
puts -nonewline $fh [::svg::grafico]
close $fh
puts "assets/grafico.svg regenerado."
