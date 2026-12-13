# controle.tcl — núcleo matemático do ARA 355 (teoria de controle).
# Double com tolerância 1e-9 documentada; contagens (Routh, posto) exatas.
# Polinômios: listas de coeficientes em ordem decrescente de grau.
# Complexos: listas {re im}.

namespace eval ::controle {
    variable TOL 1e-9
    variable PI [expr {acos(-1.0)}]
}

# ---------- complexos ----------

proc ::controle::cadd {a b} {
    return [list [expr {[lindex $a 0] + [lindex $b 0]}] \
                 [expr {[lindex $a 1] + [lindex $b 1]}]]
}
proc ::controle::csub {a b} {
    return [list [expr {[lindex $a 0] - [lindex $b 0]}] \
                 [expr {[lindex $a 1] - [lindex $b 1]}]]
}
proc ::controle::cmul {a b} {
    lassign $a ar ai
    lassign $b br bi
    return [list [expr {$ar*$br - $ai*$bi}] [expr {$ar*$bi + $ai*$br}]]
}
proc ::controle::cdiv {a b} {
    lassign $a ar ai
    lassign $b br bi
    set d [expr {double($br)*$br + double($bi)*$bi}]
    return [list [expr {($ar*$br + $ai*$bi)/$d}] \
                 [expr {($ai*$br - $ar*$bi)/$d}]]
}
proc ::controle::cabs {a} {
    return [expr {hypot([lindex $a 0], [lindex $a 1])}]
}

# ---------- polinômios ----------

proc ::controle::grau {p} {
    set p [::controle::aparar $p]
    return [expr {[llength $p] - 1}]
}
proc ::controle::aparar {p} {
    while {[llength $p] > 1 && abs([lindex $p 0]) < 1e-14} {
        set p [lrange $p 1 end]
    }
    return $p
}
proc ::controle::poly_real {p x} {
    set acc 0.0
    foreach c $p { set acc [expr {$acc*$x + $c}] }
    return $acc
}
proc ::controle::poly_complexo {p z} {
    set acc {0.0 0.0}
    foreach c $p {
        set acc [::controle::cadd [::controle::cmul $acc $z] [list $c 0.0]]
    }
    return $acc
}
proc ::controle::poly_derivada {p} {
    set n [expr {[llength $p] - 1}]
    if {$n <= 0} { return {0.0} }
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        lappend out [expr {[lindex $p $i] * ($n - $i)}]
    }
    return $out
}
proc ::controle::poly_mul {a b} {
    set na [llength $a]
    set nb [llength $b]
    set out [lrepeat [expr {$na + $nb - 1}] 0.0]
    for {set i 0} {$i < $na} {incr i} {
        for {set j 0} {$j < $nb} {incr j} {
            set k [expr {$i + $j}]
            lset out $k [expr {[lindex $out $k] + [lindex $a $i]*[lindex $b $j]}]
        }
    }
    return $out
}
proc ::controle::poly_sub {a b} {
    set n [expr {max([llength $a], [llength $b])}]
    set a [concat [lrepeat [expr {$n - [llength $a]}] 0.0] $a]
    set b [concat [lrepeat [expr {$n - [llength $b]}] 0.0] $b]
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        lappend out [expr {[lindex $a $i] - [lindex $b $i]}]
    }
    return [::controle::aparar $out]
}

proc ::controle::cmp_complexo {a b} {
    if {[lindex $a 0] < [lindex $b 0] - 1e-9} { return -1 }
    if {[lindex $a 0] > [lindex $b 0] + 1e-9} { return 1 }
    if {[lindex $a 1] < [lindex $b 1]} { return -1 }
    if {[lindex $a 1] > [lindex $b 1]} { return 1 }
    return 0
}

# Raízes por Durand-Kerner (grau <= 6 na prática; determinístico).
proc ::controle::raizes {p} {
    set p [::controle::aparar $p]
    set n [expr {[llength $p] - 1}]
    if {$n <= 0} { return {} }
    if {$n == 1} {
        return [list [list [expr {-double([lindex $p 1])/[lindex $p 0]}] 0.0]]
    }
    # normaliza para mônico
    set lider [lindex $p 0]
    set mono {}
    foreach c $p { lappend mono [expr {double($c)/$lider}] }
    # chutes iniciais (0.4+0.9i)^k, distintos e determinísticos
    set raizes {}
    set atual {1.0 0.0}
    for {set k 0} {$k < $n} {incr k} {
        set atual [::controle::cmul $atual {0.4 0.9}]
        lappend raizes $atual
    }
    for {set iter 0} {$iter < 300} {incr iter} {
        set maior 0.0
        for {set i 0} {$i < $n} {incr i} {
            set zi [lindex $raizes $i]
            set num [::controle::poly_complexo $mono $zi]
            set den {1.0 0.0}
            for {set j 0} {$j < $n} {incr j} {
                if {$j == $i} continue
                set den [::controle::cmul $den \
                    [::controle::csub $zi [lindex $raizes $j]]]
            }
            set delta [::controle::cdiv $num $den]
            lset raizes $i [::controle::csub $zi $delta]
            set maior [expr {max($maior, [::controle::cabs $delta])}]
        }
        if {$maior < 1e-14} break
    }
    # limpa resíduos minúsculos e ordena (parte real, depois imaginária)
    set limpas {}
    foreach z $raizes {
        lassign $z re im
        if {abs($re) < 1e-12} { set re 0.0 }
        if {abs($im) < 1e-12} { set im 0.0 }
        lappend limpas [list $re $im]
    }
    return [lsort -command ::controle::cmp_complexo $limpas]
}

# ---------- função de transferência ----------

proc ::controle::polos {den} { return [::controle::raizes $den] }
proc ::controle::zeros {num} { return [::controle::raizes $num] }

proc ::controle::ganho_dc {num den} {
    set d0 [lindex $den end]
    if {abs($d0) < 1e-14} { return Inf }
    return [expr {double([lindex $num end])/$d0}]
}

# estavel | marginal | instavel, a partir dos polos
proc ::controle::estabilidade {den} {
    set marginal 0
    foreach p [::controle::polos $den] {
        set re [lindex $p 0]
        if {$re > 1e-9} { return instavel }
        if {abs($re) <= 1e-9} { set marginal 1 }
    }
    if {$marginal} { return marginal }
    return estavel
}

# Tipo do sistema e constantes de erro (Kp, Kv, Ka).
proc ::controle::constantes_erro {num den} {
    set tipo 0
    set d $den
    while {[llength $d] > 1 && abs([lindex $d end]) < 1e-14} {
        set d [lrange $d 0 end-1]
        incr tipo
    }
    # lim s->0 s^tipo G(s) = num(0)/d(0) após remover os integradores
    set limite [expr {double([lindex $num end])/[lindex $d end]}]
    set kp [expr {$tipo == 0 ? $limite : Inf}]
    set kv [expr {$tipo == 1 ? $limite : ($tipo == 0 ? 0.0 : Inf)}]
    set ka [expr {$tipo == 2 ? $limite : ($tipo < 2 ? 0.0 : Inf)}]
    return [dict create tipo $tipo kp $kp kv $kv ka $ka]
}

# Erro em regime para degrau/rampa/parábola unitários.
proc ::controle::erro_regime {num den entrada} {
    set c [::controle::constantes_erro $num $den]
    switch -- $entrada {
        degrau {
            set kp [dict get $c kp]
            if {$kp eq "Inf"} { return 0.0 }
            return [expr {1.0/(1.0 + $kp)}]
        }
        rampa {
            set kv [dict get $c kv]
            if {$kv eq "Inf"} { return 0.0 }
            if {$kv == 0.0} { return Inf }
            return [expr {1.0/$kv}]
        }
        parabola {
            set ka [dict get $c ka]
            if {$ka eq "Inf"} { return 0.0 }
            if {$ka == 0.0} { return Inf }
            return [expr {1.0/$ka}]
        }
    }
    error "entrada desconhecida: $entrada"
}

# ---------- Routh-Hurwitz ----------

# Devolve dict {linhas spd marginal}: tabela, nº de raízes no SPD e
# flag de linha nula (raízes sobre o eixo imaginário).
proc ::controle::routh {p} {
    set p [::controle::aparar $p]
    set n [expr {[llength $p] - 1}]
    set cols [expr {($n + 2)/2}]
    # duas primeiras linhas: coeficientes pares e ímpares
    set l0 {}
    set l1 {}
    for {set i 0} {$i <= $n} {incr i} {
        if {$i % 2 == 0} { lappend l0 [lindex $p $i] } else { lappend l1 [lindex $p $i] }
    }
    while {[llength $l0] < $cols} { lappend l0 0.0 }
    while {[llength $l1] < $cols} { lappend l1 0.0 }
    set linhas [list $l0 $l1]
    set marginal 0
    for {set r 2} {$r <= $n} {incr r} {
        set anterior [lindex $linhas end]
        set acima [lindex $linhas end-1]
        # linha nula: substitui pela derivada do polinômio auxiliar
        set todaZero 1
        foreach v $anterior { if {abs($v) > 1e-12} { set todaZero 0 } }
        if {$todaZero} {
            set marginal 1
            set grauAux [expr {$n - $r + 1}]
            set nova {}
            for {set j 0} {$j < $cols} {incr j} {
                set exp [expr {$grauAux - 2*$j}]
                if {$exp > 0} {
                    lappend nova [expr {[lindex $acima $j]*$exp}]
                } else {
                    lappend nova 0.0
                }
            }
            lset linhas end $nova
            set anterior $nova
        }
        # primeiro elemento zero (sem linha nula): epsilon
        if {abs([lindex $anterior 0]) < 1e-14} {
            lset anterior 0 1e-10
            lset linhas end $anterior
        }
        set nova {}
        set a0 [lindex $anterior 0]
        set b0 [lindex $acima 0]
        for {set j 0} {$j < $cols - 1} {incr j} {
            set a1 [lindex $anterior [expr {$j + 1}]]
            set b1 [lindex $acima [expr {$j + 1}]]
            lappend nova [expr {(double($a0)*$b1 - double($b0)*$a1)/$a0}]
        }
        lappend nova 0.0
        lappend linhas $nova
    }
    # trocas de sinal na primeira coluna
    set spd 0
    set sinalAnterior 0
    foreach linha $linhas {
        set v [lindex $linha 0]
        if {abs($v) < 1e-12} continue
        set sinal [expr {$v > 0 ? 1 : -1}]
        if {$sinalAnterior != 0 && $sinal != $sinalAnterior} { incr spd }
        set sinalAnterior $sinal
    }
    return [dict create linhas $linhas spd $spd marginal $marginal]
}

# Ganho crítico de malha fechada 1 + K*G(s), G = 1/den (num = 1):
# maior K >= 0 sem raízes no SPD, por bisseção sobre o critério de Routh.
proc ::controle::ganho_critico {den} {
    set spdEm [list apply {{den k} {
        set p $den
        lset p end [expr {[lindex $p end] + $k}]
        return [dict get [::controle::routh $p] spd]
    }} $den]
    if {[{*}$spdEm 0.0] > 0} { return 0.0 }
    set lo 0.0
    set hi 1.0
    while {[{*}$spdEm $hi] == 0 && $hi < 1e12} {
        set lo $hi
        set hi [expr {$hi*2.0}]
    }
    for {set i 0} {$i < 200} {incr i} {
        set meio [expr {($lo + $hi)/2.0}]
        if {[{*}$spdEm $meio] == 0} { set lo $meio } else { set hi $meio }
    }
    return [expr {($lo + $hi)/2.0}]
}

# Frequência de oscilação no ganho crítico (cúbica a s^3+b s^2+c s+d:
# polinômio auxiliar b s^2 + d, w = sqrt(d/b) com d = den(0)+Kcrit).
proc ::controle::frequencia_critica {den kcrit} {
    set b [lindex $den 1]
    set d [expr {[lindex $den end] + $kcrit}]
    return [expr {sqrt(double($d)/$b)}]
}

# Ziegler-Nichols (malha fechada) a partir de Ku e Pu.
proc ::controle::ziegler_nichols {ku pu} {
    set kp [expr {0.6*$ku}]
    set ti [expr {$pu/2.0}]
    set td [expr {$pu/8.0}]
    return [dict create kp $kp ti $ti td $td \
        ki [expr {$kp/$ti}] kd [expr {$kp*$td}]]
}

# ---------- resposta ao degrau ----------

# Métricas do sistema padrão wn^2/(s^2+2 zeta wn s+wn^2).
proc ::controle::metricas_segunda_ordem {zeta wn} {
    variable PI
    if {$zeta >= 1.0} {
        return [dict create overshoot 0.0 pico 1.0 tp Inf \
            ts [expr {4.0/($zeta*$wn)}] wd 0.0]
    }
    set wd [expr {$wn*sqrt(1.0 - $zeta*$zeta)}]
    set mp [expr {exp(-$PI*$zeta/sqrt(1.0 - $zeta*$zeta))}]
    return [dict create overshoot $mp pico [expr {1.0 + $mp}] \
        tp [expr {$PI/$wd}] ts [expr {4.0/($zeta*$wn)}] wd $wd]
}

# Resposta analítica ao degrau (subamortecido e crítico/super via RK4
# genérico fica em simula_degrau; aqui a forma fechada subamortecida).
proc ::controle::degrau_segunda_ordem {zeta wn t} {
    if {$t <= 0} { return 0.0 }
    if {$zeta < 1.0} {
        set wd [expr {$wn*sqrt(1.0 - $zeta*$zeta)}]
        set fase [expr {acos($zeta)}]
        return [expr {1.0 - exp(-$zeta*$wn*$t)/sqrt(1.0 - $zeta*$zeta) \
            * sin($wd*$t + $fase)}]
    }
    # zeta >= 1: integração RK4 do espaço de estados
    set h 0.0005
    set y 0.0
    set v 0.0
    set tempo 0.0
    while {$tempo < $t - 1e-12} {
        set passo [expr {min($h, $t - $tempo)}]
        lassign [::controle::rk4_segunda $zeta $wn $y $v $passo] y v
        set tempo [expr {$tempo + $passo}]
    }
    return $y
}
proc ::controle::rk4_segunda {zeta wn y v h} {
    set f [list apply {{zeta wn y v} {
        return [list $v [expr {$wn*$wn*(1.0 - $y) - 2.0*$zeta*$wn*$v}]]
    }} $zeta $wn]
    lassign [{*}$f $y $v] k1y k1v
    lassign [{*}$f [expr {$y + $h/2*$k1y}] [expr {$v + $h/2*$k1v}]] k2y k2v
    lassign [{*}$f [expr {$y + $h/2*$k2y}] [expr {$v + $h/2*$k2v}]] k3y k3v
    lassign [{*}$f [expr {$y + $h*$k3y}] [expr {$v + $h*$k3v}]] k4y k4v
    return [list \
        [expr {$y + $h/6.0*($k1y + 2*$k2y + 2*$k3y + $k4y)}] \
        [expr {$v + $h/6.0*($k1v + 2*$k2v + 2*$k3v + $k4v)}]]
}

# 1ª ordem 1/(tau s+1): valor no degrau.
proc ::controle::degrau_primeira_ordem {tau t} {
    return [expr {1.0 - exp(-$t/$tau)}]
}

# ---------- lugar das raízes ----------

proc ::controle::assintotas {num den} {
    variable PI
    set polos [::controle::polos $den]
    set zeros [::controle::zeros $num]
    set dif [expr {[llength $polos] - [llength $zeros]}]
    if {$dif <= 0} {
        return [dict create quantidade 0 centroide 0.0 angulos {}]
    }
    set soma 0.0
    foreach p $polos { set soma [expr {$soma + [lindex $p 0]}] }
    foreach z $zeros { set soma [expr {$soma - [lindex $z 0]}] }
    set angulos {}
    for {set k 0} {$k < $dif} {incr k} {
        lappend angulos [expr {(2*$k + 1)*180.0/$dif}]
    }
    return [dict create quantidade $dif \
        centroide [expr {$soma/$dif}] angulos $angulos]
}

# Pontos de breakaway/break-in: raízes reais de dK/ds = 0 com K > 0,
# K(s) = -den(s)/num(s). Devolve lista de {s K}.
proc ::controle::breakaway {num den} {
    set dDeriv [::controle::poly_derivada $den]
    set nDeriv [::controle::poly_derivada $num]
    set eq [::controle::poly_sub \
        [::controle::poly_mul $dDeriv $num] \
        [::controle::poly_mul $den $nDeriv]]
    set out {}
    foreach z [::controle::raizes $eq] {
        if {abs([lindex $z 1]) > 1e-7} continue
        set s [lindex $z 0]
        set nv [::controle::poly_real $num $s]
        if {abs($nv) < 1e-12} continue
        set k [expr {-[::controle::poly_real $den $s]/$nv}]
        if {$k > 1e-9} { lappend out [list $s $k] }
    }
    return $out
}

# ---------- frequência: Bode e margens ----------

proc ::controle::resposta_frequencia {num den w} {
    set jw [list 0.0 $w]
    set g [::controle::cdiv \
        [::controle::poly_complexo $num $jw] \
        [::controle::poly_complexo $den $jw]]
    set mag [::controle::cabs $g]
    return [dict create magnitude $mag \
        db [expr {20.0*log10($mag)}] \
        fase [expr {atan2([lindex $g 1], [lindex $g 0])*180.0/acos(-1.0)}] \
        complexo $g]
}

# Margens de ganho/fase por varredura logarítmica + bisseção.
# Fase desenrolada (unwrap) a partir de w pequeno.
proc ::controle::margens {num den} {
    set n 4000
    set wmin 1e-4
    set wmax 1e4
    set amostras {}
    set faseAnterior ""
    set voltas 0.0
    for {set i 0} {$i <= $n} {incr i} {
        set w [expr {$wmin*pow($wmax/$wmin, $i/double($n))}]
        set r [::controle::resposta_frequencia $num $den $w]
        set fase [dict get $r fase]
        if {$faseAnterior ne ""} {
            if {$fase - $faseAnterior > 180.0} { set voltas [expr {$voltas - 360.0}] }
            if {$fase - $faseAnterior < -180.0} { set voltas [expr {$voltas + 360.0}] }
        }
        set faseAnterior $fase
        lappend amostras [list $w [dict get $r magnitude] [expr {$fase + $voltas}]]
    }
    # cruzamento de fase -180 (margem de ganho)
    set wpc ""
    set gm Inf
    set gmDb Inf
    for {set i 1} {$i <= $n} {incr i} {
        lassign [lindex $amostras [expr {$i - 1}]] w0 m0 f0
        lassign [lindex $amostras $i] w1 m1 f1
        if {($f0 + 180.0) * ($f1 + 180.0) <= 0 && $f0 != $f1} {
            set frac [expr {(-180.0 - $f0)/($f1 - $f0)}]
            set wpc [expr {$w0*pow($w1/$w0, $frac)}]
            set mag [::controle::cabs [dict get \
                [::controle::resposta_frequencia $num $den $wpc] complexo]]
            set gm [expr {1.0/$mag}]
            set gmDb [expr {20.0*log10($gm)}]
            break
        }
    }
    # cruzamento de ganho |G| = 1 (margem de fase)
    set wgc ""
    set pm Inf
    for {set i 1} {$i <= $n} {incr i} {
        lassign [lindex $amostras [expr {$i - 1}]] w0 m0 f0
        lassign [lindex $amostras $i] w1 m1 f1
        if {($m0 - 1.0) * ($m1 - 1.0) <= 0 && $m0 != $m1} {
            set frac [expr {(log10(1.0) - log10($m0))/(log10($m1) - log10($m0))}]
            set wgc [expr {$w0*pow($w1/$w0, $frac)}]
            set fase [expr {$f0 + $frac*($f1 - $f0)}]
            set pm [expr {180.0 + $fase}]
            break
        }
    }
    return [dict create gm $gm gm_db $gmDb wpc $wpc pm $pm wgc $wgc]
}

# ---------- simulação PID (planta 1/(s(s+1)(s+2))) ----------

# y''' + 3y'' + 2y' = u; u = Kp(r-y) + Ki*int(r-y) - Kd*y' (derivada
# na medição). RK4, degrau unitário. Devolve dict de métricas.
proc ::controle::simula_pid {kp ki kd {tfim 30.0} {h 0.002}} {
    set estado {0.0 0.0 0.0 0.0}
    set deriv [list apply {{kp ki kd estado} {
        lassign $estado y v a integral
        set erro [expr {1.0 - $y}]
        set u [expr {$kp*$erro + $ki*$integral - $kd*$v}]
        return [list $v $a [expr {$u - 3.0*$a - 2.0*$v}] $erro]
    }} $kp $ki $kd]
    set pico 0.0
    set tPico 0.0
    set ts 0.0
    set passos [expr {int($tfim/$h)}]
    for {set i 0} {$i <= $passos} {incr i} {
        set t [expr {$i*$h}]
        set y [lindex $estado 0]
        if {$y > $pico} { set pico $y; set tPico $t }
        if {abs($y - 1.0) > 0.02} { set ts $t }
        if {$i == $passos} break
        set k1 [{*}$deriv $estado]
        set e2 {}
        foreach s $estado d $k1 { lappend e2 [expr {$s + $h/2.0*$d}] }
        set k2 [{*}$deriv $e2]
        set e3 {}
        foreach s $estado d $k2 { lappend e3 [expr {$s + $h/2.0*$d}] }
        set k3 [{*}$deriv $e3]
        set e4 {}
        foreach s $estado d $k3 { lappend e4 [expr {$s + $h*$d}] }
        set k4 [{*}$deriv $e4]
        set novo {}
        foreach s $estado d1 $k1 d2 $k2 d3 $k3 d4 $k4 {
            lappend novo [expr {$s + $h/6.0*($d1 + 2*$d2 + 2*$d3 + $d4)}]
        }
        set estado $novo
    }
    return [dict create pico $pico overshoot [expr {max(0.0, $pico - 1.0)}] \
        t_pico $tPico ts $ts final [lindex $estado 0]]
}

# ---------- espaço de estados: Kalman e Ackermann ----------

proc ::controle::mat_mul {a b} {
    set n [llength $a]
    set m [llength [lindex $b 0]]
    set p [llength $b]
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        set linha {}
        for {set j 0} {$j < $m} {incr j} {
            set soma 0.0
            for {set k 0} {$k < $p} {incr k} {
                set soma [expr {$soma + [lindex $a $i $k]*[lindex $b $k $j]}]
            }
            lappend linha $soma
        }
        lappend out $linha
    }
    return $out
}
proc ::controle::mat_vec {a v} {
    set out {}
    foreach linha $a {
        set soma 0.0
        foreach x $linha y $v { set soma [expr {$soma + $x*$y}] }
        lappend out $soma
    }
    return $out
}
proc ::controle::identidade {n} {
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        set linha [lrepeat $n 0.0]
        lset linha $i 1.0
        lappend out $linha
    }
    return $out
}
proc ::controle::posto {mat} {
    set m $mat
    set linhas [llength $m]
    set cols [llength [lindex $m 0]]
    set posto 0
    set r 0
    for {set c 0} {$c < $cols && $r < $linhas} {incr c} {
        # pivô parcial
        set piv $r
        set melhor 0.0
        for {set i $r} {$i < $linhas} {incr i} {
            if {abs([lindex $m $i $c]) > $melhor} {
                set melhor [expr {abs([lindex $m $i $c])}]
                set piv $i
            }
        }
        if {$melhor < 1e-10} continue
        if {$piv != $r} {
            set tmp [lindex $m $r]
            lset m $r [lindex $m $piv]
            lset m $piv $tmp
        }
        set pivo [lindex $m $r $c]
        for {set i 0} {$i < $linhas} {incr i} {
            if {$i == $r} continue
            set fator [expr {double([lindex $m $i $c])/$pivo}]
            if {abs($fator) < 1e-14} continue
            set nova {}
            foreach x [lindex $m $i] y [lindex $m $r] {
                lappend nova [expr {$x - $fator*$y}]
            }
            lset m $i $nova
        }
        incr posto
        incr r
    }
    return $posto
}
proc ::controle::mat_inversa {mat} {
    set n [llength $mat]
    set m {}
    for {set i 0} {$i < $n} {incr i} {
        set linha [lindex $mat $i]
        for {set j 0} {$j < $n} {incr j} {
            lappend linha [expr {$i == $j ? 1.0 : 0.0}]
        }
        lappend m $linha
    }
    for {set c 0} {$c < $n} {incr c} {
        set piv $c
        set melhor 0.0
        for {set i $c} {$i < $n} {incr i} {
            if {abs([lindex $m $i $c]) > $melhor} {
                set melhor [expr {abs([lindex $m $i $c])}]
                set piv $i
            }
        }
        if {$melhor < 1e-12} { error "matriz singular" }
        if {$piv != $c} {
            set tmp [lindex $m $c]
            lset m $c [lindex $m $piv]
            lset m $piv $tmp
        }
        set pivo [lindex $m $c $c]
        set nova {}
        foreach x [lindex $m $c] { lappend nova [expr {double($x)/$pivo}] }
        lset m $c $nova
        for {set i 0} {$i < $n} {incr i} {
            if {$i == $c} continue
            set fator [lindex $m $i $c]
            if {abs($fator) < 1e-14} continue
            set nova {}
            foreach x [lindex $m $i] y [lindex $m $c] {
                lappend nova [expr {$x - $fator*$y}]
            }
            lset m $i $nova
        }
    }
    set out {}
    foreach linha $m { lappend out [lrange $linha $n end] }
    return $out
}

# Matriz de controlabilidade [B AB ... A^(n-1)B] (B vetor coluna).
proc ::controle::controlabilidade {a b} {
    set n [llength $a]
    set colunas [list $b]
    set atual $b
    for {set i 1} {$i < $n} {incr i} {
        set atual [::controle::mat_vec $a $atual]
        lappend colunas $atual
    }
    set out {}
    for {set i 0} {$i < $n} {incr i} {
        set linha {}
        foreach col $colunas { lappend linha [lindex $col $i] }
        lappend out $linha
    }
    return $out
}
# Matriz de observabilidade [C; CA; ...] (C vetor linha).
proc ::controle::observabilidade {a c} {
    set n [llength $a]
    set linhas [list $c]
    set atual $c
    for {set i 1} {$i < $n} {incr i} {
        # atual * A
        set nova {}
        for {set j 0} {$j < $n} {incr j} {
            set soma 0.0
            for {set k 0} {$k < $n} {incr k} {
                set soma [expr {$soma + [lindex $atual $k]*[lindex $a $k $j]}]
            }
            lappend nova $soma
        }
        set atual $nova
        lappend linhas $atual
    }
    return $linhas
}

# Ackermann: K tal que eig(A - B K) = polos desejados (reais).
proc ::controle::ackermann {a b polosDesejados} {
    set n [llength $a]
    # polinômio desejado s^n + a1 s^(n-1) + ... + an
    set poly {1.0}
    foreach p $polosDesejados {
        set poly [::controle::poly_mul $poly [list 1.0 [expr {-$p}]]]
    }
    # phi(A) = A^n + a1 A^(n-1) + ... + an I
    set potencias [list [::controle::identidade $n]]
    for {set i 1} {$i <= $n} {incr i} {
        lappend potencias [::controle::mat_mul $a [lindex $potencias end]]
    }
    set phi {}
    for {set i 0} {$i < $n} {incr i} {
        set linha [lrepeat $n 0.0]
        for {set k 0} {$k <= $n} {incr k} {
            set coef [lindex $poly [expr {$n - $k}]]
            set pot [lindex $potencias $k]
            for {set j 0} {$j < $n} {incr j} {
                lset linha $j [expr {[lindex $linha $j] + $coef*[lindex $pot $i $j]}]
            }
        }
        lappend phi $linha
    }
    set ctrb [::controle::controlabilidade $a $b]
    set inv [::controle::mat_inversa $ctrb]
    set ultimaLinha [lindex $inv end]
    # K = e_n^T Ctrb^-1 phi(A)
    set k {}
    for {set j 0} {$j < $n} {incr j} {
        set soma 0.0
        for {set i 0} {$i < $n} {incr i} {
            set soma [expr {$soma + [lindex $ultimaLinha $i]*[lindex $phi $i $j]}]
        }
        lappend k $soma
    }
    return $k
}

# Polinômio característico 2x2: s^2 - tr(A) s + det(A).
proc ::controle::caracteristico2 {a} {
    set tr [expr {[lindex $a 0 0] + [lindex $a 1 1]}]
    set det [expr {[lindex $a 0 0]*[lindex $a 1 1] \
        - [lindex $a 0 1]*[lindex $a 1 0]}]
    return [list 1.0 [expr {-$tr}] $det]
}
