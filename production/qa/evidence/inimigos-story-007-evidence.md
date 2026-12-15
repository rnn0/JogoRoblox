# Evidência: inimigos no mundo (inimigos-e-ia 007)

**Status**: aguardando o teste do Renan no Studio. O código e os testes unitários (387 no harness local) já passam; esta parte só se confere no Studio.

## Como testar (Windows, Studio em português)

1. No repositório: `git pull`, depois `rojo build default.project.json -o jogo.rbxlx` e abra `jogo.rbxlx` no Studio (ou use `rojo serve` com um place vazio).
2. Aperte **F5 (Play)** com um personagem. Os inimigos ficam em um acampamento de teste a 70 studs à frente do ponto de nascimento (Z negativo).
3. No Explorer, abra `Workspace > Enemies`: devem aparecer 4 modelos (3 `Enemy_capanga_*` e 1 `Enemy_arremessador_*`), roxos e azul-acinzentado.

## O que conferir

- [ ] Ao chegar a menos de ~40 studs, os inimigos andam até você e param na sua frente (ficam girando perto, 6 a 8 studs, quando não têm "ficha").
- [ ] No máximo 2 inimigos por vez fazem o aviso (atributos `TelegraphEndsAt` diferentes de -1 no Explorer, em cada modelo).
- [ ] Selecione um inimigo, olhe `HumanoidRootPart`: **Network Owner** deve ser o servidor (no Output: `print(workspace.Enemies:GetChildren()[1].HumanoidRootPart:GetNetworkOwner())` na linha de comando deve dar `nil`).
- [ ] Se você correr para longe (mais de 80 studs do acampamento) eles voltam ao ponto.
- [ ] O aviso vermelho desenhado no chão e a vida tirada do jogador ainda NÃO aparecem: dependem de histórias seguintes (desenho do aviso e registro do jogador na vida).

Cole aqui um print do Explorer com os atributos de um inimigo atacando.
