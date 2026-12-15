# Habilidades Q/E/R: ciclo (001) e golpes (003): o que testar no Studio

Build: `rojo build default.project.json -o jogo.rbxlx`, abrir no Studio, F5 (Play).
Sem poder sorteado, o jogo usa o primeiro poder do catálogo (Guardião de Punho, Comum). Para testar outros poderes: rolar, equipar e apertar 1/2/3.

- [ ] Aparece uma barra com Q, E e R (nome da habilidade) no rodapé.
- [ ] Q (Rajada): sai uma caixa turquesa, e o inimigo leva 8 golpes de 6 em 1,2 s; só o último o atordoa/empurra.
- [ ] E (Soco Distante): sai uma faixa longa depois de ~0,25 s, 30 de dano.
- [ ] Apertar Q de novo antes de 6 s não faz nada, e a barra mostra o tempo que falta.
- [ ] Durante o preparo, clicar (M1) e apertar outra tecla não faz nada.
- [ ] Shift durante o preparo cancela a habilidade (nenhum golpe sai), e a recarga continua.
- [ ] Trocar de poder (1/2/3): as recargas são separadas por poder.
- [ ] Saída do Output sem erro vermelho.

Ainda NÃO existem (histórias 004-007): projétil andando, avanço do personagem, congelar o tempo, escudo, Contra-ataque (R do Guardião de Punho dá "unsupported"). Lâminas Suspensas, Punho Foguete, Investida e Perfuração Total acertam a faixa de uma vez, provisório.

## Tempo Parado (R do Guardião do Tempo) e Soco Temporal (E), história 006
Para testar, role até sair o Guardião do Tempo (ou equipe-o) e aperte R perto de um inimigo.
- [ ] Os inimigos em volta (até 14 studs) ficam parados por 2 s, sem andar nem atacar.
- [ ] Se estavam no meio de um ataque, o aviso para e continua depois do mesmo ponto.
- [ ] Quando o tempo volta, a vida deles cai de uma vez e eles são empurrados.
- [ ] Logo depois não dá para congelar o mesmo inimigo por 4 s.
- [ ] E (Soco Temporal) deixa o inimigo mais lento por 2 s.

## Contra-ataque (R do Guardião de Punho) e Escudo Giratório (E do Núcleo), história 007
- [ ] R (Punho): brilho por 1 s; se um inimigo atacar nesse tempo, você não leva dano e ele leva 40 e fica atordoado.
- [ ] R sem inimigo atacando: nada acontece e a recarga de 8 s corre.
- [ ] Dois golpes juntos: só o primeiro é anulado.
- [ ] E (Núcleo, com escudo): metade do dano por 2 s; esquivar não tira o escudo.

## Projéteis (004) e avanços (005)
- [ ] Guardião do Tempo, Q (Lâminas): 5 lâminas em leque saem depois de ~0,15 s; num inimigo parado acertam umas 3 (10 cada).
- [ ] Núcleo Espiral, Q (Punho Foguete): atravessa e acerta dois inimigos em fila (28 cada).
- [ ] Projétil que bate numa parede não machuca quem está atrás.
- [ ] Shift antes de a lâmina sair cancela o disparo.
- [ ] Broca Espiral, Q (Investida): o personagem avança ~28 studs e quem está no caminho leva 18.
- [ ] Núcleo Espiral, R (Perfuração Total): avança ~12 studs, 4 golpes de 14.
