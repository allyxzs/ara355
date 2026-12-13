# Changelog

## 1.0.0 — 2026-12-12

- Lançamento inicial do ARA 355, agente de teoria de controle em
  Tcl (só Tcl core, zero pacotes externos).
- Polos/zeros por Durand-Kerner, ganho DC, estabilidade BIBO e
  constantes de erro Kp/Kv/Ka por tipo do sistema.
- Critério de Routh-Hurwitz com linha nula (marginal), ganho crítico
  K = 6 de 1/(s(s+1)(s+2)) por bisseção e frequência de oscilação.
- Resposta ao degrau de 1ª/2ª ordem: overshoot, tempo de pico e de
  acomodação, forma fechada subamortecida.
- Lugar das raízes: assíntotas, centroide e breakaway.
- Bode e margens de ganho/fase por varredura logarítmica.
- PID por Ziegler-Nichols com simulação RK4 (P/PI/PID comparados).
- Controlabilidade/observabilidade de Kalman e alocação de polos
  por Ackermann.
- CLI, demo determinístico, interface web local e API JSON.
