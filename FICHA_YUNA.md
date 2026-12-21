# Yuna — A Nekomimi Ágil

Ficha da versão **1.8.9** para *Don't Starve Together*. Os valores abaixo usam a configuração padrão do mod.

[English guide](YUNA_GUIDE.md) · [Atalhos](#atalhos) · [Capuz e emboscada](#capuz-emboscada-e-alimentação)

**Idioma do mod.** O padrão é inglês. Antes de abrir o mundo, o anfitrião pode selecionar **Mods do servidor → Yuna - The Nekomimi → Configurar → Language (Idioma) → Português (Brasil)**. Salve e carregue o mundo. O idioma da Yuna vale para todos nesse mundo. O menu de configuração acompanha o idioma do DST.

![Yuna com e sem capuz](tools/yuna_corpo.png)

Yuna alterna entre a forma humana e a postura selvagem de quatro patas. Ela pode projetar o espírito, possuir criaturas e voltar pelos próprios ossos com o Guizo Espiritual.

## Atributos e início

| Atributo | Valor padrão |
| --- | ---: |
| Vida máxima | 150 |
| Fome máxima | 150 |
| Sanidade máxima | 150 |
| Mana máxima | 100 |
| Estamina máxima | 100 |
| Dano das garras fora da forma selvagem | 27,2 |

Ela começa com mana e estamina cheias, capuz abaixado e um Guizo Espiritual equipado com uma carga. O inventário inicial padrão inclui dois peixes de lago, um graveto e uma pederneira. Vida, fome, sanidade, dano das garras, velocidade e gasto de fome no modo selvagem podem variar conforme as opções do mundo.

## Postura selvagem e garras

- **Modo selvagem (`Z`).** Exige 15 de estamina para entrar. Dá **+40% de velocidade** e **+50% de dano causado** por padrão. A fome cai **15% mais rápido**. Com a mão ocupada, a Yuna guarda o item se houver espaço. A postura termina ao zerar a estamina, montar, morrer, equipar um item na mão ou carregar um objeto pesado.
- **Vulnerabilidade selvagem.** Golpes causam **15% a mais de dano normal de combate depois da armadura** durante toda a postura, inclusive parada. Se a armadura deixar passar 20 de dano, Yuna recebe 23. A fome e outros efeitos ambientais seguem seus próprios cálculos.
- **Garras.** Desarmada, Yuna dá 27,2 de dano fora da postura e 40,8 de quatro. O intervalo configurado de ataque desarmado é de 0,35 s em pé e 0,28 s de quatro. O clique esquerdo oferece ataque com as garras em alvos válidos quando nenhuma interação normal tem prioridade.
- **Ataque a estruturas.** Com as mãos vazias, clique com o botão esquerdo em colmeias, vespeiros e outros ninhos que recebem dano de armas. Estruturas recebem o golpe básico sem ativar o combo, o sangramento ou a emboscada. As garras não substituem o machado, a picareta nem o martelo.
- **Garras Sangrentas.** De quatro e desarmada, acerte três golpes válidos com até 3,5 s entre acertos. O terceiro golpe causa 15 de dano extra, aplica mais 6 por segundo durante 4 s se o alvo sobreviver e devolve 2 de estamina. Um novo sangramento reinicia a duração.
- **Visão noturna.** Durante a fase de noite, a postura de quatro concede visão felina e proteção contra o ataque da escuridão, inclusive parada ou atacando. Ao amanhecer, sair da postura ou virar fantasma, o efeito felino termina. Na superfície, a iluminação natural já vale na lua cheia. Nas cavernas, a visão felina segue a fase do relógio da caverna. Pode ser desativada nas opções do mod.

### Estamina

| Situação | Estamina por segundo |
| --- | ---: |
| De quatro, parada | −2 |
| De quatro, atacando | −3,5 |
| De quatro, correndo | −5,5 |
| Fora da postura, em repouso ou em projeção | +7,5 |
| Fora da postura, em movimento ou atacando | +4,5 |
| Meditando | +10 |

Com 100 de estamina, a postura dura cerca de **50 s parada** ou **18 s correndo continuamente**. Acertos do combo podem prolongar o tempo em combate. A recuperação de estamina fica suspensa enquanto Yuna é fantasma.

## Capuz, emboscada e alimentação

Pressione **`H`** para levantar ou abaixar o capuz. O jogo salva a posição escolhida. Nas opções do mod, **Tecla do capuz** permite trocar ou desativar o atalho e **Capuz inicial** define a posição ao começar uma partida.

![Yuna levanta e abaixa o capuz de frente, de perfil e de costas](tools/yuna_hood.gif)

Na versão 1.8.8, a borda creme vai até a gola. O capuz esconde o laço e as mechas laterais, e a franja continua cobrindo os olhos. [Ver os três ângulos](tools/yuna_capuz_gola.png) · [Ver a corrida, a meditação e o ataque](tools/yuna_hood.png)

| Como Yuna está equipada | Proteção do capuz contra chuva | Caça Furtiva |
| --- | ---: | --- |
| Capuz levantado, sem chapéu | 70% | Disponível quando as partículas vermelhas aparecem |
| Capuz abaixado | 0% | Desativada |
| Com chapéu | 0% | Desativada |

O chapéu mantém os próprios efeitos. Se você tirar o chapéu com o capuz ainda levantado, a proteção do capuz volta automaticamente.

**Caça Furtiva.** Ao entardecer, à noite ou nas cavernas, fique 8 s fora de combate. Quando surgirem as partículas vermelhas, o primeiro golpe com as garras ou uma arma contra uma criatura elegível recebe um bônus de 75% do dano do golpe, arredondado ao inteiro mais próximo, com mínimo de 15. Por exemplo, um golpe de 40 ganha mais 30. A recarga é de 10 s. Ataques contra estruturas não ativam a emboscada.

**Pratos de peixe.** Pratos preparados com peixe ou frutos do mar dão 25% a mais de cura positiva. Uma porção que curaria 40 passa a curar 50. O bônus independe do capuz. Fome, sanidade e penalidades alimentares seguem os valores normais.

## Mana, meditação e esquiva

| Situação | Mana por segundo |
| --- | ---: |
| Viva, em repouso | +1 |
| No próprio corpo, em movimento ou atacando | 0 |
| Espírito projetado livre com o corpo vivo | +1 |
| Fantasma livre, inclusive em movimento | +3 |
| Meditando | +3,5 |
| Possuindo criatura sem ataque | −2 |
| Possuindo criatura de combate | −3,5 |

- **Meditação (`V`).** Yuna senta e recupera 3,5 de mana/s, 10 de estamina/s e 2,5 de sanidade/min. Enquanto tem fome disponível, também recupera até 0,5 de vida/s e gasta 0,5 de fome/s adicionais. Sair do lugar ou ser atingida interrompe a meditação.
- **Rolamento felino (botão do meio).** Esquiva direcional com cerca de 0,4 s de invulnerabilidade e recarga de 1,5 s. Custa 10 de mana.
- **Blink (botão do meio durante possessão).** Teleporte de até 5,5 unidades na direção escolhida com 0,4 s de invulnerabilidade. Custa 10 de mana quando há um destino válido. Usa a mesma recarga de 1,5 s. Terreno e alcance da projeção limitam o destino. Um rastro azulado indica o trajeto e a criatura mantém o movimento ao chegar.

## Projeção e possessão

- **Projeção (`X`).** Projetar o espírito e iniciar uma posse exigem pelo menos 5 de mana. Não há cobrança na entrada. Yuna deixa o corpo parado e flutua com `WASD`. Um aviso aparece a 30 unidades do corpo. Se ultrapassar 36, Yuna volta automaticamente. Pressione `X` para voltar. Um golpe no corpo aplica dano normalmente e encerra a projeção. Um golpe fatal mata Yuna.
- **Posse por clique.** Como espírito projetado, clique numa criatura a até 24 unidades ou pressione `Espaço` para buscar a mais próxima. A alma segue a criatura por até 9 s e assume o controle ao chegar a 5 unidades. Mover-se com `WASD` cancela a aproximação. Como fantasma livre, clique com o botão direito para se aproximar e possuir ou use `X` para buscar a criatura mais próxima. Pressione `X` de novo para cancelar a aproximação ou sair da posse. Sem corpo vivo, o limite de 36 unidades não se aplica. Chefes, jogadores, criaturas já controladas, montadas ou protegidas por outro jogador ficam de fora.
- **Controle do hospedeiro.** `WASD` move, `Shift` acelera e `Espaço` aciona um especial disponível. Clique com o botão esquerdo para fixar um inimigo a até 24 unidades. A criatura possuída não pode fixar estruturas como alvo. A criatura segue o alvo e repete os ataques com sua recarga normal. `F` busca ameaças próximas enquanto estiver pressionado. Use `WASD` para cancelar uma ordem ou o botão direito para soltar o hospedeiro. A possessão termina se a mana zerar.
- **Armadilhas.** Aves possuídas podem ser capturadas andando ou pousando em armadilhas de pássaros. Voar por cima é seguro. Coelhos, aranhas, sapos e outras presas compatíveis ativam a armadilha de chão. A captura libera o espírito ou o fantasma da Yuna sem choque espiritual. O conteúdo da armadilha segue as regras do DST para a espécie.
- **Gingerbread Pig.** Durante a Festa de Inverno, Yuna pode possuir o porquinho de pão de gengibre como espírito ou fantasma. Ele é pacífico. A reação à proximidade de jogadores fica pausada durante a posse e volta quando Yuna o solta.
- **NPCs de outros mods.** A Yuna reconhece criaturas móveis com vida, lógica de NPC e registro no DST, mesmo com etiquetas próprias. A barra oferece movimento, corrida, Blink e saída. Se o hospedeiro aceitar o ataque padrão do jogo, também aparecem a mira e o ataque. Espaço aparece quando existe um especial compatível. Chefes, jogadores e companheiros protegidos continuam fora da seleção.
- **Especiais e HUD.** A barra exibe os comandos de cada hospedeiro, com ícones, teclas e contagem de recarga em décimos para ataque, especial e Blink. O Blink escurece abaixo de 10 de mana. No guaxinim, o ícone de Espaço mostra o bote com alvo ou a bola de pelo sem alvo. As aves comuns começam andando aos pulinhos no chão e só decolam ou pousam pelo comando de Espaço ou F. No ar, as aves alternam entre voo quase horizontal em movimento e voo pairado. A tela também mostra a vida do hospedeiro. Outros especiais incluem casco defensivo, isca do verme, salto de aranha, cuspe e investida. A toupeira cava no ritmo nativo. Shift acelera o deslocamento dela e Espaço ou F alterna entre a superfície e o subterrâneo. O guaxinim faz o bote durante a posse e pula o chiado que travaria os comandos.
- **Duração com 100 de mana.** Cerca de 50 s em uma criatura sem ataque ou 28,6 s em uma criatura de combate, sem gastar mana em Blink.
- **Choque espiritual.** Se o hospedeiro morrer durante a possessão e o corpo da Yuna ainda estiver vivo, ela recebe metade da vida efetivamente perdida pelo animal desde o início da possessão. O total de perdas é limitado à vida máxima do animal na entrada. Em um animal com 100 de vida máxima, possuído já com 40 e que morreu sem curar, Yuna recebe 20 de dano. Soltar antes da morte ou possuir como fantasma evita o choque.
- **Fantasma.** Yuna ainda pode possuir criaturas com o guizo vazio ou durante a exaustão. A drenagem no hospedeiro é a mesma. Os 3 de mana/s se aplicam enquanto ela estiver livre.

## Guizo Espiritual

| Uso | Regra |
| --- | --- |
| Encaixe | Equipamento exclusivo da Yuna. A carga aparece no item como 100% ou 0%. Permanece com ela ao morrer nos modos com fantasma quando equipado ou no inventário principal. O guizo equipado tem prioridade. Guizos em mochilas e baús não contam para a recarga ou o retorno. |
| Reviver com carga | Como fantasma livre, use o botão direito nos ossos da morte atual a até 5 unidades. Yuna gasta uma carga e volta com 1 HP. Ressurreições normais preservam a carga. |
| Retorno de emergência | Com o Guizo vazio ou ausente, Yuna volta com 1 HP. A base configurada permanece igual (150 por atributo por padrão). A exaustão bloqueia 90% da vida e da sanidade e 70% da fome. Os limites iniciais são 15, 15 e 45, respectivamente. A parte azul da barra diminui conforme o teto sobe, sem recuperar pontos. O jogo calcula os percentuais sobre a base completa. Outra emergência fica disponível após 5 minutos de jogo. |
| Recarga | Em vida, mantenha o guizo vazio equipado ou no inventário e use `Shift + V`. O ritual leva 3 s e cobra 50 de mana e 1 Combustível do Pesadelo na conclusão. Interromper a meditação ou perder o guizo durante o ritual preserva os recursos. |
| Fabricação | Sem um guizo consigo, procure Guizo Espiritual nas abas Personagem ou Magia. A receita usa 2 pepitas de ouro, 1 seda e 1 Combustível do Pesadelo. O item fabricado começa vazio. |

A exaustão e a carga ficam salvas. Recarga e ressurreição com uma carga normal podem acontecer durante a exaustão. O tempo restante é preservado.

## Atalhos

| Controle padrão | Ação |
| --- | --- |
| `Z` | Entrar ou sair da postura selvagem |
| `H` | Levantar ou abaixar o capuz |
| `X` em vida | Projetar ou retornar ao corpo |
| `X` como fantasma | Buscar a criatura mais próxima, cancelar a aproximação ou sair da posse |
| `V` | Meditar ou levantar |
| `Shift + V` | Carregar o guizo |
| Botão do meio | Rolar ou usar Blink na possessão |
| Botão direito | Possuir como fantasma ou espírito, soltar o hospedeiro ou reviver nos próprios ossos |
| Botão esquerdo | Selecionar na projeção ou fixar alvo no combate |
| `Espaço` em projeção | Seguir a criatura elegível mais próxima para possuir |
| `WASD`, `Shift`, `F` e `Espaço` | Mover, acelerar, atacar e usar especiais no hospedeiro |

Os atalhos principais podem ser trocados nas configurações do mod. Se você mudar a tecla de meditação, use `Shift` junto da tecla escolhida para carregar o guizo. Em multiplayer, os clientes e o servidor usam a mesma versão do mod.

[Histórico de mudanças](CHANGELOG_YUNA.md) · [Instalação e arquivos do projeto](README.md)
