# Evidência: roleta de Fragmentos jogável (roleta 001, 002, 003 parcial, 004 parcial, 005 provisório)

**Status**: aguardando o teste do Renan no Studio. A lógica (chances, sorteio, garantia, gravação) tem 484 testes no harness local.

## Como testar
`git pull`, `rojo build default.project.json -o jogo.rbxlx`, abrir, **F5**. No Studio você começa com 20 Fragmentos de Poder, 10 do Mundo do Espírito e 10 do Mundo da Broca (só no Studio; nada no jogo dá Fragmento ainda).

1. Botão **ROLAR PODER** (canto inferior direito) abre o painel. Escolha o tipo de Fragmento e aperte **Rolar**.
2. Depois de ~2,5 s o resultado aparece (nome do poder e raridade na cor da raridade). Clicar no texto depois de 0,8 s pula a animação.
3. O primeiro poder que sai já fica equipado no espaço 1. Na lista "Seus poderes", os botões 1/2/3 equipam o poder em cada espaço. Teclas **1, 2, 3** (painel fechado) escolhem o poder ativo para lutar.
4. Com o painel aberto, o clique não ataca.

## O que conferir
- [ ] As chances mostradas somam 100% e mudam para só Lendário/Insano quando falta 1 rolagem para a garantia ("Lendário ou melhor garantido em 1 rolagem").
- [ ] Cada rolagem gasta exatamente 1 Fragmento (o número no botão do tipo cai de 1) e o poder aparece na lista.
- [ ] Fragmento do Mundo do Espírito só dá Guardião de Punho ou Guardião do Tempo; o da Broca só dá poderes da Broca.
- [ ] Rolar logo depois de tomar dano do inimigo é recusado ("Saia do combate para rolar.") e nada é gasto.
- [ ] Clicar em Rolar várias vezes rápido não gasta mais de 1 por rolagem aceita.
- [ ] Insano (1%, pode demorar): tela escura com "INSANO" e faixa no topo para todos.
- [ ] O poder equipado muda o que o clique faz (Guardião de Punho bate à distância, Broca de perto) e o dano de M1 acompanha a raridade.
- [ ] Parar o jogo e abrir de novo: os poderes continuam (a gravação do Studio usa o armazenamento de teste).

Ainda não existe: efeito de revelação final do GDD, aviso de Lendário no chat local, poção de sorte, Fragmento pago, tabela "Detalhes" completa (poder × raridade) e Liberar.
