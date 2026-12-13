# demo.tcl — demonstração determinística do ARA 355.

namespace eval ::demo {}

proc ::demo::executar {} {
    set l {}
    lappend l "ARA 355 — Teoria de Controle em Tcl"
    lappend l {"O sistema, sob controle."}
    lappend l ""

    lappend l "== Polos, zeros e estabilidade =="
    set polos [::controle::polos {1 2 2}]
    lappend l "  1/(s²+2s+2): polos [::formato::complexo [lindex $polos 0]], [::formato::complexo [lindex $polos 1]] (estável)"
    lappend l "  ganho DC de 10/(s+2) = [::formato::f6 [::controle::ganho_dc {10} {1 2}]]"
    lappend l "  s³+3s²+2s: [::controle::estabilidade {1 3 2 0}] (integrador na origem)"
    lappend l ""

    lappend l "== Routh-Hurwitz =="
    set r [::controle::routh {1 6 11 6}]
    lappend l "  s³+6s²+11s+6: [dict get $r spd] raiz(es) no SPD (estável)"
    set r [::controle::routh {1 2 2 40}]
    lappend l "  s³+2s²+2s+40: [dict get $r spd] raiz(es) no SPD (instável)"
    set kcrit [::controle::ganho_critico {1 3 2 0}]
    set wcrit [::controle::frequencia_critica {1 3 2 0} $kcrit]
    lappend l "  malha K/(s(s+1)(s+2)): K crítico = [::formato::f6 $kcrit], oscila em w = [::formato::f6 $wcrit] rad/s"
    lappend l ""

    lappend l "== Resposta ao degrau (2ª ordem, zeta=0.5, wn=2) =="
    set m [::controle::metricas_segunda_ordem 0.5 2.0]
    lappend l "  overshoot Mp = [::formato::f6 [expr {[dict get $m overshoot]*100}]]%, pico = [::formato::f6 [dict get $m pico]]"
    lappend l "  tempo de pico = [::formato::f6 [dict get $m tp]] s, acomodação (2%) ~ [::formato::f6 [dict get $m ts]] s"
    lappend l "  1ª ordem tau=0.5: y(tau) = [::formato::f6 [::controle::degrau_primeira_ordem 0.5 0.5]] (63.2%)"
    set e1 [::controle::erro_regime {5} {1 2 0} rampa]
    lappend l "  erro em regime à rampa de 5/(s(s+2)): Kv = 2.5, e = [::formato::f6 $e1]"
    lappend l ""

    lappend l "== Lugar das raízes e frequência =="
    set ba [lindex [::controle::breakaway {1} {1 2 0}] 0]
    lappend l "  K/(s(s+2)): breakaway em s = [::formato::f6 [lindex $ba 0]] com K = [::formato::f6 [lindex $ba 1]]"
    set as [::controle::assintotas {1} {1 3 2 0}]
    lappend l "  K/(s(s+1)(s+2)): centroide = [::formato::f6 [dict get $as centroide]], assíntotas a [join [dict get $as angulos] {, }] graus"
    set mg [::controle::margens {1} {1 3 2 0}]
    lappend l "  margens de 1/(s(s+1)(s+2)): GM = [::formato::f6 [dict get $mg gm]] ([::formato::f6 [dict get $mg gm_db]] dB), PM = [::formato::f6 [dict get $mg pm]] graus"
    set bode [::controle::resposta_frequencia {1} {1 1} 1.0]
    lappend l "  Bode de 1/(s+1) em w=1: [::formato::f6 [dict get $bode db]] dB, fase [::formato::f6 [dict get $bode fase]] graus"
    lappend l ""

    lappend l "== PID (Ziegler-Nichols) e espaço de estados =="
    set pu [expr {2.0*acos(-1.0)/$wcrit}]
    set zn [::controle::ziegler_nichols $kcrit $pu]
    lappend l "  Ku = [::formato::f6 $kcrit], Pu = [::formato::f6 $pu] s -> Kp = [::formato::f6 [dict get $zn kp]], Ki = [::formato::f6 [dict get $zn ki]], Kd = [::formato::f6 [dict get $zn kd]]"
    set simP [::controle::simula_pid 1.0 0.0 0.0]
    set simPID [::controle::simula_pid [dict get $zn kp] [dict get $zn ki] [dict get $zn kd]]
    lappend l "  só P (Kp=1): pico = [::formato::f6 [dict get $simP pico]], final = [::formato::f6 [dict get $simP final]]"
    lappend l "  PID ZN: pico = [::formato::f6 [dict get $simPID pico]], acomodação ~ [::formato::f6 [dict get $simPID ts]] s, final = [::formato::f6 [dict get $simPID final]]"
    set a {{0 1} {-2 -3}}
    set b {0 1}
    set ctrb [::controle::controlabilidade $a $b]
    set obsv [::controle::observabilidade $a {1 0}]
    lappend l "  Kalman: posto controlabilidade = [::controle::posto $ctrb], observabilidade = [::controle::posto $obsv] (n=2)"
    set k [::controle::ackermann $a $b {-2 -3}]
    lappend l "  Ackermann (polos -2, -3): K = \[[::formato::lista $k]\]"
    return "[join $l \n]\n"
}
