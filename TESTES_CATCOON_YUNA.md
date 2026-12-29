# Testes manuais da Yuna e do Catcoon

Versão de referência **1.9.63**. A [ficha da personagem](FICHA_YUNA.md) reúne as regras, e o [histórico](CHANGELOG_YUNA.md) registra as mudanças. Este roteiro cobre o que ainda vale testar com o jogo aberto.

O servidor de teste já confirmou a aparição no local da morte, o retorno pelo tronco, a recuperação pelo Kit de Mudança, o bloqueio da oferenda durante a espera de 30 segundos e a preservação do nome e da coleira. Também foram testados o ritual de nove vidas, o fragmento de uma vida e a cura no cochilo. Os atalhos de itens, confiança, mana, vidas e morte forçada também foram conferidos no servidor. A primeira tabela registra observações no cliente em single-player. A [segunda tabela](#simulações-da-1958) reúne as simulações. Na lista completa, a coluna de resultado indica o que já foi exercitado.

## Recuo experimental nas baías da 2.2.2

Servidor dedicado DST 768999. Os mesmos pontos das duas baías do teste anterior foram usados. Em cada caso, a Yuna chamou o Kitty na superfície. Após o Kitty chegar, a Yuna acionou o Retreat. Um tronco real, vinculado ao Kitty, ficou no ponto de partida.

| Cenário | Follow anterior | Follow atual | Retreat atual |
| --- | --- | --- | --- |
| Baía A, 61,6 u em linha reta | 642,6 u em 116,6 s | 335,3 u em 66,0 s | 303,6 u em 58,8 s. Entrou no tronco. |
| Baía B, 89,7 u em linha reta | 638,2 u em 121,1 s | 414,1 u em 91,6 s | 393,0 u em 75,4 s. Entrou no tronco. |
| Seed 70430979, baía de 93,2 u em linha reta | — | 528,5 u em 108,9 s | 490,6 u em 93,5 s. Entrou no tronco. |

Os três recuos tiveram zero amostras em água e zero chamadas de resgate na água. O maior deslocamento observado no Retreat foi de 0,64 u entre amostras de 0,10 s. Os três usaram uma busca pelos tiles. O teste confirmou a entrada pelo compartimento de filhotes da toca. O cenário removeu criaturas com capacidade de ataque para controlar o efeito de inimigos.

O grafo de regiões avalia a distância entre os centros e as ligações registradas. Ele representou a volta comprida na baía A. A grade de tiles confirmou a ligação pelo corredor superior esquerdo. A busca usa essa passagem nas duas baías e valida os trechos do recuo com folga lateral. O teste da seed usou geração nova com a configuração padrão, a seed confirmada pelo dedicado e uma baía escolhida nesse mundo. O save das capturas não foi usado.

A [telemetria da atualização](tools/retreat_roundtrip_2_2_2.json) guarda os pontos e resultados. A suíte de regressão em Lua 5.1 passou em inglês e português. Os números de CPU e memória abaixo pertencem à edição inicial da 2.2.2 e antecedem a busca por tiles e o Retreat experimental.

## Follow de longa distância na 2.2.2

Servidor dedicado DST 768999, sem interface, em cópias do mesmo mapa de superfície com 301 regiões. O console chamou o manipulador do botão Seguir. As Yunas foram simuladas no servidor. Os Catcoons usaram física, IA e locomoção do jogo. As posições iniciais foram preparadas antes do chamado.

| Controle de um Catcoon | Opção desligada | Opção ligada |
| --- | ---: | ---: |
| Chegada | 23,3 s | 23,3 s |
| Buscas experimentais | 0 | 0 |
| CPU média do processo, em % de um núcleo lógico | 18,65% | 18,63% |
| Pico amostrado de memória privada do processo | 1.330,12 MiB | 1.329,33 MiB |

As duas janelas duraram cerca de 95 s. Nesse percurso, a navegação nativa já contornava a água. A diferença observada não é uma estimativa do custo do planejador em uso.

| Carga com 10 Catcoons e os mesmos destinos | Opção desligada | Opção ligada |
| --- | ---: | ---: |
| Chegaram nos primeiros 140 s | 8/10 | 10/10 |
| CPU média do processo, em % de um núcleo lógico | 24,57% | 15,88% |
| Percentil 95 de CPU nas janelas de aproximadamente 250 ms | 30,02% | 53,78% |
| Memória privada do processo no início | 1.332,70 MiB | 1.358,26 MiB |
| Pico amostrado de memória privada | 1.332,70 MiB | 1.358,41 MiB |
| Crescimento do início até o pico dentro da rodada | 0,00 MiB | 0,15 MiB |

Os dois Catcoons que ficavam na margem completaram voltas de aproximadamente 648 e 644 unidades em 117,5 s e 121,9 s, com uma busca experimental por viagem. O maior deslocamento amostrado entre posições consecutivas foi de 0,86 unidade no grupo. Durante as viagens, as amostras de posição passaram pelo teste de terreno caminhável sem barcos.

A CPU média ficou menor e as janelas de maior uso ficaram mais altas nessa comparação. A diferença de cerca de 26 MiB entre os picos já existia quase toda no começo das rodadas. Esses números descrevem duas execuções do processo inteiro. Eles não isolam o custo do algoritmo, nem medem o maior tempo de tick. A rodada ligada durou 150 s. Para o quadro acima, os dois processos foram comparados na janela comum de cerca de 140 s.

A suíte Lua 5.1 passou em inglês e português, com 84 verificações registradas por idioma. O teste isolado do planejador verificou chegada pelo desvio, terreno desconectado, fila de busca, espera sobre água e 1.000 ciclos de planejar e cancelar. A diferença final na memória Lua foi de 0,00 KiB, arredondada a duas casas, após coleta completa. Esse teste usa um grafo simulado.

O dedicado salvou um chamado ativo na 2.2.1. A 2.2.2 reabriu o mesmo save e preservou o nome, a ordem Seguir e a indicação de chamado pendente. O Kitty manteve 129,25 HP, nível 8, 17 XP e confiança 94. O planejamento anterior não estava gravado no save.

No teste funcional, o Kitty chegou normalmente no trajeto curto, aguardou quando a Yuna foi colocada na água e aceitou um novo Follow depois do cancelamento.

As [amostras da comparação](tools/follow_2_2_2_metrics.csv) registram as quatro rodadas usadas nas tabelas. O controle antecedeu o ajuste das margens. A medição de carga ligada usou o código empacotado.

O [executor Windows](tools/test_follow_dedicated.py) mede tempo acumulado de CPU e memória privada do processo em amostras de aproximadamente 250 ms. O [cenário Lua](tools/test_follow_dedicated.lua) registra chegadas e deslocamentos. Os números incluem o servidor inteiro e variam com o mapa, a máquina e as entidades simuladas. O mapa foi escolhido por ter voltas terrestres naturais. Ele é diferente do save das capturas.

## Ida e volta nas baías da 2.2.2

O [cenário dedicado](tools/test_follow_roundtrip.lua) repetiu as duas rotas que haviam travado na versão com Follow nativo e acrescentou uma baía com 158,8 unidades de separação em linha reta. Foi usada uma cópia descartável do mapa de 301 regiões, com a mesma versão do mod entregue para publicação. O cenário usa o manipulador de ordens da superfície. Na fase com o Follow experimental ativo, cada Kitty tinha uma toca no lado inicial. A ordem Retreat foi dada depois da chegada à Yuna e o teste verificou a entrada pelo compartimento nativo da toca.

| Caso | Follow nativo com criaturas | Follow nativo após a remoção | Follow experimental por terra | Retreat após chegar |
| --- | --- | --- | --- | --- |
| Baía A, 61,6 u em linha reta | Parou a 35,2 u da Yuna | Parou no mesmo ponto | 642,6 u em 116,6 s | Após 165 s, continuava do outro lado, a 37,3 u da toca. |
| Baía B, 89,7 u em linha reta | Parou a 56,3 u da Yuna | Parou no mesmo ponto | 638,2 u em 121,1 s | Após 165 s, continuava do outro lado, a 56,7 u da toca. |
| Baía longa, 158,8 u em linha reta | Chegou em 28,7 s | Chegou em 28,6 s | 166,9 u em 28,3 s, sem acionar o planejador | Entrou na toca em 29,9 s. |
| Controle curto, 19 u em linha reta | — | — | Chegou em 3,5 s, sem acionar o planejador | Entrou na toca em 4,5 s. |

A fase nativa com criaturas e a fase limpa tiveram janelas de 55 s. O monitor registrou golpes, troca de alvos, perseguição próxima e estado de ameaça. Nas duas falhas nativas não houve registro desses eventos. Na fase limpa, o cenário removeu 340 criaturas com capacidade de ataque e verificou novas aparições durante o teste. Yuna recebeu proteção contra Charlie em todas as fases. A retirada de criaturas não deslocou os pontos de travamento de forma relevante.

Os dois recuos difíceis mantiveram a ordem interna de voltar para casa, sem acionar o planejador experimental. As posições da rodada principal permaneceram em terreno caminhável. Na repetição que gravou as coordenadas do mapa, o Kitty da baía B entrou na toca em 36,0 s, mas a volta incluiu amostras na água e um salto de 21,8 u. Uma sondagem separada do mesmo recuo registrou os estados `sink` e `washed_ashore`, além de 25,3 u de deslocamento na chamada nativa a `WashAshore`. A entrada na toca dessas repetições não foi contada como volta a pé.

A [telemetria das três rodadas](tools/follow_roundtrip_2_2_2.json) inclui o terreno amostrado de 4 em 4 unidades, os pontos de ida e volta e a confirmação do resgate na água. O desenho usa as posições da rodada de gravação, e as distâncias e janelas da tabela vêm da rodada principal. O save das capturas não foi usado.

## Combate e ordens na 2.1.2

Servidor dedicado offline em mundo descartável. Os golpes e o movimento passaram pelos componentes do DST. Alguns cenários controlaram posição, alvo e HP do adversário para repetir as condições. A suíte Lua também acionou os dois botões de HUD simulados em inglês e português.

| Cenário | Resultado |
| --- | --- |
| Perda de alvo | Ao repetir 12 vezes a desistência insegura da 2.1.1, o Catcoon iniciou o recuo nas 12. O evento de perda de alvo confirma o recuo antes da limpeza do duelo. |
| Vida, alvo e armadura | A armadura de madeira reduziu o golpe de 35 para 7 HP e abriu margem para o duelo. A previsão deixou de dar vitória com a Yuna a 30 HP ou a armadura prestes a quebrar, e passou a cobrar o Catcoon quando o cão mudou o alvo. |
| Reagrupamento | Em uma rota livre, o Catcoon de nível 1 deslocou-se cerca de 3 unidades para o lado em 2 s, sem levar dano. Com a Yuna a 30 HP e um cão com a IA ativa mirando o Catcoon, ele escolheu o caminho de fuga. A Yuna manteve os 30 HP na rodada. Em outra rodada, com a Yuna saudável e um cão perseguindo de perto, o cão acertou o Catcoon e forçou o recuo antes de ele completar a manobra. A Yuna terminou com os mesmos 150 HP. |
| Reentrada e recuo | Durante o trajeto ao tronco, o Catcoon continuou a fuga quando a ameaça ficou ferida mas a Yuna parou de atacar. Voltou ao receber a confirmação de um novo golpe da Yuna. A chegada e o ataque de um segundo cão o fizeram recuar novamente. |
| Ordens remotas | Chamado do tronco a cerca de 38 unidades, fez o percurso em cerca de 6 s, a 2×, com deslocamento máximo de aproximadamente 1,62 unidade por 0,25 s observado. Com um visitante dentro da toca, o mesmo Catcoon caminhou até a abertura e saiu pelo próprio tronco em cerca de 0,75 s. Em Pacífico, o chamado durante a fuga prevaleceu para o duelo ativo. **Recuar** voltou a prevalecer quando acionado. Sem tronco, chegou ao portal e permaneceu no ponto indicado. |
| Save anterior | O dedicado abriu o mundo criado na 2.1.1 e preservou a Yuna do cenário, o inventário, o Catcoon a 103/235 HP, nível 8, 17 XP, 94 de confiança, nome, ordem da coleira e as seis vidas do tronco. |

## Combate em dupla na 2.1.1

Servidor dedicado offline com o pacote da 2.1.1 e um mundo descartável. As Yunas foram criadas no servidor. Para repetir as condições, ajustamos a vida, o dano, as posições e os alvos dos cães de caça. O dano passou pelos componentes do DST. A movimentação do Catcoon usou a IA do mod. Houve rodadas com o cão parado e com a IA dele ativa.

| Cenário | Resultado |
| --- | --- |
| Vida, armadura e alvo | Um golpe de 35 tirou 35 HP da Yuna sem armadura, 14 com armadura de grama (60%) e 7 com armadura de madeira (80%). Com o Catcoon em 105 HP e um golpe recente confirmado da Yuna, a decisão do Catcoon foi reagrupar nas 12 combinações de armadura, Yuna a 150 ou 30 HP e cão mirando nela ou nele. A 2.1.1 contabiliza parte do dano recente da Yuna. A vida e a armadura dela ficam fora da previsão de dano recebido. |
| Tempo e trajeto de reagrupamento | No nível 1, o Catcoon usou o estado de caminhada e avançou cerca de 3,3 unidades/s em linha reta. Partindo a 7 unidades da Yuna, chegou perto dela em cerca de 2,25 s, ainda do lado do inimigo. No nível 20, a passada medida foi de cerca de 4,5 unidades/s, mas a mesma formação também o reteve perto da Yuna. Com a Yuna deslocada 2,5 unidades para o lado e o cão com IA ativa, o Catcoon passou para trás dela em cerca de 2,25 s. A janela encerrou em 3 s. |
| Reentrada e mudança de risco | Retomou o alvo quando o cão passou a mirar na Yuna e ficou com 24 HP. Recuou depois de receber um golpe de um segundo cão. Com a Yuna a mais de 18 unidades, o cão voltando a mirar no Catcoon e a vida do cão elevada para retirar a abertura anterior, o teste isolou a checagem de alvo do motor em 12 repetições. Largou o alvo nas 12 e iniciou o recuo ao tronco em 4. A limpeza do registro do duelo e o início do recuo são agendados no mesmo instante. Se a limpeza roda primeiro, o recuo agendado perde o duelo que precisava validar. |
| Retorno ao tronco já iniciado | Com 44 HP, manteve o destino mesmo quando a previsão do próprio mod indicou vitória contra o cão de 11 HP mirando na Yuna. Ficou parado no trajeto em linha reta até a Yuna se mover 3 unidades para o lado. Entrou sozinho pelo caminho liberado, passou para Livre e guardou os 44 HP, com aproximadamente 374 s de recuperação programada. Outro golpe confirmado da Yuna no mesmo cão não provocou a saída antecipada. |

## Resultados em partida com Teste

| Versão | Cenário | Evidência e limites |
| --- | --- | --- |
| 1.9.56 | Fragmento e recarga do mundo | Após salvar e reabrir com a alma em descanso, o relógio correu naturalmente. Teste voltou no Dia 5 com nome, vínculo e 1 vida. Após peixe, a confiança chegou a 94 e a satisfação a 100%. Ficar e Seguir foram confirmados no menu. |
| 1.9.56 | Alma sem casa e Kit de Mudança | Antes do kit, a leitura indicou 0 vivos e 1 alma. Salvamento cerca de 6 s depois. Ao reabrir, o tronco ainda indicava a alma a caminho, com 0 vidas. O ritual ficou disponível cerca de 23 s depois do primeiro quadro jogável. A espera persistiu. Teste estava vinculado ao novo tronco em X 90,096 e Z −155,166. O anterior ficava em X 83,766 e Z −156,897. A morte inicial não foi observada. |
| 1.9.56 | Ritual de nove vidas | Combustíveis de 4 para 2, gemas de 2 para 1. A mana foi de 100 para 62 após alguns segundos, compatível com custo 40 e regeneração. O tronco passou a 9 vidas e descanso. A opção de ritual sumiu e entrar não cobrou outra vez. Após `c_skip(1)`, Teste voltou no Dia 7 com nome, vínculo e coleira. Peixe elevou confiança de 86 para 90 e satisfação a 100%. A duração natural do ritual segue pendente. |
| 1.9.56 | Morte em posse, Dia 8 | Yuna e Teste começaram com 150 HP e o tronco com 8 vidas. A morte por `Kill()` no hospedeiro confirmado encerrou a posse. Yuna retomou o controle com 75 HP e a alma ficou em descanso com 7 vidas. Faltam danos acumulados em combate e hospedeiro já ferido. Uma morte anterior fora de vista ficou inconclusiva. |
| 1.9.56 | Retorno com Yuna dentro | Após `c_skip(1)` até o Dia 9, Teste apareceu na toca com 7 vidas, nome e menu. Depois havia 0 almas. Faltou contar antes do salto. |
| 1.9.57 | Retorno com contagem | O save do Dia 9 manteve as 7 vidas. Após morte por comando, o tronco indicou 6 vidas e a alma maior ficou visível junto à carne. Visual aprovado. Na toca, antes do salto havia **1 alma e 0 vivos**. Após `c_skip(1)`, havia **0 almas e 1 vivo**. Nome, vínculo, 6 vidas e menu conferidos. Verificação na superfície em seguida. Falta observação simultânea com dois jogadores e sem salto. |
| 1.9.57 | Busca interrompida, Dia 11 | Controle de 64/+0 para 66/+2. Antes do segundo lançamento já estava em 68/+4. Companhia por 60 s pode explicar o ganho adicional, sem causa confirmada. Ao se afastar durante o transporte, a bola caiu recolhível e o valor ficou em 68/+4. Uma nova entrega com a mesma bola levou a 70/+6. |
| 1.9.57 | Cochilo curto | Com 140 HP, o teste com `GoToSleep()` mostrou sono leve e despertar rápido. Após duas tentativas foram observados 141 HP. Compatível com um pulso de cura. As pausas e o despertar impedem medir a cadência ou confirmar um cochilo natural. |
| Até 1.9.57 | Falhas visuais | O guizo aparecia no focinho ou nas costas ao virar. A dica do campo continuava visível sob o nome salvo. Conferir as correções abaixo no cliente. |

## Progressão avançada na 1.9.63

- A suíte Lua conferiu os valores até o nível 10, a migração de um vínculo salvo no teto anterior, o custo de XP da faixa avançada, o teto de 455 HP e 44 de dano e a queda ao nível 19 após a morte.
- No servidor dedicado descartável, um Catcoon de nível 18 recusou o duelo com uma Aranha Guerreira isolada de 400 HP. No nível 19, com 420 HP, aceitou. Para o confronto completo, elevamos o Catcoon para o nível 20 com 455 HP. Os dois lutaram com a IA ativa e a Yuna não causou dano. A aranha morreu em dez golpes de 44 e o Catcoon terminou com 375 HP.

## XP, duelo e matilhas na 1.9.62

- No servidor descartável, um companheiro com 147 de vida recusou a dupla formada por um cão com 100 HP e um cão de fogo com vida cheia. Sem o segundo cão, aceitou o confronto. Ao cair para 90 HP, recuou do cão que ainda tinha 100 HP. Em uma rodada separada, aceitou um cão ferido e abandonou o alvo quando um segundo cão chegou, mesmo sem perder vida.
- O golpe final no cão rendeu 20 XP. Duas capturas de coelho renderam mais 16 XP e levaram o companheiro ao nível 2 com 4 XP de progresso. A vida máxima subiu para 155 e o dano para 26. A vida atual ficou em 140 e foi mantida quando ele entrou e saiu do tronco. A morte normal levou o vínculo ao nível 1 com 2 XP e descontou uma vida espiritual.
- Num duelo isolado no motor do DST, um Catcoon nível 1 matou uma aranha comum em quatro golpes. Terminou com 130 de 150 HP e 20 XP. O resultado corresponde àquela luta, com os dois animais nas posições do teste.
- A suíte Lua cobre XP bloqueado durante possessão, os limites de nível, a penalidade pela morte e o envio dos números ao painel.
- Falta conferir em cliente gráfico a nova linha do painel e testar um duelo com os dois jogadores observando pelo multiplayer.

## Falas, caça e fuga na 1.9.61

- Na suíte Lua, as falas variaram conforme o cenário e respeitaram o intervalo compartilhado. Também cobrimos a reação quando a própria Yuna leva um ataque, a distância lógica entre os envolvidos e o bloqueio durante a possessão.
- No servidor descartável, o companheiro em Seguir com Caçar ignorou um porco com a marca genérica de presa e escolheu um coelho. A Yuna atacou um cão pelo componente de combate original e o Catcoon se soltou da dona, correu até o tronco e entrou. Ele manteve Seguir e Caçar. Depois de cerca de dois segundos no tronco restavam aproximadamente 28 s de abrigo.
- Para conferir no cliente, examine o companheiro acordado e dormindo em momentos diferentes. Faça uma rodada com um inimigo perigoso perto do tronco e veja se ele volta a sair após o descanso.

## Rotina, nome e falas na 1.9.60

Servidor dedicado offline em cópia descartável com Yunas simuladas. Os testes não usam os saves de Teste. As rodadas anteriores abaixo descrevem suas próprias versões.

| Cenário | Resultado |
|---|---|
| Nome e morte | Uma segunda Yuna não conseguiu trocar o nome. A dona salvou “Lua de Mel do Bosque Azul” depois que o companheiro se afastou. O servidor recebeu tentativas no mesmo instante da morte, durante o descanso e após o retorno usando o identificador antigo. O nome permaneceu. A nova entidade aceitou “Sol”. O teste antecipou o prazo da alma. |
| Livre com 29% | O primeiro teste revelou uma saída prematura no tronco fechado. Após aplicar o prazo antes de retomar o temporizador nativo, antecipamos a próxima viagem e o Catcoon voltou por conta própria. O descanso sorteado foi de 100 s. A leitura mostrou 87,73 s restantes nos dois relógios. Encurtamos o fim dessa espera para conferir Seguir. |
| Saída automática e bolinha | Outra rodada, com 98% de satisfação e velocidade do simulador dobrada, registrou 20 s de descanso. Após 28 s simulados ele já estava fora com o mesmo nome em Livre. Uma bolinha foi retirada do estoque e continuou válida. Após a saída, morte e retorno antecipado, o estoque continuou sem reposição. |
| Interior aberto | Com 74 de confiança e 29% de satisfação, simulamos a suspensão da IA da superfície. O mesmo animal chegou em Livre com aproximadamente 124 s restantes. Ficar reteve o morador e Seguir permitiu a saída. Comandos enviados do outro lado foram descartados. |
| Painel e falas | O servidor chamou a ação do painel e Examinar alternou entre a fala de Leal e a de fome. Com Lua e interface simulada em inglês e português, conferimos o envio de +4/10 no dia e 6 vidas, a prioridade da fala de sono, o carinho e a confirmação única por Enter. |
| Balanceamento | A suíte cobre a conversão de 29% para 19% após um dia ativo, os limites de descanso, as quantidades de comida, o cochilo na sala, o desconto de possessão exclusivo e o custo de sanidade da morte com confiança máxima. |

### Conferir no cliente

- [ ] Abrir o painel com o nome preenchido. Conferir a leitura das duas linhas de números, o aviso de fome e os sete botões de ação em português e inglês.
- [ ] Salvar um nome acentuado com Enter e outro com o botão. Confirmar a plaquinha e a ausência de sobreposição de letras. Reabrir o mundo e conferir o nome.
- [ ] Entrar e sair durante o descanso em Livre, salvar e recarregar. Conferir a duração restante e que não surgiu outra bolinha. Fazer uma rodada com outra pessoa observando a superfície.
- [ ] Conferir as falas depois de comer, brincar, receber carinho e ao examinar o companheiro com fome e dormindo. Antes da coleira, a inspeção deve continuar mostrando a confiança.

## Retorno e ordens na 1.9.59

Servidor dedicado local em cópia temporária, com personagens simuladas. Para a condição fora da tela, o servidor manteve a entidade acordada, então o teste parou o cérebro do animal e simulou a resposta de `IsAsleep()`. O trajeto, a sala, o gerador e a ação de entrada usaram o motor do DST.

| Caso | Observação |
| --- | --- |
| Ordem com a dona dentro e Teste fora | Confiança 74, tempo seco e espaço no inventário. Na 1.9.58 a simulação ignorou a ordem. Na 1.9.59 o mesmo Teste chegou ao interior, limpou o retorno pendente e passou para Seguir. |
| Entrada com IA ativa | Com confiança 0 e outra Yuna dentro, Teste obedeceu à dona, entrou e conservou o vínculo. Ao fechar a visita foi armazenado. Quando saiu, o nome e o vínculo foram preservados. |
| Painel antigo | Chamamos o manipulador do servidor com o identificador anterior e as ordens de nome, Ficar, Voltar, Carinho, Caçar e Seguir. Após entrar ou sair, com a dona do outro lado, a ordem atrasada não alterou o nome ou comportamento nem produziu erro Lua. A tentativa após remoção e recriação do Catcoon também foi ignorada. Não houve clique em cliente gráfico. |
| Ficar | Dentro, Teste permaneceu depois do prazo de saída, mesmo junto à entrada, até receber Seguir. Na superfície, observamos três passeios em 36 s de simulação. A maior distância foi 12,01 unidades e ele voltou a menos de uma unidade do ponto nas três vezes. O valor 2 de `Wander` é usado para decidir a volta, sem limitar a extensão de cada passeio. |

- [ ] No cliente, dar Voltar para casa perto do tronco e entrar antes dele. Conferir o retorno a seco com caminho livre e sem outra pessoa na superfície. Confirmar que a IA adormeceu naturalmente se possível.
- [ ] Manter o painel aberto durante uma travessia em multiplayer. Verificar que a ordem antiga é ignorada, o painel fecha e um painel novo perto do Catcoon funciona.

## Simulações da 1.9.58

**Resultado geral.** Nenhum erro do mod foi observado nas rodadas concluídas. O servidor dedicado da instalação local carregou a 1.9.58 em mundos descartáveis offline. As personagens foram criadas no servidor e as ações e os comandos da coleira foram exercitados pelos respectivos manipuladores. Isso testa as regras do servidor. Não houve dois clientes de rede nem observação da tela.

Os testes de duração de um dia usaram a simulação contínua a 4× ou 5×, sem `c_skip` ou alteração do prazo. Os tempos da tabela são do mundo simulado. A duração de um dia em velocidade normal com o cliente aberto ainda precisa de observação para o ritual e o retorno com visitante.

| Cenário | Resultado medido |
| --- | --- |
| 1. Coleira, nome e fome | A segunda Yuna não conseguiu equipar a coleira nem renomear. A dona equipou, nomeou Teste, apagou e restaurou o nome. A indicação de visibilidade ligou e desligou. Com o registro de alimentação ajustado para cinco dias atrás, aceitou Ficar, Caçar, Pacífico e Seguir. Continuou seguindo depois do ciclo de manutenção. A confiança foi de 75 para 71. O painel foi exercitado com componentes simulados em português e inglês. |
| 2. Morte em combate | O Catcoon foi morto longe da dona pelo componente de combate. O efeito apareceu nas coordenadas horizontais da morte e terminou em 1,60 s. Vidas de 8 para 7. Ao sair e entrar de novo, o primeiro efeito do ninho foi removido e só havia uma alma na nova visita. |
| 3. Retorno ocupado | Uma Yuna dentro, outra na superfície. Em 941 amostras a cada 0,5 s, houve sempre uma entidade com o vínculo, no máximo um morador no gerador e no máximo uma alma de ninho. Após 480,40 s havia um Teste vivo dentro, com 150 HP e 7 vidas, e nenhuma alma. A segunda Yuna continuou perto da entrada. |
| 4. Oferendas | Com a última vida gasta, o ritual da dona reduziu a mana de 100 para 60 e restaurou 9 vidas. A tentativa da outra Yuna e a repetição imediata foram recusadas. Após 480,07 s, Teste voltou dentro do tronco, com 150 HP, personalidade carinhosa, 9 vidas e um só vínculo. Em outra rodada, a segunda Yuna recolheu o fragmento e não pôde usá-lo. A dona precisou receber o item. A primeira oferta consumiu o fragmento e restaurou 1 vida. Repetir ou tentar o ritual logo depois não iniciou nova cobrança. |
| 5. Reserva | Com o Catcoon vivo do lado de fora, demolir o lar novo manteve o vínculo. Ao morrer sem casa ativa, a alma ocupou o original com 0 vidas e ritual disponível. Em outra rodada, demolir durante o descanso preservou as 5 vidas e o prazo no original. O novo kit continuou intacto ao tentar mudar a alma já alojada. |
| 6. Sem casa | A alma sem tronco continuou no índice da dona. O kit de outra Yuna foi recusado. O correto criou o tronco vazio com prazo de 30 s. O tronco foi liberado para oferenda com cerca de 0,27 s de atraso na verificação periódica. A simulação Lua também bloqueou a segunda domesticação a 99 de confiança enquanto a alma estava sem casa. |
| 7. Persistência | Além de recarregar registros isolados, salvamos um mundo com três vínculos e reiniciamos o processo do servidor. Cada nome reapareceu uma vez. Teste1 permaneceu sem casa. Teste2 tinha 24,10 s restantes ao salvar e 23,00 s na leitura após reabrir. A opção do ritual apareceu após a espera. Teste3 manteve 1 vida e o retorno por fragmento, com 474,10 s restantes antes e 473,00 s depois. |
| 8. Morte em posse | A posse foi confirmada antes de aplicar três golpes de 20, 25 e 100 de dano em Teste, já ferido com 90 HP. Os dois primeiros o deixaram com 70 e 45 HP. Ao morrer, encerrou a posse, Yuna passou de 150 para 105 HP e o tronco de 7 para 6 vidas. O excesso do golpe final não aumentou o dano refletido. |
| Permissões e mapa | O servidor passou de um marcador no animal para um no tronco. O teste Lua verificou o destinatário privado da dona, a troca para a entrada durante a visita, a remoção sem casa e ao desconectar. Falta conferir a tela de outro jogador. |
| Visitantes | Um Wilson sem convite ficou fora. Com convite, compartilhou a sala com Yuna. A dona saiu primeiro e a alma permaneceu. O registro do convidado usou a posição da superfície. Removemos o visitante, criamos outro com o mesmo identificador e reabrimos a sala. Ao demolir com os dois dentro, ambos saíram, sem efeito restante, e a alma ficou sem casa. Outra rodada verificou a ordem inversa. Uma reconexão de rede real segue pendente. |
| Busca interrompida | Um pássaro passou de pouso a fuga sem virar alvo do Catcoon interessado na bola. Um golpe durante o transporte interrompeu a busca sem criar confiança. A bola ficou recolhível e o segundo lançamento da mesma bola terminou com 2 pontos. |
| Cochilo | Em Ficar, sem forçar o sono, o Catcoon ferido dormiu quatro vezes. Recebeu 14 curas identificadas por `yuna_catcoon_nap`, de 110 para 124 HP. No primeiro cochilo as curas ocorreram aos 6,4, 11,4, 16,4 e 21,4 s. Não houve cura acordado. Sono profundo, posse, início aos 5 s e limite de vida foram testados em Lua. |
| Fragmentos | 192 mortes em troncos nativos. Com 32 casos por grupo, caíram 4 no golpe final da Yuna, 2 após participação recente e 8 com um animal ligado a uma projeção simulada. Houve 0 nos grupos sem Yuna, com participação de 21 s atrás ou com dano resolvido zero. Cada morte consumiu uma vida do tronco. A amostra não mede com precisão a taxa de 20%. Os limites de sorteio e de tempo foram testados separadamente em Lua. |
| Mudança interrompida | Com 20 de 20 espaços usados e um item no Catcoon, o kit não iniciou a mudança. Combate, visita e outra dona também bloquearam a ação. Depois de resolver os impedimentos, a mudança conservou 6 vidas, o item e uma única vaga ocupada. |

**Cobertura que ainda depende do cliente.** Conferir aparência, zoom, posicionamento do nome, textos e ícones nos dois idiomas. Validar com dois clientes a privacidade do mapa, a sincronização da etiqueta, a entrada e a reconexão. O teste com pássaro simulou uma aproximação seguida de fuga, sem permanência prolongada no chão. O servidor não reproduz cliques, latência ou renderização.

As regressões de limite de fragmento, marcador, exclusividade do companheiro e cochilo estão em [test_yuna_balance.lua](tools/test_yuna_balance.lua). As rodadas do servidor são experimentos em mundos descartáveis, separados dessa suíte.

## Conferência da 1.9.58 no cliente

- [ ] Abrir o painel de Teste já nomeado. Ver só o nome no campo. Apagar o texto, tirar o foco e verificar a dica. Digitar um nome acentuado, salvar, reabrir e restaurar Teste.
- [ ] Conferir o nome acima do companheiro parado, andando, dormindo e virando. Durante a posse, conferir só a alma. Ao sair, o nome deve voltar uma vez. Ver também após retorno do tronco e recarga. Um selvagem e um companheiro sem nome devem ficar sem texto extra.
- [ ] No menu de fabricação, conferir o ícone de tronco oco vazio no Kit de Mudança. Conferir que a coleira mantém o próprio ícone no inventário e no mapa.
- [ ] Com satisfação em 0%, pedir Ficar, Seguir, Caçar, Pacífico, Carinho e Voltar para casa em condições adequadas. Esperar ao menos dois ciclos de 5 s após Seguir. A fome não deve cancelar a ordem. Alimentar deve recuperar satisfação.

## Preparar o mundo

Use um mundo descartável ou uma cópia. Os comandos que alteram confiança, vidas e saúde servem para preparar cenários. Faça pelo menos uma morte por combate normal antes de comparar com a morte forçada. No multiplayer, use o console remoto do anfitrião ou de um administrador e deixe um segundo jogador conectado para os testes marcados como **Multiplayer**.

| Para testar | Comando |
| --- | --- |
| Criar um tronco natural. O morador sai conforme a rotina do jogo. | `c_spawn("catcoonden")` |
| Criar um Catcoon selvagem para brincar. Este comando sozinho não cria um tronco para ele. | `c_spawn("catcoon")` |
| Receber a Bolinha de Palha | `c_give("yuna_strawball")` |
| Receber a Coleira do Vínculo | `c_give("yuna_catcoon_collar")` |
| Colocar um Kit de Mudança no chão | Fabrique e coloque o kit pela aba da Yuna. Para receber os materiais, use `c_give("boards", 4); c_give("rope", 2); c_give("cutgrass", 6); c_give("honey")`. O jogo registra a dona ao construir. |
| Receber um Fragmento de Alma para testar a oferenda | `c_give("yuna_catcoon_fragment")` |
| Receber os materiais do ritual | `c_give("nightmarefuel", 2); c_give("purplegem")` |
| Receber peixe e carne para ganhar confiança | `c_give("fishmeat", 5); c_give("meat", 5)` |
| Salvar antes de sair e reabrir o mundo | `c_save()` |

**Repor mana da sua Yuna para testar o ritual**

```lua
local p = ConsoleCommandPlayer(); if p and p.prefab == "yuna" and p.DoYunaManaDelta then p:DoYunaManaDelta(100) end
```

**Acelerar a domesticação mantendo o último passo pelo jogo**

Dê um peixe ao Catcoon desejado para registrar a confiança. Aponte para o animal e use `c_select()`. O console deve mostrar `catcoon`. Execute a linha abaixo e dê uma carne comum ou complete uma devolução da bolinha para ganhar os últimos pontos. O comando atua só sobre o Catcoon selvagem já registrado para sua Yuna. Se o limite diário tiver acabado, espere o próximo dia.

```lua
local p, c = ConsoleCommandPlayer(), c_sel(); local b = c and c.prefab == "catcoon" and c._yuna_bond; local r = p and p.prefab == "yuna" and b and not b.owner and b.players[p.userid]; if r then r.trust = 98; print("Confianca: 98") else print("Selecione o Catcoon selvagem que sua Yuna ja alimentou.") end
```

**Deixar uma vida no tronco do seu companheiro vivo**

Use antes de uma morte que deve esgotar o tronco. O comando se recusa a agir se o Catcoon estiver como alma ou sem casa.

```lua
local p = ConsoleCommandPlayer(); local c = p and p.prefab == "yuna" and TheWorld._yuna_companions and TheWorld._yuna_companions[p.userid]; local h = c and (c.prefab == "catcoonden" and c or c.prefab == "catcoon" and c.components.homeseeker and c.components.homeseeker.home); if h and h:IsValid() and h.prefab == "catcoonden" and h.lives_left > 0 and not (h._yuna_house and h._yuna_house.spirit) then h.lives_left = 1; print("Tronco com 1 vida") else print("O companheiro precisa estar vivo e ter tronco.") end
```

**Conferir as vidas e a fase do retorno sem alterar o tronco**

Aponte para o tronco e use `c_select()` antes de rodar este comando. Ele mostra o número de vidas, se a alma está vinculada e os horários de chegada e de retorno no relógio do mundo. Um valor `nil` significa que aquela espera não está agendada.

```lua
local h = c_sel(); if h and h.prefab == "catcoonden" then local s = h._yuna_house or {}; print("Vidas", h.lives_left, "Alma", s.spirit, "Chegada", s.rehouse_at, "Retorno", s.return_at) else print("Selecione o tronco.") end
```

**Forçar a morte do seu próprio companheiro fora do tronco**

Faça isso depois de o Catcoon sair e aparecer na tela. A linha usa a morte normal do prefab. Para testar posse, execute enquanto controla o próprio Catcoon.

```lua
local p = ConsoleCommandPlayer(); local c = p and p.prefab == "yuna" and TheWorld._yuna_companions and TheWorld._yuna_companions[p.userid]; if c and c:IsValid() and c.prefab == "catcoon" and not c.components.health:IsDead() and not c:IsInLimbo() then c.components.health:Kill() else print("O companheiro precisa estar vivo e visivel.") end
```

Para medir a espera, deixe o mundo rodar com a partida aberta. Use tempo de jogo para os **30 segundos** e observe o relógio do mundo para a espera de **um dia**. Pular o relógio torna mais difícil descobrir se os eventos normais funcionam.

## Roteiro completo

**Servidor** indica que a lógica do cenário foi exercitada em mundo temporário, com os limites registrados acima. **Cliente** e **Rede** indicam que há conferência visual ou de comunicação pendente. As observações manuais das versões anteriores continuam registradas separadamente.

| Resultado | Cenário | O que fazer e o que deve acontecer |
| --- | --- | --- |
| Cliente | **1. Perfil e coleira no cliente** | Confira a seleção e a biografia em inglês e em português do Brasil, principalmente se algum texto corta. Jogue a coleira no chão, recolha e equipe em um companheiro. Confira o nome acima do companheiro sem acessórios sobre o corpo. Renomeie pelo menu e abra de novo. |
| Servidor | **2. Morte com casa e retorno** | Deixe o Catcoon com duas ou mais vidas, longe da Yuna, e provoque a morte. A alma deve aparecer no ponto da morte, acima do corpo, e sumir em cerca de 1,6 s. Entre no tronco. Deve haver uma só alma, flutuando sobre o ninho. Saia e entre de novo. Ao completar um dia de jogo, a mesma criatura volta com nome, coleira, personalidade e vida cheia. |
| Servidor · Rede | **3. Retorno com alguém dentro da toca** | Repita o teste anterior e espere dentro do tronco até o retorno. Observe também a superfície com outro jogador, se possível. A alma some quando o retorno começa. Deve existir um só companheiro ao sair da sala, sem fantasma sobrando e sem animal duplicado entre dentro e fora. |
| Servidor | **4. Oferendas em tronco esgotado** | Com uma vida restante, provoque a morte e confira o tronco vazio. Use o fragmento em uma rodada e o ritual em outra. Espere o retorno antes de repetir. O fragmento gasta um item e restaura uma vida. O ritual gasta 40 de mana, 2 combustíveis e 1 gema e restaura nove. Clique duas vezes em sequência e tente fazer outro ritual com o retorno agendado. Nenhum recurso adicional deve ser cobrado. A alma deixa o ninho na primeira oferenda válida. |
| Servidor | **5. Lar original de reserva** | Mude o Catcoon pelo kit e deixe o tronco original em pé. Derrube o novo lar enquanto o Catcoon está vivo e depois provoque a morte. Em outra rodada, destrua o lar novo enquanto a alma estiver nele. Confira que o original acolhe o espírito, sem nascer um selvagem no lugar. Ao usar outro kit, a Yuna deve dizer que a alma já tem lar e deixar o kit intacto. Se houver alguém no lar destruído, essa pessoa deve sair para a superfície. |
| Servidor | **6. Sem tronco e reconstrução** | Para isolar o caso, domestique um Catcoon criado com `c_spawn("catcoon")` longe de outros troncos, mude-o para um kit, espere ele sair e demolha esse lar. Se o Catcoon tiver vindo de um tronco natural, demola também o tronco abandonado. O Catcoon vivo deve continuar ligado à Yuna. Depois da morte, o efeito some e a alma fica vinculada à Yuna. Tentar domesticar outro Catcoon deve ser bloqueado. Construa outro kit e clique com o botão direito nele. Antes de 30 s, o ninho fica vazio e o tronco ainda não aceita oferenda. Ao fim da espera, a alma aparece e, com zero vidas, aceita o ritual ou o fragmento. |
| Servidor | **7. Salvar e reabrir em três pontos** | Em rodadas separadas, feche e reabra o mundo com a alma sem casa, durante os 30 s após o novo kit e com o retorno de um dia agendado após uma oferenda. Anote o tempo que faltava antes de salvar. A fase deve continuar de onde parou, com o mesmo Catcoon, sem outra cobrança e sem uma segunda alma. |
| Servidor | **8. Morte em posse** | Possua seu Catcoon e morra enquanto o controla. Confira se Yuna sai da posse, recebe a consequência normal da habilidade e recupera o controle. Confira também que o Catcoon gastou uma só vida e que a alma aparece onde ele morreu. |

## Testes complementares

| Resultado | Cenário | O que conferir |
| --- | --- | --- |
| Servidor · Rede | **Multiplayer. Permissões e mapa** | A dona olha o mapa com o animal fora e dentro do tronco. O marcador troca de posição. A outra pessoa não vê esse marcador privado. Peça a ela que tente usar a coleira, dar ordens, mover o lar e oferecer o fragmento. Nenhuma ação deve se completar. Ela pode recolher e entregar o fragmento à Yuna. |
| Servidor · Rede | **Multiplayer. Entrada, saída e reconexão** | Convide outra pessoa para o tronco e saiam em ordens diferentes. Tente desconectar um jogador enquanto a sala está aberta e destruir a entrada em outra rodada. A pessoa que ficou dentro deve conseguir sair ou ser expulsa de modo seguro. Ao reabrir a sala, deve haver no máximo uma alma. |
| Servidor | **Busca interrompida** | Jogue a bolinha, afaste-se ou deixe o Catcoon entrar em combate durante a entrega. Em outra rodada, deixe um pássaro pousar perto. Uma interrupção deve deixar a bolinha no chão, sem pontuar uma entrega falsa. Depois, complete uma rodada para confirmar que ela continua utilizável. |
| Servidor | **Cochilo** | Espere um cochilo natural com o Catcoon ferido. Observe por pelo menos 15 s sem pausas, registrando a vida e o estado do sono. A cura de 1 HP exige sono leve por pelo menos 5 s na verificação periódica. Ao acordar, em sono profundo ou em posse, a cura deve parar. |
| Servidor | **Origem real do fragmento** | Use Catcoons selvagens vinculados a troncos naturais. Compare golpe final da Yuna, dano recente iniciado pela Yuna e finalizado por outro jogador, dano atribuído a uma criatura que ela possui e mortes sem participação recente. O item é aleatório, com 20% de chance quando elegível. Uma morte sem drop é normal. Morte sem participação e morte de companheiro não devem gerar fragmento. |
| Servidor | **Isca para erros de sequência** | Tente trocar de casa com o depósito cheio, com visita no tronco ou com o Catcoon em combate. Se o jogo recusar, o kit e os itens devem ficar no lugar. Após resolver o impedimento, tente de novo e confirme que nenhum segundo morador apareceu. |

## Se aparecer um bug ou crash

Anote o número do cenário, versão, se era solo ou multiplayer, quem era a dona, quantas vidas havia, em que tronco a alma estava e a última ação. Registre o que aconteceu e se repetiu. Para erros de Lua, salve uma captura da tela e o trecho do log com `LUA ERROR` e a primeira parte de `stack traceback`.

- Cliente. Procure `client_log.txt` em `Documentos\Klei\DoNotStarveTogether`. Se a pasta Documentos estiver no OneDrive, procure lá.
- Host ou dedicado. Procure `server_log.txt` na pasta `Master` do mundo ou na pasta `Caves` se o erro ocorreu na caverna.
- Nome ou ícone deslocado. Anote a direção, a animação e o zoom. [Coleira e Kit de Mudança](tools/sprites_catcoon/coleira.png)

## Créditos

Yuna é uma personagem de fã gratuita e não oficial, baseada nos esboços originais do criador. O desenvolvimento teve auxílio de IA no código, na arte procedural, na localização e nos testes.

- Modelo base da personagem e configuração do Spriter. [Extended Sample Character DST, de Dragon Wolf Leo](https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether)
- Inspiração para a movimentação no modo selvagem e a projeção espiritual. [MangEM (芒伊木), de Mem-芒伊木 e colaboradores](https://steamcommunity.com/sharedfiles/filedetails/?id=3027486043)
- Don't Starve Together e Don't Starve Mod Tools são da Klei Entertainment.

[Guia completo da personagem, controles e mecânicas](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE.md)
