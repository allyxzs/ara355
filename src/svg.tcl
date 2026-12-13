# svg.tcl — grafico.svg gerado à mão pelo código (determinístico).
# Esquerda: resposta ao degrau subamortecida (zeta=0.5, wn=2) com o
# pico marcado. Direita: lugar das raízes de K/(s(s+2)) — ramos reais
# de 0 e -2 até o breakaway em -1, depois o eixo vertical x=-1.

namespace eval ::svg {}

proc ::svg::grafico {} {
    set linhas {}
    lappend linhas {<svg xmlns="http://www.w3.org/2000/svg" width="760" height="420" viewBox="0 0 760 420">}
    lappend linhas {  <rect width="760" height="420" fill="#0d1117"/>}
    lappend linhas {  <text x="380" y="34" fill="#e6edf3" font-family="monospace" font-size="20" font-weight="bold" text-anchor="middle">O sistema, sob controle</text>}

    # ----- painel esquerdo: degrau zeta=0.5, wn=2; t em [0,6], y em [0,1.4]
    lappend linhas {  <text x="215" y="62" fill="#8b949e" font-family="monospace" font-size="14" text-anchor="middle">degrau: zeta=0.5, wn=2 (Mp=16.3%)</text>}
    # eixos: x 60..370, y 380..80
    lappend linhas {  <line x1="60" y1="380" x2="370" y2="380" stroke="#30363d" stroke-width="2"/>}
    lappend linhas {  <line x1="60" y1="380" x2="60" y2="80" stroke="#30363d" stroke-width="2"/>}
    # linha do valor final y=1 -> 380 - (1/1.4)*300 = 165.71
    lappend linhas {  <line x1="60" y1="165.71" x2="370" y2="165.71" stroke="#3fb950" stroke-width="1.5" stroke-dasharray="6 5"/>}
    lappend linhas {  <text x="374" y="170" fill="#3fb950" font-family="monospace" font-size="12">1</text>}
    set pts {}
    for {set i 0} {$i <= 120} {incr i} {
        set t [expr {6.0*$i/120.0}]
        set y [::controle::degrau_segunda_ordem 0.5 2.0 $t]
        set px [expr {60.0 + $t/6.0*310.0}]
        set py [expr {380.0 - $y/1.4*300.0}]
        lappend pts "[format %.2f $px],[format %.2f $py]"
    }
    lappend linhas "  <polyline points=\"[join $pts { }]\" fill=\"none\" stroke=\"#58a6ff\" stroke-width=\"2.5\"/>"
    # pico: tp=1.813799, y=1.163034
    set m [::controle::metricas_segunda_ordem 0.5 2.0]
    set px [expr {60.0 + [dict get $m tp]/6.0*310.0}]
    set py [expr {380.0 - [dict get $m pico]/1.4*300.0}]
    lappend linhas [format {  <circle cx="%.2f" cy="%.2f" r="6" fill="#f85149"/>} $px $py]
    lappend linhas [format {  <text x="%.2f" y="%.2f" fill="#e6edf3" font-family="monospace" font-size="13">pico 1.163</text>} \
        [expr {$px + 10}] [expr {$py - 8}]]
    lappend linhas {  <text x="215" y="404" fill="#8b949e" font-family="monospace" font-size="13" text-anchor="middle">tempo (s)</text>}

    # ----- painel direito: lugar das raízes K/(s(s+2))
    # Re em [-3,1] -> x 450..720; Im em [-2,2] -> y 380..80
    lappend linhas {  <text x="585" y="62" fill="#8b949e" font-family="monospace" font-size="14" text-anchor="middle">lugar das raízes K/(s(s+2))</text>}
    set ex [list apply {{re} { expr {450.0 + ($re + 3.0)/4.0*270.0} }}]
    set ey [list apply {{im} { expr {380.0 - ($im + 2.0)/4.0*300.0} }}]
    # eixos
    lappend linhas [format {  <line x1="450" y1="%.2f" x2="720" y2="%.2f" stroke="#30363d" stroke-width="2"/>} \
        [{*}$ey 0.0] [{*}$ey 0.0]]
    lappend linhas [format {  <line x1="%.2f" y1="380" x2="%.2f" y2="80" stroke="#d29922" stroke-width="1.5" stroke-dasharray="6 5"/>} \
        [{*}$ex 0.0] [{*}$ex 0.0]]
    lappend linhas [format {  <text x="%.2f" y="396" fill="#d29922" font-family="monospace" font-size="12" text-anchor="middle">jw</text>} \
        [{*}$ex 0.0]]
    # ramos reais: de 0 a -1 e de -2 a -1
    lappend linhas [format {  <line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#58a6ff" stroke-width="3"/>} \
        [{*}$ex 0.0] [{*}$ey 0.0] [{*}$ex -1.0] [{*}$ey 0.0]]
    lappend linhas [format {  <line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#58a6ff" stroke-width="3"/>} \
        [{*}$ex -2.0] [{*}$ey 0.0] [{*}$ex -1.0] [{*}$ey 0.0]]
    # ramos complexos: x=-1, im de -2 a 2
    lappend linhas [format {  <line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#bc8cff" stroke-width="3"/>} \
        [{*}$ex -1.0] [{*}$ey -2.0] [{*}$ex -1.0] [{*}$ey 2.0]]
    # setas de direção nos ramos complexos
    lappend linhas [format {  <polygon points="%.2f,%.2f %.2f,%.2f %.2f,%.2f" fill="#bc8cff"/>} \
        [{*}$ex -1.0] [{*}$ey 1.6] \
        [expr {[{*}$ex -1.0] - 6}] [expr {[{*}$ey 1.6] + 12}] \
        [expr {[{*}$ex -1.0] + 6}] [expr {[{*}$ey 1.6] + 12}]]
    lappend linhas [format {  <polygon points="%.2f,%.2f %.2f,%.2f %.2f,%.2f" fill="#bc8cff"/>} \
        [{*}$ex -1.0] [{*}$ey -1.6] \
        [expr {[{*}$ex -1.0] - 6}] [expr {[{*}$ey -1.6] - 12}] \
        [expr {[{*}$ex -1.0] + 6}] [expr {[{*}$ey -1.6] - 12}]]
    # polos (x) em 0 e -2; breakaway em -1
    foreach re {0.0 -2.0} {
        set cx [{*}$ex $re]
        set cy [{*}$ey 0.0]
        lappend linhas [format {  <line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#f85149" stroke-width="3"/>} \
            [expr {$cx - 7}] [expr {$cy - 7}] [expr {$cx + 7}] [expr {$cy + 7}]]
        lappend linhas [format {  <line x1="%.2f" y1="%.2f" x2="%.2f" y2="%.2f" stroke="#f85149" stroke-width="3"/>} \
            [expr {$cx - 7}] [expr {$cy + 7}] [expr {$cx + 7}] [expr {$cy - 7}]]
    }
    lappend linhas [format {  <circle cx="%.2f" cy="%.2f" r="6" fill="#3fb950"/>} \
        [{*}$ex -1.0] [{*}$ey 0.0]]
    lappend linhas [format {  <text x="%.2f" y="%.2f" fill="#e6edf3" font-family="monospace" font-size="13">breakaway -1 (K=1)</text>} \
        [expr {[{*}$ex -1.0] + 12}] [expr {[{*}$ey 0.0] - 12}]]
    lappend linhas [format {  <text x="%.2f" y="%.2f" fill="#8b949e" font-family="monospace" font-size="12">0</text>} \
        [expr {[{*}$ex 0.0] + 10}] [expr {[{*}$ey 0.0] + 16}]]
    lappend linhas [format {  <text x="%.2f" y="%.2f" fill="#8b949e" font-family="monospace" font-size="12">-2</text>} \
        [expr {[{*}$ex -2.0] - 24}] [expr {[{*}$ey 0.0] + 16}]]

    lappend linhas {  <text x="380" y="416" fill="#8b949e" font-family="monospace" font-size="12" text-anchor="middle">ARA 355 — Teoria de Controle em Tcl</text>}
    lappend linhas {</svg>}
    return "[join $linhas \n]\n"
}
