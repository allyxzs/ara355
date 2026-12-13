# web.tcl — servidor HTTP mínimo em Tcl (socket é core), só 127.0.0.1.

namespace eval ::web {
    variable porta 3550
}

proc ::web::responder {canal codigo tipo corpo} {
    set textos {200 OK 400 {Bad Request} 404 {Not Found} 405 {Method Not Allowed}}
    set bytes [encoding convertto utf-8 $corpo]
    fconfigure $canal -translation binary -encoding binary
    puts -nonewline $canal "HTTP/1.1 $codigo [dict get $textos $codigo]\r\n"
    puts -nonewline $canal "Content-Type: $tipo\r\n"
    puts -nonewline $canal "Content-Length: [string length $bytes]\r\n"
    puts -nonewline $canal "Connection: close\r\n\r\n"
    puts -nonewline $canal $bytes
    flush $canal
    close $canal
}

proc ::web::json_erro {canal codigo mensagem} {
    ::web::responder $canal $codigo "application/json; charset=utf-8" \
        "{\"erro\":\"$mensagem\"}\n"
}

proc ::web::pagina {} {
    set linhas {
        {<!DOCTYPE html>}
        {<html lang="pt-BR">}
        {<head><meta charset="utf-8"><title>ARA 355 — Teoria de Controle</title></head>}
        {<body style="background:#0d1117;color:#e6edf3;font-family:monospace;text-align:center">}
        {<h1>ARA 355 — Teoria de Controle em Tcl</h1>}
        {<p><em>"O sistema, sob controle."</em></p>}
        {<img src="/api/grafico.svg" alt="Degrau e lugar das raízes" width="760">}
        {<p>API: /api/routh?k=6 · /api/degrau?zeta=0.5&amp;wn=2 · /api/margens</p>}
        {</body></html>}
        {}
    }
    return [join $linhas \n]
}

proc ::web::parametro {query nome} {
    foreach par [split $query &] {
        set eq [string first = $par]
        if {$eq < 0} continue
        if {[string range $par 0 [expr {$eq - 1}]] eq $nome} {
            return [string range $par [expr {$eq + 1}] end]
        }
    }
    return ""
}
proc ::web::numero {query nome padrao} {
    set v [::web::parametro $query $nome]
    if {$v eq ""} { return $padrao }
    if {![string is double -strict $v]} { return "" }
    return $v
}

proc ::web::atender {canal endereco portaCliente} {
    fconfigure $canal -blocking 1 -translation crlf -encoding utf-8
    if {[gets $canal linha] < 0} { close $canal; return }
    # consome os cabeçalhos
    while {[gets $canal cab] > 0} {}
    lassign [split $linha " "] metodo caminho
    if {$metodo ne "GET"} {
        ::web::json_erro $canal 405 "método não permitido"
        return
    }
    set q [string first ? $caminho]
    if {$q >= 0} {
        set rota [string range $caminho 0 [expr {$q - 1}]]
        set query [string range $caminho [expr {$q + 1}] end]
    } else {
        set rota $caminho
        set query ""
    }
    switch -- $rota {
        "/" {
            ::web::responder $canal 200 "text/html; charset=utf-8" [::web::pagina]
        }
        "/api/grafico.svg" {
            ::web::responder $canal 200 "image/svg+xml; charset=utf-8" [::svg::grafico]
        }
        "/api/routh" {
            set k [::web::numero $query k ""]
            if {$k eq ""} {
                ::web::json_erro $canal 400 "parâmetro k numérico é obrigatório"
                return
            }
            set p [list 1 3 2 $k]
            set r [::controle::routh $p]
            set kcrit [::controle::ganho_critico {1 3 2 0}]
            set corpo [format "{\"k\":%s,\"spd\":%d,\"marginal\":%s,\"k_critico\":%s}\n" \
                [::formato::f6 $k] [dict get $r spd] \
                [expr {[dict get $r marginal] ? "true" : "false"}] \
                [::formato::f6 $kcrit]]
            ::web::responder $canal 200 "application/json; charset=utf-8" $corpo
        }
        "/api/degrau" {
            set zeta [::web::numero $query zeta ""]
            set wn [::web::numero $query wn ""]
            if {$zeta eq "" || $wn eq "" || $zeta < 0 || $wn <= 0} {
                ::web::json_erro $canal 400 "parâmetros: zeta >= 0, wn > 0"
                return
            }
            set m [::controle::metricas_segunda_ordem $zeta $wn]
            set tp [dict get $m tp]
            set tpJson [expr {$tp eq "Inf" ? "null" : [::formato::f6 $tp]}]
            set corpo [format "{\"zeta\":%s,\"wn\":%s,\"overshoot\":%s,\"pico\":%s,\"tp\":%s,\"ts\":%s}\n" \
                [::formato::f6 $zeta] [::formato::f6 $wn] \
                [::formato::f6 [dict get $m overshoot]] \
                [::formato::f6 [dict get $m pico]] $tpJson \
                [::formato::f6 [dict get $m ts]]]
            ::web::responder $canal 200 "application/json; charset=utf-8" $corpo
        }
        "/api/margens" {
            set mg [::controle::margens {1} {1 3 2 0}]
            set corpo [format "{\"sistema\":\"1/(s(s+1)(s+2))\",\"gm\":%s,\"gm_db\":%s,\"wpc\":%s,\"pm_graus\":%s,\"wgc\":%s}\n" \
                [::formato::f6 [dict get $mg gm]] \
                [::formato::f6 [dict get $mg gm_db]] \
                [::formato::f6 [dict get $mg wpc]] \
                [::formato::f6 [dict get $mg pm]] \
                [::formato::f6 [dict get $mg wgc]]]
            ::web::responder $canal 200 "application/json; charset=utf-8" $corpo
        }
        default {
            ::web::json_erro $canal 404 "rota não encontrada: $rota"
        }
    }
}

proc ::web::servir {porta} {
    socket -server ::web::atender -myaddr 127.0.0.1 $porta
    puts "ARA 355 ouvindo em http://127.0.0.1:$porta/ (Ctrl+C para parar)"
    flush stdout
    vwait ::web::paraSempre
}
