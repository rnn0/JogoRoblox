# Jogo no Roblox

Jogo de Roblox feito em **Luau**, com o código no Git e sincronizado com o
Roblox Studio pelo **Rojo**. O objetivo é atrair muitos jogadores e monetizar
(Game Passes, Developer Products, Premium Payouts).

## Claude Code Game Studios (instalado)

Este repositório usa o template [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
(v1.3.0, licença MIT — veja `docs/ccgs/LICENSE`). Ele dá ao Claude Code um
"estúdio" de agentes (designer, programador, QA, economia, etc.), ~75 skills
(comandos `/algo`) e hooks que checam commits, escritas e leituras.

Adaptado para Roblox:

- `project.yaml` → `engine.name: Roblox`, linguagem Luau
- `.claude/agents/roblox-specialist.md` → agente especialista em Roblox/Luau/Rojo
- `.claude/rules/luau-code.md` → regras de código Luau (servidor autoritativo, DataStore, `ProcessReceipt` etc.)
- `docs/engine-reference/roblox/` → referência da plataforma e boas práticas de monetização
- Linha `Roblox` em `.claude/engines/engines.tsv` (`rojo serve` / `rojo build`)

### Como usar

1. Instale o [Claude Code](https://code.claude.com/docs/en/setup), Git (no Windows, o
   Git for Windows traz o Bash que os hooks usam) e Python 3.
2. Abra o terminal **na pasta raiz do repositório** e rode `claude`.
3. Comece com um destes:
   - `/start` — pergunta em que ponto você está e indica o caminho
   - `/brainstorm` — gerar ideias de jogo
   - `/prototype <sua ideia>` — faz um protótipo rápido **no navegador** para testar se a ideia é divertida (não é Roblox ainda; serve para validar a ideia)
   - `/next-step` — diz qual é o próximo passo
4. Para programar o jogo de verdade, peça ao Claude para usar o `roblox-specialist`
   (ex.: "crie o sistema de moedas com DataStore").

Nada disso precisa de chave de API paga: tudo roda dentro da sua assinatura do
Claude Code. O único acesso à internet dos hooks é uma checagem diária de
versão nova do template no GitHub; para desligar:
`/project-settings --local updates.check=false`.

### Ferramentas do Roblox (grátis)

- [Roblox Studio](https://create.roblox.com/)
- [Rojo](https://github.com/rojo-rbx/rojo) (CLI + plugin do Studio)
- Opcionais: `selene` (lint), `stylua` (formatação), `wally` (pacotes)
