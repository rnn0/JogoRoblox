# Evidência: personagem, câmera e renascer (personagem-e-controles 003)

**Status**: aguardando o teste do Renan no Studio. Código e testes unitários (417 no harness local) passam.

## Como testar

1. `git pull`, `rojo build default.project.json -o jogo.rbxlx`, abrir no Studio, **F5 (Play)**.
2. Seu personagem deve aparecer sozinho (o jogo cria o personagem só depois de carregar os dados).

## O que conferir

- [ ] Girar a roda do mouse: o zoom fica entre 10 e 28 studs, nunca em primeira pessoa; Shift não liga o travamento de câmera.
- [ ] O menu do Roblox (Esc) não mostra o botão de reset do personagem.
- [ ] Chegue perto do acampamento de teste (70 studs à frente) e deixe os inimigos baterem. Sua vida (atributo `Hp` do personagem no Explorer) cai de 12 em 12. Com vida 0, o corpo NÃO se desmonta, a barra do Roblox mostra 1 e, 5 s depois, você renasce com vida cheia.
- [ ] O Output não mostra erros em vermelho.

Cole aqui um print do Explorer com o atributo `Hp` do personagem e um print do Output.
