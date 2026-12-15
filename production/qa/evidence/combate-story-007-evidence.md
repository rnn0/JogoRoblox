# Evidência: golpe do jogador (combate 007)

**Status**: aguardando o teste do Renan no Studio. O código e os testes unitários (448 no harness local) já passam; esta parte só se confere no Studio.

## Como testar (Windows, Studio em português)

1. `git pull`, depois `rojo build default.project.json -o jogo.rbxlx` e abra `jogo.rbxlx` no Studio.
2. **F5 (Play)**. Ainda não existe a roleta: no Studio, quem não tem poder usa o primeiro poder do catálogo (Guardião de Punho, comum, sem despertar). Fora do Studio, sem poder equipado, o clique não faz nada.
3. Ande até o acampamento de teste (70 studs à frente do ponto de nascimento, Z negativo) e **clique com o botão esquerdo** apontando para um inimigo.

## O que conferir

- [ ] Cada clique tira vida do inimigo (atributo `Hp` do modelo em `Workspace > Enemies`): golpes 1, 2 e 3 tiram 5 cada; o 4º tira 10 e o combo recomeça no 1º se você ficar mais de 1 s sem clicar.
- [ ] O inimigo atingido é empurrado: leve = pouquinho; o 4º golpe (pesado) lança o inimigo para trás e para cima.
- [ ] O inimigo atordoado (atributo `CombatState` = `Stunned`) por 0,3 s nos golpes 1–3 e 0,6 s no 4º.
- [ ] Clicar rápido demais (mais de 3 por segundo) não bate mais rápido: o intervalo mínimo é 0,3 s.
- [ ] Clicar com o inimigo atrás de uma parede ou fora da área (caixa de 5×6 a 7 studs à frente) não tira vida.
- [ ] Inimigo que está preparando o ataque (atributo `TelegraphProgress` subindo): um golpe leve antes da metade cancela o ataque; depois da metade o ataque sai mesmo assim; o golpe pesado sempre cancela.
- [ ] Matar o inimigo: ele some em ~1 s e renasce depois de 15 s.

Número mostrado na tela (38 do Soco Distante) e brilho do acerto ainda NÃO existem: dependem das histórias de Habilidades e Efeitos.

Cole aqui um print do Output / Explorer com a vida de um inimigo caindo.
