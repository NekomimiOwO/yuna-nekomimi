# Falas da Yuna

**Versão 2.1.6** · **71 falas ativas** · 53 automáticas e 18 de exame

Para sugerir uma troca, copie o identificador da linha e escreva o novo texto em português, inglês ou nos dois idiomas. Os textos nas tabelas reproduzem o mod. As condições foram resumidas para revisão.

[Falas automáticas](#falas-automáticas) · [Exames](#exames) · [Perfil](#perfil) · [Textos de apoio](#textos-de-apoio) · [Adaptações](#adaptações) · [JSON](FALAS_YUNA.json)

## Falas automáticas

### Corpo, combate e espírito

A fala do túnel bloqueado também pode sair para um convidado.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao terminar de comer algo que o mod identifica como peixe ou fruto do mar.<br>`ate_fish` | Nya~! Peixinho delicioso! :3 | Nya~! Delicious fish! :3 |
| Ao errar pelo sorteio de 15% um golpe corpo a corpo que alcançaria o alvo. Só vale para o corpo da Yuna.<br>`melee_miss` | Errou! | Miss! |
| Ao tentar ficar de quatro com menos de 15 de estamina.<br>`need_stamina` | Sem estamina suficiente para o modo selvagem! | I need more stamina to go feral! |
| Quando a estamina zera de quatro e Yuna volta a ficar em pé.<br>`out_stamina` | Sem fôlego... preciso recuperar estamina! | I'm out of breath... I need a rest! |
| Ao tentar usar Blink com a ação disponível e menos de 10 de mana, no próprio corpo ou possuindo um animal.<br>`need_blink` | Sem mana para usar blink! | Not enough mana to blink! |
| Ao tentar iniciar a projeção ou uma possessão elegível com menos de 5 de mana.<br>`need_spirit` | Preciso de pelo menos 5 de mana! | I need at least 5 mana! |
| Ao tentar usar um especial de possessão pronto que exige alvo, sem um alvo válido ao alcance.<br>`no_target` | Nenhum alvo ao alcance! | No target in range! |
| Quando a mana zera durante uma possessão e o controle do animal termina.<br>`out_mana` | Sem mana espiritual... | Out of spirit mana... |
| Quando a criatura possuída morre e Yuna volta ao corpo ainda viva após o choque espiritual.<br>`shock` | Ai! O choque espiritual feriu meu corpo! | Ouch! I felt that all the way back in my body! |
| Ao terminar o salto de entrada quando a sala dentro da toca não pode ser aberta.<br>`den_blocked` | O túnel está bloqueado. | The tunnel is blocked. |

### Guizo e retorno

Na fala `emergency_in`, o jogo acrescenta o tempo restante em minutos e segundos, por exemplo `2:07`.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao tentar carregar sem um guizo no inventário principal ou equipado. Também vale se o guizo usado para iniciar o ritual não estiver mais disponível na conclusão.<br>`need_bell` | Preciso do Guizo Espiritual no inventário. | I need my Spirit Bell in my inventory. |
| Ao tentar carregar um guizo que já tem carga.<br>`full_bell` | O guizo já está carregado. | My bell is already charged. |
| Ao tentar carregar um guizo vazio com menos de 50 de mana.<br>`need_mana` | Preciso de 50 de mana para o guizo. | I need 50 mana to charge my bell. |
| Ao tentar carregar um guizo vazio com mana suficiente, sem Combustível do Pesadelo no inventário.<br>`need_fuel` | Preciso de 1 Combustível do Pesadelo. | I need one Nightmare Fuel. |
| Ao iniciar o ritual de 3 segundos de recarga do guizo com Shift + V.<br>`charging` | Carregando o guizo... | Charging my bell... |
| Ao concluir o ritual, gastar os recursos e colocar uma carga no guizo.<br>`charged` | Guizo espiritual carregado! | My Spirit Bell is charged! |
| Ao tentar reviver sem carga enquanto o retorno de emergência ainda está em recarga.<br>`emergency_in` | Emergência em `m:ss` | Emergency revival in `m:ss` |
| Ao completar o retorno de emergência nos próprios ossos sem uma carga de guizo.<br>`exhausted` | Retorno de emergência! Estou exausta por 5 minutos. | I'm back! I'll be exhausted for 5 minutes. |
| Ao reviver nos próprios ossos gastando a carga do Guizo Espiritual.<br>`revived` | O guizo me trouxe de volta! | My bell brought me back! |

### Amizade e domesticação

A amizade temporária por devoluções e a domesticação permanente por confiança têm falas diferentes.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Na primeira e na segunda devolução válidas de um Catcoon selvagem sem líder.<br>`fetch_trust` | Você trouxe de volta! Quer mais uma? | You brought it back! Another throw? |
| Após a terceira devolução válida, quando o Catcoon passa a seguir Yuna temporariamente.<br>`fetch_friend` | Agora somos amigos! | We're friends now! |
| Ao chegar a 100 de confiança e concluir a domesticação.<br>`bond_tamed` | Você me escolheu? Eu tava torcendo por isso. | You picked me? I was hoping you would. |
| Ao atingir 100 de confiança nas cavernas ou já tendo outro companheiro registrado. A confiança volta a 99.<br>`bond_unavailable` | Só posso criar um vínculo com um Catcoon na superfície. | I can only bond with one Catcoon on the surface. |
| Ao tentar acariciar sem vínculo, com outro dono ou com menos de 40 de confiança antes da domesticação.<br>`bond_shy` | Ainda tem receio de mim. | Still a little shy around me. |

### Cuidados com o Catcoon

**Falas ocasionais.** Os cuidados desta seção e o exame especial do companheiro compartilham um intervalo de 18 segundos por Yuna. Cada tentativa elegível tem 45% de chance de gerar uma fala. O intervalo começa mesmo quando não sai comentário. Se a ação completar a domesticação, a fala de vínculo tem prioridade.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao dar peixe ao Catcoon (até 2×/dia com ganho de confiança).<br>`bond_fish` | Guardei o melhor pedaço pra você. Não conta pra minha barriga. | I saved you the best bit. Don't tell my tummy. |
| Ao dar outra carne ao Catcoon (até 2×/dia com ganho de confiança).<br>`bond_meat` | Calma, dentinho! Meus dedos ainda estão aí. | Easy, little teeth! My fingers are still there. |
| Na primeira devolução do dia de um amigo ou companheiro.<br>`bond_fetch` | Já voltou? Tá treinando até dormindo? | That fast? Have you been practising in your sleep? |
| Na segunda e terceira devoluções do dia de um amigo ou companheiro.<br>`bond_fetch_again` | Tá bom, mais uma. A última, eu juro. | All right, one more throw. Last one, I promise. |
| Ao acariciar um companheiro já domesticado com confiança abaixo de 40.<br>`bond_pet_shy` | Só um cafuné de leve. Prontinho. | Just a little scratch. There you go. |
| Ao acariciar com 40 a 79 de confiança.<br>`bond_pet_soft` | Bem atrás da orelhinha, né? | Right behind the ears, huh? |
| Ao acariciar a partir de 80 de confiança.<br>`bond_pet_purr` | Prrrr... Pera, qual de nós dois fez isso? | Prrrr... Wait, which one of us was that? |
| Ao ganhar confiança por acumular 60 s com o Catcoon seguindo Yuna a até 10 unidades (até 2×/dia).<br>`bond_company` | Gosto de ouvir seus passinhos junto dos meus. | I like having your little footsteps next to mine. |
| Ao dar um presente de colecionador (pétalas, pinha, bolota, cone de graveto ou pedra) ao Catcoon (até 3×/dia com ganho de confiança).<br>`bond_gift` | Um tesourinho só pra você. | A little treasure just for you. |
| Quando Yuna acerta um Catcoon com registro de vínculo.<br>`bond_sorry` | Ai, miau Deus! Desculpa, pequenino. | Oh, whiskers! I'm sorry, little one. |

### Nome e comandos

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao salvar um nome válido para o companheiro.<br>`collar_name_done` | Esse nome combina com seus bigodes! | That name suits those whiskers! |
| Ao salvar o campo vazio ou só com espaços.<br>`collar_name_clear` | Por enquanto vou te chamar de pequenino. | Little one it is, for now. |
| Quando o nome é inválido ou passa de 32 caracteres ou 128 bytes.<br>`collar_name_invalid` | Escolha até 32 caracteres. | Choose up to 32 characters. |
| Ao salvar quando o companheiro mudou de estado, morreu, saiu de alcance ou já não é o mesmo do painel.<br>`collar_name_retry` | O nome não mudou. Abra o menu do companheiro de novo. | Name unchanged. Open my companion's menu again. |
| Ao mandar o Catcoon para casa sem um tronco válido e seguro.<br>`collar_nohome` | Primeiro precisamos de um tronco seguro. | We need a safe stump first. |
| Ao chamar o Catcoon na superfície.<br>`collar_call_say` | Vem cá, %s! | Come here, %s! |
| Ao dar a ordem de recuo na superfície.<br>`collar_retreat_say` | Sai daqui, %s! | Get out of here, %s! |
| Quando o tronco não pode liberar o Catcoon chamado.<br>`collar_call_blocked` | O tronco não abre agora. | The stump won't open right now. |

### Mudança de lar e ritual

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Quando o companheiro vivo não está disponível a até 10 unidades do kit e a mudança não pode usar uma alma sem lar.<br>`move_near` | Preciso do meu Catcoon domesticado por perto. | I need my tame Catcoon nearby. |
| Quando o kit, o terreno, a distância da dona ou as condições do tronco antigo impedem a mudança.<br>`move_invalid` | Preciso do meu próprio kit em terra firme. | I need my own kit on solid ground. |
| Se o Catcoon está ocupado, dormindo ou em perigo, ou se a mudança precisa esperar.<br>`move_wait` | Vamos tentar quando tudo se acalmar. | Let's try when things calm down. |
| Quando o tronco de origem está sendo visitado ou ainda está aberto a convidados.<br>`move_occupied` | Vamos esperar as visitas saírem. | Let's wait for the visitors to leave. |
| Quando o tronco antigo não comporta os itens dele e do Catcoon juntos.<br>`move_full` | Precisamos liberar espaço no tronco antigo. | We need more room in the old stump. |
| Quando o companheiro vivo termina a mudança para o novo tronco.<br>`move_done` | Bem-vindo ao novo lar, pequenino! | Welcome home, little one! |
| Ao tentar transferir com o kit uma alma que já tem um lar.<br>`move_spirit_housed` | A alma do meu Catcoon já tem um lar. Vou examinar o tronco dele. | My Catcoon's spirit already has a home. I'll check its hollow stump. |
| Quando o kit acolhe uma alma sem lar e começa a espera de 30 segundos.<br>`spirit_rehoused` | Seu espírito agora tem um lar. Vou esperar por você. | Your spirit has a home again. I'll wait for you. |
| Ao tentar o ritual sem os 40 de mana, dois Combustíveis do Pesadelo ou uma Gema Roxa necessários.<br>`spirit_need` | Preciso de 40 de mana, 2 Combustíveis do Pesadelo e 1 Gema Roxa. | I need 40 mana, 2 Nightmare Fuel and a Purple Gem. |
| Ao concluir a oferenda do ritual de nove vidas e iniciar um dia de descanso.<br>`spirit_started` | Nove vidas recuperadas. Descanse aqui por um dia, pequenino. | Nine lives restored. Rest here for a day, little one. |
| Ao oferecer um fragmento a uma alma sem vidas. Recupera uma vida e inicia um dia de descanso.<br>`fragment_return` | Uma vida recuperada. Descanse aqui por um dia, pequenino. | One life restored. Rest here for a day, little one. |

## Exames

### Exames de criaturas e objetos

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao examinar um Catcoon sem descrição personalizada do vínculo.<br>`inspect_catcoon` | Um primo gatinho! Vamos correr de 4 patas juntos? :3 | A little cousin! Race you on all fours? :3 |
| Ao examinar o peixe cru que usa a chave FISH do jogo. Outras espécies têm entradas próprias.<br>`inspect_fish` | Nyaaa! Peixinho fresco!! Meu favorito! :3 | Nyaaa! Fresh fish! My favorite! :3 |
| Ao examinar o peixe assado que usa a chave FISH_COOKED do jogo.<br>`inspect_fish_cooked` | Cheirinho maravilhoso de peixe assado! Nya~! | Grilled fish smells so good! Nya~ |
| Ao examinar um cão de caça comum.<br>`inspect_hound` | Hsss! Sai pra lá, cachorrão feio! | Hsss! Back off, you big mutt! |
| Ao examinar Carne de Monstro crua.<br>`inspect_monstermeat` | Cheira estranho, mas meu estômago felino aguenta! Nya~ | Smells odd... but this kitty can stomach it! Nya~ |
| Ao examinar um objeto que usa a descrição genérica da personagem.<br>`inspect_describe_generic` | Nya~ O que é isso? :3 | Nya~ What's this? :3 |
| Ao examinar a Bolinha de Palha como Yuna.<br>`strawball_yuna` | Vamos brincar mais uma vez? | Ready for another throw? |
| Ao examinar um Guizo Espiritual jogando como Yuna, com ou sem carga.<br>`bell_yuna` | Quando está carregado, consigo ouvi-lo até do outro lado. | When it's charged, I can hear it from the other side. |
| Ao examinar a saída dentro de uma toca de coelho, toupeira ou tronco oco de Catcoon.<br>`den_inspect` | Sinto cheiro de ar fresco vindo desse túnel. | I can smell fresh air up this tunnel. |

### Exame do companheiro

Para a dona de um Catcoon com coleira, vale a mesma chance de 45% dos cuidados. O sono tem prioridade sobre a fome. Se estiver acordado e com satisfação de pelo menos 40%, metade dos comentários especiais é a saudação e metade depende da confiança.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao examinar o companheiro com coleira dormindo. Tem prioridade sobre a fome.<br>`bond_sleep` | Ai, que fofo dormindo. Tá correndo atrás da bolinha no sonho? | Aww, you're so cute when you're asleep. Chasing a ball in your dreams? |
| Ao examinar o companheiro acordado com coleira e satisfação abaixo de 40%.<br>`bond_hungry` | Foi a sua barriga que roncou ou a minha? | Was that your tummy or mine? |
| Ao examinar o companheiro acordado e sem fome, se sair a saudação no sorteio.<br>`bond_hello` | Como está você, gatinho~ | How are you, little kitty~ |
| Ao examinar o companheiro com coleira, acordado, sem fome e com 0–19 de confiança.<br>`bond_resentful` | Vou sentar aqui do lado. Vem quando quiser. | I'll sit over here. Take your time. |
| Ao examinar o companheiro com coleira, acordado, sem fome e com 20–39 de confiança.<br>`bond_wary` | Pode cheirar minha patinha primeiro. | Here, sniff my paw first. |
| Ao examinar o companheiro com coleira, acordado, sem fome e com 40–59 de confiança.<br>`bond_comfortable` | Ah, então é aí que você afia as unhas! | Oh, so that's your scratching stump! |
| Ao examinar o companheiro com coleira, acordado, sem fome e com 60–79 de confiança.<br>`bond_attached` | Duas caudas, uma trilha. Vamos? | Two tails, one trail. Shall we? |
| Ao examinar o companheiro com coleira, acordado, sem fome e com 80–99 de confiança.<br>`bond_loyal` | Eu reconheço esse passinho de longe. | I know that little step anywhere. |
| Ao examinar o companheiro com coleira, acordado, sem fome e com 100 de confiança.<br>`bond_spiritual` | Até do outro lado eu reconheço seu ronronar. | I'd know your purr on the other side, too. |

## Perfil

A citação e a apresentação aparecem no perfil da personagem e ficam fora da contagem de falas em jogo.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Na tela de seleção ou no perfil, no espaço da citação da personagem.<br>`quote` | "Miau! Aposto que chego primeiro!" | "Meow! Bet I can beat you there!" |

**Português (Brasil)**

Posso sair do meu corpo para possuir animais ou correr de quatro e enxergar no escuro. No modo selvagem, fico mais rápida e forte, mas os golpes doem mais e me canso depressa. Recupero as forças meditando e esquivo com o Blink. Meu capuz me protege da chuva. Começo com o Guizo Espiritual carregado e posso usá-lo para reviver nos meus próprios ossos. Ganho a confiança do Catcoon brincando de buscar e cuidando dele. Quando viramos companheiros, posso dar uma coleira a ele e ajudar seu espírito a encontrar o caminho de casa.

**English**

I can slip out of my body to possess animals or run on all fours to see in the dark. Going feral makes me faster and stronger, but hits hurt more and I tire quickly. I recover by meditating and dodge with Blink. My hood keeps the rain off. I start with a charged Spirit Bell and can use it to revive at my own remains. I earn a Catcoon's trust by playing fetch and looking after it. Once we bond, I can give it a collar and help its spirit find its way home.

## Textos de apoio

### Mensagens de exame

O jogo substitui `%d` por um número. A descrição do tronco pode combinar o número de vidas com o estado do espírito.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao examinar um Catcoon com registro de confiança, sem acesso ao painel da coleira. Os números indicam confiança e ganho de hoje.<br>`bond_status` | Confiança %d/100. Hoje +%d/20. | Trust %d/100. Today +%d/20. |
| Ao examinar o próprio tronco. O jogo insere o número de vidas e pode acrescentar uma das três frases abaixo.<br>`spirit_lives` | Vidas espirituais restantes: %d. | Spiritual lives remaining: %d. |
| Enquanto a alma ainda está a caminho do novo lar.<br>`spirit_on_its_way` | O espírito dele ainda está a caminho. | Its spirit is still finding its way here. |
| Enquanto o Catcoon aguarda o retorno no tronco.<br>`spirit_resting` | O espírito dele descansa aqui por um dia. | Its spirit is resting here for a day. |
| Quando a alma no tronco ainda precisa de uma oferenda.<br>`spirit_exhausted` | O espírito dele precisa de um ritual para voltar. | Its spirit needs a ritual to return. |

### Descrições compartilhadas

Esses textos foram escritos para os itens do mod e podem aparecer para outros personagens. A Yuna tem falas próprias para a bolinha e o guizo, listadas em [Exames](#exames).

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao examinar o item Fragmento de Alma.<br>`fragment_inspect` | Uma vida deixada por um Catcoon selvagem. | A life left behind by a wild Catcoon. |
| Ao examinar o item Kit de Mudança.<br>`move_inspect` | Um tronco vazio, pronto para receber seu morador. | An empty stump, ready for its resident. |
| Ao examinar o item Tronco Abandonado.<br>`move_abandoned` | Com um martelo, dá pra recuperar madeira. | I could salvage some wood with a hammer. |
| Ao examinar o item Guizo Espiritual.<br>`bell_inspect` | Um pequeno guizo de bronze. | A little bronze bell. |
| Ao examinar o item Bolinha de Palha.<br>`strawball_inspect` | Uma bolinha de capim trançado. | A little ball of woven grass. |

### Falas silenciosas do capuz

O mod mantém as duas traduções, mas os controles atuais silenciam essas falas. A antiga fala da Caça Furtiva (`ambush`) saiu do código.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao levantar o capuz, se a animação for chamada sem silenciar a fala.<br>`hood_on` | Capuz de gatinho colocado! :3 | Kitty hood up! :3 |
| Ao abaixar o capuz, se a animação for chamada sem silenciar a fala.<br>`hood_off` | Orelhinhas livres ao vento~ | I can feel the breeze on my ears~ |

## Adaptações

### Adaptações em uso

A Yuna herda as falas genéricas do DST. O mod altera estes textos em português para os estados indicados. A coluna em inglês mostra a referência do jogo instalado.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Ao examinar Abigail. Ativa em LEVEL1.<br>`DESCRIBE.ABIGAIL` | Ah, que lacinho fofo! | Awww, she has a cute little bow. |
| Ao examinar um morcego Batilisk. Ativa em GENERIC.<br>`DESCRIBE.BAT` | Ai! Que susto! | Ack! That's terrifying! |
| Ao examinar um baú de escamas. Ativa em GENERIC.<br>`DESCRIBE.DRAGONFLYCHEST` | Quase tão seguro quanto um cofre! | Next best thing to a lockbox! |
| Ao examinar a árvore-cogumelo alta coberta de teias. Ativa em GENERIC.<br>`DESCRIBE.MUSHTREE_TALL_WEBBED` | As aranhas devem gostar muito desta árvore. | The spiders thought this one was important. |
| Ao examinar um Rock Lobster. Ativa em GENERIC.<br>`DESCRIBE.ROCKY` | Que garras assustadoras! | It has terrifying claws. |
| Ao examinar um ovo podre. Ativa em GENERIC.<br>`DESCRIBE.ROTTENEGG` | Eca! Que fedor! | Ew! It stinks! |
| Ao examinar podridão. Ativa em GENERIC.<br>`DESCRIBE.SPOILED_FOOD` | Uma bola de comida podre cheia de pelos. | It's a furry ball of rotten food. |
| Ao examinar o Codex Umbra de Maxwell. Ativa em GENERIC.<br>`DESCRIBE.WAXWELLJOURNAL` | Sinistro. | Spooky. |

### Referências históricas

As chaves abaixo estão ausentes na tabela de falas do DST instalado. Os textos foram preservados apenas para consulta.

| Quando aparece | Português (Brasil) | English |
|---|---|---|
| Entrada legada para a tentativa de consertar uma vela que não precisa de reparo.<br>`ACTIONFAIL.SAIL.REPAIR` | Não precisa de conserto. | It doesn't need repairing. |
| Quando o jogo bloqueia a retirada da partida por haver perigo.<br>`ANNOUNCE_NODANGERAFK` | Agora não é hora de fugir da briga! | Now's not the time to flee this fight! |
| Ao examinar um portal de migração cujo destino está cheio.<br>`DESCRIBE.MIGRATION_PORTAL.FULL` | Parece que está cheio do outro lado. | It seems to be popular over there. |
| Ao examinar um portal de migração no estado genérico.<br>`DESCRIBE.MIGRATION_PORTAL.GENERIC` | Talvez eu encontre meus amigos do outro lado. | If I had any friends, this could take me to them. |
| Ao examinar um portal de migração no estado aberto.<br>`DESCRIBE.MIGRATION_PORTAL.OPEN` | Se eu atravessar, ainda vou ser eu? | If I step through, will I still be me? |

## Arquivos de origem

- [Falas em inglês e português](yuna_nekomimi/scripts/yuna_strings.lua)
- [Adaptações do jogo](yuna_nekomimi/scripts/speech_yuna.lua)
- [Catálogo com arquivos e condições](FALAS_YUNA.json)

## Créditos

Yuna é uma personagem de fã gratuita e não oficial, baseada nos esboços originais do criador. O desenvolvimento teve auxílio de IA no código, na arte procedural, na localização e nos testes.

- Modelo base da personagem e configuração do Spriter. [Extended Sample Character DST, de Dragon Wolf Leo](https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether)
- Inspiração para a movimentação no modo selvagem e a projeção espiritual. [MangEM (芒伊木), de Mem-芒伊木 e colaboradores](https://steamcommunity.com/sharedfiles/filedetails/?id=3027486043)
- Don't Starve Together e Don't Starve Mod Tools são da Klei Entertainment.

[Guia completo da personagem, controles e mecânicas](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE.md)
