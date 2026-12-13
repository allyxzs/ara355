# cli.tcl — interface de linha de comando do ARA 355.

namespace eval ::cli {}

proc ::cli::ajuda {} {
    puts stderr "ARA 355 — Teoria de Controle em Tcl"
    puts stderr "Uso: ./bin/ara355 <comando> \[argumentos\]"
    puts stderr "Comandos:"
    puts stderr "  --version          mostra a versão"
    puts stderr "  demo               demonstração determinística"
    puts stderr "  polos              polos/zeros e estabilidade"
    puts stderr "  routh \[K\]          Routh-Hurwitz de s³+3s²+2s+K"
    puts stderr "  degrau \[zeta wn\]   métricas do degrau de 2ª ordem"
    puts stderr "  lugar              lugar das raízes"
    puts stderr "  bode               Bode e margens"
    puts stderr "  pid                Ziegler-Nichols e simulação PID"
    puts stderr "  kalman             controlabilidade/observabilidade/Ackermann"
    puts stderr "  serve \[--port 3550\] interface web em 127.0.0.1"
    return 1
}

proc ::cli::executar {args} {
    set comando [lindex $args 0]
    set resto [lrange $args 1 end]
    switch -- $comando {
        "--version" {
            puts "ARA 355 1.0.0"
            return 0
        }
        "demo" {
            puts -nonewline [::demo::executar]
            return 0
        }
        "polos" {
            foreach {rotulo den} {
                "1/(s²+2s+2)" {1 2 2}
                "1/(s(s+1)(s+2))" {1 3 2 0}
                "1/(s²+1)" {1 0 1}
                "1/(s-1)" {1 -1}
            } {
                set partes {}
                foreach p [::controle::polos $den] {
                    lappend partes [::formato::complexo $p]
                }
                puts "$rotulo: polos [join $partes {, }] — [::controle::estabilidade $den]"
            }
            set z [::controle::zeros {1 3 2}]
            puts "zeros de (s²+3s+2)/(...): [::formato::complexo [lindex $z 0]], [::formato::complexo [lindex $z 1]]"
            puts "ganho DC de 10/(s+2) = [::formato::f6 [::controle::ganho_dc {10} {1 2}]]"
            return 0
        }
        "routh" {
            set k [lindex $resto 0]
            if {$k eq ""} { set k 6 }
            if {![string is double -strict $k]} { return [::cli::ajuda] }
            set r [::controle::routh [list 1 3 2 $k]]
            puts "Tabela de Routh de s³+3s²+2s+[::formato::f6 $k]:"
            set grau 3
            foreach linha [dict get $r linhas] {
                set partes {}
                foreach v $linha { lappend partes [::formato::f6 $v] }
                puts "  s^$grau: [join $partes {  }]"
                incr grau -1
            }
            puts "raízes no SPD: [dict get $r spd]; marginal: [dict get $r marginal]"
            puts "K crítico = [::formato::f6 [::controle::ganho_critico {1 3 2 0}]]"
            return 0
        }
        "degrau" {
            set zeta [lindex $resto 0]
            set wn [lindex $resto 1]
            if {$zeta eq ""} { set zeta 0.5 }
            if {$wn eq ""} { set wn 2.0 }
            if {![string is double -strict $zeta] || ![string is double -strict $wn]
                || $zeta < 0 || $wn <= 0} { return [::cli::ajuda] }
            set m [::controle::metricas_segunda_ordem $zeta $wn]
            puts "Sistema wn²/(s²+2·zeta·wn·s+wn²), zeta=$zeta, wn=$wn:"
            puts "  overshoot = [::formato::f6 [expr {[dict get $m overshoot]*100}]]%"
            puts "  pico = [::formato::f6 [dict get $m pico]] em tp = [::formato::f6 [dict get $m tp]] s"
            puts "  acomodação (2%) ~ [::formato::f6 [dict get $m ts]] s"
            foreach t {0.5 1.0 1.813799 3.0 6.0} {
                puts "  y($t) = [::formato::f6 [::controle::degrau_segunda_ordem $zeta $wn $t]]"
            }
            return 0
        }
        "lugar" {
            set ba [lindex [::controle::breakaway {1} {1 2 0}] 0]
            puts "K/(s(s+2)): breakaway em s = [::formato::f6 [lindex $ba 0]], K = [::formato::f6 [lindex $ba 1]]"
            set as [::controle::assintotas {1} {1 3 2 0}]
            puts "K/(s(s+1)(s+2)): [dict get $as quantidade] assíntotas, centroide = [::formato::f6 [dict get $as centroide]]"
            puts "  ângulos: [join [dict get $as angulos] {, }] graus"
            set ba2 [::controle::breakaway {1} {1 3 2 0}]
            foreach ponto $ba2 {
                puts "  breakaway candidato: s = [::formato::f6 [lindex $ponto 0]], K = [::formato::f6 [lindex $ponto 1]]"
            }
            return 0
        }
        "bode" {
            foreach w {0.1 0.5 1.0 2.0 10.0} {
                set r [::controle::resposta_frequencia {1} {1 3 2 0} $w]
                puts "w=[::formato::f6 $w]: [::formato::f6 [dict get $r db]] dB, fase [::formato::f6 [dict get $r fase]] graus"
            }
            set mg [::controle::margens {1} {1 3 2 0}]
            puts "margem de ganho = [::formato::f6 [dict get $mg gm]] ([::formato::f6 [dict get $mg gm_db]] dB) em w = [::formato::f6 [dict get $mg wpc]]"
            puts "margem de fase = [::formato::f6 [dict get $mg pm]] graus em w = [::formato::f6 [dict get $mg wgc]]"
            return 0
        }
        "pid" {
            set kcrit [::controle::ganho_critico {1 3 2 0}]
            set wcrit [::controle::frequencia_critica {1 3 2 0} $kcrit]
            set pu [expr {2.0*acos(-1.0)/$wcrit}]
            set zn [::controle::ziegler_nichols $kcrit $pu]
            puts "Ku = [::formato::f6 $kcrit], Pu = [::formato::f6 $pu] s"
            puts "ZN PID: Kp = [::formato::f6 [dict get $zn kp]], Ti = [::formato::f6 [dict get $zn ti]], Td = [::formato::f6 [dict get $zn td]]"
            puts "        Ki = [::formato::f6 [dict get $zn ki]], Kd = [::formato::f6 [dict get $zn kd]]"
            foreach {rotulo kp ki kd} [list \
                "P (Kp=1)" 1.0 0.0 0.0 \
                "PI (Kp=1, Ki=0.2)" 1.0 0.2 0.0 \
                "PID ZN" [dict get $zn kp] [dict get $zn ki] [dict get $zn kd]] {
                set s [::controle::simula_pid $kp $ki $kd]
                puts "$rotulo: pico = [::formato::f6 [dict get $s pico]], ts ~ [::formato::f6 [dict get $s ts]] s, final = [::formato::f6 [dict get $s final]]"
            }
            return 0
        }
        "kalman" {
            set a {{0 1} {-2 -3}}
            set b {0 1}
            puts "A = \[\[0 1\] \[-2 -3\]\], B = \[0 1\], C = \[1 0\]"
            puts "posto da controlabilidade = [::controle::posto [::controle::controlabilidade $a $b]]"
            puts "posto da observabilidade = [::controle::posto [::controle::observabilidade $a {1 0}]]"
            set a2 {{-1 0} {0 -2}}
            puts "A = diag(-1,-2), B = \[1 0\]: posto = [::controle::posto [::controle::controlabilidade $a2 {1 0}]] (não controlável)"
            set k [::controle::ackermann $a $b {-2 -3}]
            puts "Ackermann (polos -2, -3): K = \[[::formato::lista $k]\]"
            set bk {}
            foreach linha $b {
                set l {}
                foreach kj $k { lappend l [expr {$linha*$kj}] }
                lappend bk $l
            }
            set fechada {}
            foreach la $a lbk $bk {
                set l {}
                foreach x $la y $lbk { lappend l [expr {$x - $y}] }
                lappend fechada $l
            }
            set raizes [::controle::raizes [::controle::caracteristico2 $fechada]]
            puts "polos de A-BK: [::formato::complexo [lindex $raizes 0]], [::formato::complexo [lindex $raizes 1]]"
            return 0
        }
        "serve" {
            set porta 3550
            if {[llength $resto] == 2 && [lindex $resto 0] eq "--port"} {
                set porta [lindex $resto 1]
            } elseif {[llength $resto] != 0} {
                return [::cli::ajuda]
            }
            if {![string is integer -strict $porta] || $porta < 1 || $porta > 65535} {
                return [::cli::ajuda]
            }
            ::web::servir $porta
            return 0
        }
        default {
            return [::cli::ajuda]
        }
    }
}
