# testes.tcl — harness próprio do ARA 355 (sem framework externo).
# Rode com `make test`. Sai com 0 se tudo passar, 1 se algo falhar.

encoding system utf-8
fconfigure stdout -encoding utf-8

set raiz [file dirname [file dirname [file normalize [info script]]]]
source [file join $raiz src formato.tcl]
source [file join $raiz src controle.tcl]
source [file join $raiz src svg.tcl]
source [file join $raiz src demo.tcl]

set total 0
set falhas 0
proc verifica {descricao condicao} {
    global total falhas
    incr total
    if {!$condicao} {
        incr falhas
        puts "FALHOU: $descricao"
    }
}
proc aprox {descricao obtido esperado {tol 1e-9}} {
    verifica "$descricao (obtido=$obtido, esperado=$esperado)" \
        [expr {abs($obtido - $esperado) <= $tol}]
}
proc aproxComplexo {descricao z re im {tol 1e-9}} {
    aprox "$descricao (re)" [lindex $z 0] $re $tol
    aprox "$descricao (im)" [lindex $z 1] $im $tol
}

# ----- raízes / polos / zeros -----
set r [::controle::raizes {1 2 2}]
aproxComplexo "raízes s²+2s+2: -1-i" [lindex $r 0] -1.0 -1.0 1e-9
aproxComplexo "raízes s²+2s+2: -1+i" [lindex $r 1] -1.0 1.0 1e-9
set r [::controle::raizes {1 3 2 0}]
aproxComplexo "raízes s(s+1)(s+2): -2" [lindex $r 0] -2.0 0.0 1e-9
aproxComplexo "raízes s(s+1)(s+2): -1" [lindex $r 1] -1.0 0.0 1e-9
aproxComplexo "raízes s(s+1)(s+2): 0" [lindex $r 2] 0.0 0.0 1e-9
set r [::controle::raizes {1 0 5 0 4}]
verifica "s⁴+5s²+4: 4 raízes" [expr {[llength $r] == 4}]
aproxComplexo "s⁴+5s²+4: -2i" [lindex $r 0] 0.0 -2.0 1e-7
aproxComplexo "s⁴+5s²+4: 2i" [lindex $r 3] 0.0 2.0 1e-7
set z [::controle::zeros {1 3 2}]
aprox "zeros s²+3s+2: -2" [lindex $z 0 0] -2.0 1e-9
aprox "zeros s²+3s+2: -1" [lindex $z 1 0] -1.0 1e-9
aprox "ganho DC 10/(s+2) = 5" [::controle::ganho_dc {10} {1 2}] 5.0
verifica "ganho DC com integrador é Inf" \
    [expr {[::controle::ganho_dc {1} {1 0}] eq "Inf"}]
verifica "estável: s²+2s+2" \
    [expr {[::controle::estabilidade {1 2 2}] eq "estavel"}]
verifica "marginal: s²+1" \
    [expr {[::controle::estabilidade {1 0 1}] eq "marginal"}]
verifica "marginal: integrador" \
    [expr {[::controle::estabilidade {1 3 2 0}] eq "marginal"}]
verifica "instável: s-1" \
    [expr {[::controle::estabilidade {1 -1}] eq "instavel"}]

# ----- Routh-Hurwitz -----
set r [::controle::routh {1 6 11 6}]
verifica "Routh s³+6s²+11s+6: 0 SPD" [expr {[dict get $r spd] == 0}]
verifica "Routh estável: não marginal" [expr {![dict get $r marginal]}]
set r [::controle::routh {1 2 2 40}]
verifica "Routh s³+2s²+2s+40: 2 SPD" [expr {[dict get $r spd] == 2}]
set r [::controle::routh {1 2 2 4}]
verifica "Routh (s+2)(s²+2): 0 SPD" [expr {[dict get $r spd] == 0}]
verifica "Routh (s+2)(s²+2): marginal (linha nula)" [dict get $r marginal]
set r [::controle::routh {1 3 2 6}]
verifica "Routh K=6: 0 SPD" [expr {[dict get $r spd] == 0}]
verifica "Routh K=6: marginal" [dict get $r marginal]
set r [::controle::routh {1 3 2 7}]
verifica "Routh K=7: 2 SPD" [expr {[dict get $r spd] == 2}]
aprox "K crítico de 1/(s(s+1)(s+2)) = 6" \
    [::controle::ganho_critico {1 3 2 0}] 6.0 1e-6
aprox "w de oscilação = sqrt(2)" \
    [::controle::frequencia_critica {1 3 2 0} 6.0] [expr {sqrt(2.0)}] 1e-9

# ----- degrau / métricas / erro em regime -----
set m [::controle::metricas_segunda_ordem 0.5 2.0]
aprox "overshoot zeta=0.5" [dict get $m overshoot] 0.163034 1e-6
aprox "pico zeta=0.5" [dict get $m pico] 1.163034 1e-6
aprox "tp zeta=0.5 wn=2" [dict get $m tp] 1.813799 1e-6
aprox "ts zeta=0.5 wn=2" [dict get $m ts] 4.0 1e-9
aprox "wd zeta=0.5 wn=2" [dict get $m wd] 1.732051 1e-6
set m [::controle::metricas_segunda_ordem 0.0 2.0]
aprox "overshoot zeta=0 = 100%" [dict get $m overshoot] 1.0 1e-12
set m [::controle::metricas_segunda_ordem 1.5 2.0]
aprox "overshoot zeta>1 = 0" [dict get $m overshoot] 0.0 1e-12
aprox "degrau no pico = 1.163034" \
    [::controle::degrau_segunda_ordem 0.5 2.0 1.813799] 1.163034 1e-5
aprox "degrau t grande -> 1" \
    [::controle::degrau_segunda_ordem 0.5 2.0 20.0] 1.0 1e-6
aprox "degrau t=0 = 0" [::controle::degrau_segunda_ordem 0.5 2.0 0.0] 0.0
aprox "1ª ordem y(tau) = 1-e^-1" \
    [::controle::degrau_primeira_ordem 0.5 0.5] 0.632121 1e-6
set c [::controle::constantes_erro {10} {1 2}]
verifica "tipo 0" [expr {[dict get $c tipo] == 0}]
aprox "Kp = 5" [dict get $c kp] 5.0
aprox "erro degrau tipo 0 = 1/6" \
    [::controle::erro_regime {10} {1 2} degrau] [expr {1.0/6.0}] 1e-9
set c [::controle::constantes_erro {5} {1 2 0}]
verifica "tipo 1" [expr {[dict get $c tipo] == 1}]
aprox "Kv = 2.5" [dict get $c kv] 2.5
aprox "erro rampa tipo 1 = 0.4" \
    [::controle::erro_regime {5} {1 2 0} rampa] 0.4 1e-9
aprox "erro degrau tipo 1 = 0" \
    [::controle::erro_regime {5} {1 2 0} degrau] 0.0
set c [::controle::constantes_erro {4} {1 1 0 0}]
verifica "tipo 2" [expr {[dict get $c tipo] == 2}]
aprox "Ka = 4" [dict get $c ka] 4.0
aprox "erro parábola tipo 2 = 0.25" \
    [::controle::erro_regime {4} {1 1 0 0} parabola] 0.25 1e-9
verifica "erro rampa tipo 0 é Inf" \
    [expr {[::controle::erro_regime {10} {1 2} rampa] eq "Inf"}]

# ----- lugar das raízes -----
set ba [::controle::breakaway {1} {1 2 0}]
verifica "breakaway s(s+2): 1 ponto" [expr {[llength $ba] == 1}]
aprox "breakaway em s=-1" [lindex $ba 0 0] -1.0 1e-9
aprox "breakaway com K=1" [lindex $ba 0 1] 1.0 1e-9
set as [::controle::assintotas {1} {1 3 2 0}]
verifica "3 assíntotas" [expr {[dict get $as quantidade] == 3}]
aprox "centroide = -1" [dict get $as centroide] -1.0 1e-9
verifica "ângulos 60/180/300" \
    [expr {[dict get $as angulos] eq {60.0 180.0 300.0}}]
set ba2 [::controle::breakaway {1} {1 3 2 0}]
verifica "breakaway s(s+1)(s+2): 1 ponto real com K>0" \
    [expr {[llength $ba2] == 1}]
aprox "breakaway s(s+1)(s+2) em -1+1/sqrt(3)" \
    [lindex $ba2 0 0] [expr {-1.0 + 1.0/sqrt(3.0)}] 1e-6

# ----- Bode e margens -----
set b [::controle::resposta_frequencia {1} {1 1} 1.0]
aprox "Bode 1/(s+1) w=1: -3.0103 dB" [dict get $b db] -3.010300 1e-6
aprox "Bode 1/(s+1) w=1: fase -45" [dict get $b fase] -45.0 1e-9
set b [::controle::resposta_frequencia {1} {1 3 2 0} [expr {sqrt(2.0)}]]
aprox "|G(j sqrt2)| = 1/6" [dict get $b magnitude] [expr {1.0/6.0}] 1e-9
aprox "fase em w=sqrt2 = -180" [expr {abs([dict get $b fase])}] 180.0 1e-6
set mg [::controle::margens {1} {1 3 2 0}]
aprox "margem de ganho = 6" [dict get $mg gm] 6.0 1e-3
aprox "margem de ganho = 15.563 dB" [dict get $mg gm_db] 15.563025 1e-3
aprox "wpc = sqrt(2)" [dict get $mg wpc] [expr {sqrt(2.0)}] 1e-3
aprox "margem de fase ~ 53.4 graus" [dict get $mg pm] 53.4 0.5
verifica "wgc entre 0.4 e 0.5" \
    [expr {[dict get $mg wgc] > 0.4 && [dict get $mg wgc] < 0.5}]

# ----- PID / Ziegler-Nichols -----
set zn [::controle::ziegler_nichols 6.0 4.442883]
aprox "ZN Kp = 3.6" [dict get $zn kp] 3.6 1e-9
aprox "ZN Ti = Pu/2" [dict get $zn ti] 2.221442 1e-6
aprox "ZN Td = Pu/8" [dict get $zn td] 0.555360 1e-6
set simP [::controle::simula_pid 1.0 0.0 0.0]
verifica "P: final perto de 1" [expr {abs([dict get $simP final] - 1.0) < 0.01}]
verifica "P: pico limitado" [expr {[dict get $simP pico] < 1.5}]
set simPID [::controle::simula_pid [dict get $zn kp] [dict get $zn ki] [dict get $zn kd]]
verifica "PID ZN: final perto de 1" \
    [expr {abs([dict get $simPID final] - 1.0) < 0.01}]
verifica "PID ZN: acomoda antes de 30 s" [expr {[dict get $simPID ts] < 30.0}]
verifica "PID ZN: pico finito e > 1" \
    [expr {[dict get $simPID pico] > 1.0 && [dict get $simPID pico] < 3.0}]
set simPI [::controle::simula_pid 1.0 0.2 0.0]
verifica "PI: erro em regime ~0" \
    [expr {abs([dict get $simPI final] - 1.0) < 0.01}]

# ----- Kalman / Ackermann -----
set a {{0 1} {-2 -3}}
set b {0 1}
verifica "posto controlabilidade = 2" \
    [expr {[::controle::posto [::controle::controlabilidade $a $b]] == 2}]
verifica "posto observabilidade = 2" \
    [expr {[::controle::posto [::controle::observabilidade $a {1 0}]] == 2}]
verifica "não controlável: posto 1" \
    [expr {[::controle::posto \
        [::controle::controlabilidade {{-1 0} {0 -2}} {1 0}]] == 1}]
verifica "não observável: posto 1" \
    [expr {[::controle::posto \
        [::controle::observabilidade {{-1 0} {0 -2}} {1 0}]] == 1}]
set k [::controle::ackermann $a $b {-2 -3}]
aprox "Ackermann K1 = 4" [lindex $k 0] 4.0 1e-9
aprox "Ackermann K2 = 2" [lindex $k 1] 2.0 1e-9
set fechada {{0 1} {-6 -5}}
set raizes [::controle::raizes [::controle::caracteristico2 $fechada]]
aprox "polos A-BK: -3" [lindex $raizes 0 0] -3.0 1e-9
aprox "polos A-BK: -2" [lindex $raizes 1 0] -2.0 1e-9
verifica "posto identidade 3 = 3" \
    [expr {[::controle::posto [::controle::identidade 3]] == 3}]
verifica "posto matriz nula = 0" \
    [expr {[::controle::posto {{0 0} {0 0}}] == 0}]

# ----- grafico e demo determinísticos -----
set grafico [::svg::grafico]
verifica "grafico começa com <svg" [string match "<svg*" $grafico]
verifica "grafico termina com </svg> e quebra de linha" \
    [string match "*</svg>\n" $grafico]
verifica "grafico determinístico" [expr {$grafico eq [::svg::grafico]}]
set caminho [file join $raiz assets grafico.svg]
set commitado ""
if {[file exists $caminho]} {
    set fh [open $caminho r]
    fconfigure $fh -translation binary -encoding utf-8
    set commitado [read $fh]
    close $fh
}
verifica "assets/grafico.svg é byte a byte o gerador" \
    [expr {$commitado eq $grafico}]
set textoDemo [::demo::executar]
verifica "demo menciona ARA 355" [string match "*ARA 355*" $textoDemo]
verifica "demo menciona K crítico = 6" \
    [string match "*K cr\u00edtico = 6.000000*" $textoDemo]
verifica "demo determinístico" [expr {$textoDemo eq [::demo::executar]}]

if {$falhas > 0} {
    puts "$falhas falha(s)!"
    exit 1
}
puts "[expr {$total - $falhas}]/$total testes passaram"
