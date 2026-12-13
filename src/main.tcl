# Linguagem principal: Tcl.
# ARA 355 - Teoria de Controle em Tcl.
# "O sistema, sob controle."
# Agente da familia ARA, de allyxzs. Zero pacotes: so Tcl core.
# (bootstrap ASCII: fixa UTF-8 antes de sourcear os modulos)

encoding system utf-8
fconfigure stdout -encoding utf-8
fconfigure stderr -encoding utf-8

set aqui [file dirname [file normalize [info script]]]
source [file join $aqui formato.tcl]
source [file join $aqui controle.tcl]
source [file join $aqui svg.tcl]
source [file join $aqui demo.tcl]
source [file join $aqui web.tcl]
source [file join $aqui cli.tcl]

exit [::cli::executar {*}$argv]
