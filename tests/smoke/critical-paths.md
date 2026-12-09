# Smoke Test: Critical Paths

**Purpose**: Run these 10-15 checks in under 15 minutes before any QA hand-off.
**Run via**: `/smoke-check` (which reads this file)
**Update**: Add new entries when new core systems are implemented.

## Build e testes (sempre)

1. `rojo build default.project.json -o build/game.rbxlx` e `rojo build test.project.json -o build/test.rbxlx` terminam sem erro
2. O lugar de teste mostra `[Testes] N ok, 0 falharam` com N > 0
3. A checagem do GitHub (`Checks`) está verde no último commit da `main`

## Estabilidade (sempre)

4. `place/Despertar.rbxl` com `rojo serve` abre e o Play no Studio entra no jogo sem erro vermelho no Output
5. O jogador nasce na Praça do Coreto e consegue andar, pular e esquivar (Shift)

## Mecânica principal (atualizar a cada sprint)

<!-- Acrescente aqui a mecânica principal de cada sprint quando ela existir -->
6. [Combo M1 acerta um Capanga e o número de dano aparece — quando Combate existir]
7. [Rolar um Fragmento dá um poder e ele aparece na tela Poderes — quando a Roleta existir]

## Dados

8. Sair e voltar mantém poderes, MultiChips e nível (lugar publicado, `PlayerData_dev`) — quando Dados do jogador existir
9. Dois servidores não carregam o mesmo jogador ao mesmo tempo — quando Dados do jogador existir

## Desempenho

10. O `PerfMonitor` mostra o servidor abaixo de 8 ms por quadro com 2–4 clientes locais (60 fps) — quando o laço do servidor existir
11. Sem crescimento de memória em 5 minutos de jogo — quando o ciclo principal existir
