<p align="center">
  <img src="assets/logo.svg" alt="Logo do ARA 355" width="180">
</p>

<h1 align="center">ARA 355 — Teoria de Controle em Tcl</h1>

<p align="center"><em>"O sistema, sob controle."</em></p>

<p align="center">
  <img src="assets/print.png" alt="Terminal executando o demo do ARA 355" width="820">
</p>

<p align="center">
  <img src="assets/demo.gif" alt="Animação do demo do ARA 355" width="820">
</p>

Agente de **teoria de controle** da família ARA, de **allyxzs**,
escrito em **Tcl** (8.6+) com **zero pacotes externos** — só o Tcl
core (o `socket` da interface web também é core) e um harness de
testes próprio.

A teoria de controle estuda como fazer um sistema dinâmico seguir
uma referência: onde estão os polos, se a malha fechada é estável,
quanto ela oscila antes de acomodar, e que controlador (P, PI,
PID, realimentação de estados) entrega o comportamento pedido.
Este agente calcula tudo isso para os exemplos clássicos da
disciplina, com os valores conferidos nos testes.

## O que ele calcula

- **Polos, zeros e estabilidade**: raízes de polinômios por
  Durand-Kerner (complexos à mão), ganho DC e classificação
  estável/marginal/instável pelos polos.
- **Critério de Routh-Hurwitz**: tabela completa, contagem de
  raízes no semiplano direito, linha nula (caso marginal) e o
  **ganho crítico** da malha `K/(s(s+1)(s+2))` por bisseção sobre o
  critério — **K = 6**, oscilando em `w = √2` rad/s.
- **Resposta ao degrau**: métricas de 2ª ordem (overshoot
  `Mp = exp(-πζ/√(1-ζ²))`, tempo de pico, acomodação de 2%),
  forma fechada subamortecida e 1ª ordem (`y(τ) = 63,2%`).
- **Erro em regime**: tipo do sistema (nº de integradores) e
  constantes `Kp/Kv/Ka` — ex.: `5/(s(s+2))` é tipo 1, `Kv = 2,5`,
  erro à rampa `0,4`.
- **Lugar das raízes**: assíntotas (centroide e ângulos) e pontos
  de breakaway (`K/(s(s+2))`: **s = -1 com K = 1**;
  `K/(s(s+1)(s+2))`: centroide -1, ângulos 60°/180°/300°).
- **Frequência**: Bode (magnitude em dB e fase) e **margens** de
  ganho/fase por varredura logarítmica — para `1/(s(s+1)(s+2))`,
  GM = 6 (15,56 dB) e PM ≈ 53,4°.
- **PID por Ziegler-Nichols**: de `Ku = 6` e `Pu = 4,442883 s`
  saem `Kp = 3,6`, `Ki ≈ 1,620569`, `Kd ≈ 1,999297`; simulação RK4
  da planta comparando P, PI e PID (o ZN é agressivo: pico ≈ 1,73).
- **Espaço de estados**: matrizes de Kalman (controlabilidade e
  observabilidade, posto por eliminação gaussiana) e alocação de
  polos por **Ackermann** — para `A = [[0,1],[-2,-3]]`, `B = [0,1]`
  e polos desejados -2/-3, `K = [4, 2]`, conferido pelos polos de
  `A - BK`.

Tudo é **determinístico**: doubles com tolerância de `1e-9`
documentada e formatação fixa (`%.6f`).

<p align="center">
  <img src="assets/grafico.svg" alt="Resposta ao degrau e lugar das raízes" width="760">
</p>

## Demonstração

```
$ ./bin/ara355 demo
ARA 355 — Teoria de Controle em Tcl
"O sistema, sob controle."

== Polos, zeros e estabilidade ==
  1/(s²+2s+2): polos -1.000000 - 1.000000i, -1.000000 + 1.000000i (estável)
  ganho DC de 10/(s+2) = 5.000000
  s³+3s²+2s: marginal (integrador na origem)

== Routh-Hurwitz ==
  s³+6s²+11s+6: 0 raiz(es) no SPD (estável)
  s³+2s²+2s+40: 2 raiz(es) no SPD (instável)
  malha K/(s(s+1)(s+2)): K crítico = 6.000000, oscila em w = 1.414214 rad/s

== Resposta ao degrau (2ª ordem, zeta=0.5, wn=2) ==
  overshoot Mp = 16.303353%, pico = 1.163034
  tempo de pico = 1.813799 s, acomodação (2%) ~ 4.000000 s
  1ª ordem tau=0.5: y(tau) = 0.632121 (63.2%)
  erro em regime à rampa de 5/(s(s+2)): Kv = 2.5, e = 0.400000

== Lugar das raízes e frequência ==
  K/(s(s+2)): breakaway em s = -1.000000 com K = 1.000000
  K/(s(s+1)(s+2)): centroide = -1.000000, assíntotas a 60.0, 180.0, 300.0 graus
  margens de 1/(s(s+1)(s+2)): GM = 6.000000 (15.563025 dB), PM = 53.410746 graus
  Bode de 1/(s+1) em w=1: -3.010300 dB, fase -45.000000 graus

== PID (Ziegler-Nichols) e espaço de estados ==
  Ku = 6.000000, Pu = 4.442883 s -> Kp = 3.600000, Ki = 1.620569, Kd = 1.999297
  só P (Kp=1): pico = 1.144619, final = 1.000049
  PID ZN: pico = 1.731522, acomodação ~ 13.618000 s, final = 0.999908
  Kalman: posto controlabilidade = 2, observabilidade = 2 (n=2)
  Ackermann (polos -2, -3): K = [4.000000, 2.000000]
```

## Comandos

```
./bin/ara355 --version        # ARA 355 1.0.0
./bin/ara355 demo             # demonstração completa
./bin/ara355 polos            # polos/zeros e estabilidade
./bin/ara355 routh 6          # tabela de Routh de s³+3s²+2s+K
./bin/ara355 degrau 0.5 2     # métricas do degrau (zeta, wn)
./bin/ara355 lugar            # lugar das raízes
./bin/ara355 bode             # Bode e margens
./bin/ara355 pid              # Ziegler-Nichols + simulação
./bin/ara355 kalman           # Kalman e Ackermann
./bin/ara355 serve            # web local em http://127.0.0.1:3550/
```

## Interface web

`./bin/ara355 serve [--port 3550]` sobe um servidor mínimo
(`socket` do Tcl core) ouvindo **só em 127.0.0.1**:

- `/` — página inicial com o gráfico;
- `/api/routh?k=6` — raízes no SPD, marginal e K crítico;
- `/api/degrau?zeta=0.5&wn=2` — overshoot, pico, tp e ts;
- `/api/margens` — margens de ganho/fase de `1/(s(s+1)(s+2))`;
- `/api/grafico.svg` — o gráfico acima.

Parâmetros inválidos respondem **400**, rotas desconhecidas **404**
e métodos diferentes de GET **405**.

## Como rodar

Requer **Tcl 8.6+** (`tclsh`). Zero pacotes: nada para instalar
além do interpretador. O lançador acha o `tclsh` via `$TCLSH`,
`~/tcl` (compilado em home), PATH ou caminhos usuais, e força
UTF-8 (`LC_ALL=C.UTF-8`), pois o Tcl lê os scripts na codificação
do locale:

```
./bin/ara355 demo
make test      # roda os testes
make grafico   # regenera assets/grafico.svg
```

Sem `tclsh` no sistema, compile o Tcl em home a partir do tarball
oficial: `./configure --prefix=$HOME/tcl && make && make install`
na pasta `unix/` das fontes.

## Estrutura

```
bin/ara355            lançador (acha o tclsh, força UTF-8)
src/main.tcl          ponto de entrada (bootstrap ASCII)
src/controle.tcl      núcleo: polos, Routh, degrau, Bode, PID, Kalman
src/demo.tcl          demonstração determinística
src/cli.tcl           comandos da linha de comando
src/web.tcl           servidor local e API JSON
src/svg.tcl           grafico.svg gerado à mão pelo código
src/formato.tcl       formatação de números e complexos
tests/testes.tcl      harness próprio de testes
tools/gerar_svg.tcl   regenera assets/grafico.svg
tools/make_gifs.py    gera assets/demo.gif e assets/print.png
assets/               logo.svg, grafico.svg, demo.gif, print.png
```

## Licença

MIT — veja [LICENSE](LICENSE). Projeto de **allyxzs**, família ARA.
