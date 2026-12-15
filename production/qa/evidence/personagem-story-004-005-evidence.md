# Evidência: estados, esquiva e controles (personagem 004 e 005)

**Status**: aguardando o teste do Renan no Studio. Lógica pura testada (462 testes no harness local).

## Como testar
`git pull`, `rojo build default.project.json -o jogo.rbxlx`, abrir, **F5**. Controles: WASD anda, **botão esquerdo = M1**, **Shift = esquiva**.

## O que conferir
- [ ] Sem apertar nenhuma tecla de andar, Shift joga o personagem ~13 studs para trás (60 × 0,22) em um instante; andando, joga para o lado que está andando.
- [ ] Apertar Shift de novo antes de 1,2 s não faz nada (a recarga é do cliente e do servidor; no Output não deve aparecer erro).
- [ ] Bater de frente numa parede: a esquiva para na parede, não atravessa.
- [ ] Esquivar quando um inimigo está terminando o aviso (atributo `TelegraphProgress` perto de 1): você não perde vida (Hp do personagem não cai); esquivar tarde demais, perde.
- [ ] Atordoado por um inimigo (atributo `CombatState` = `Stunned` no personagem): anda devagar (~5), o clique e o Shift não saem; depois do atordoamento volta tudo.
- [ ] Enquanto bate (clique), anda mais devagar (metade).
- [ ] Cair no vazio ainda renasce em 5 s.

Não existe ainda: "PERFEITO!" (esquiva perfeita), rastro bonito, bloqueio de menu e habilidades em preparação.
