# Yuna - Gata Espiritual

Mod de personagem para *Don't Starve Together*. Yuna corre de quatro, luta com as garras e projeta o espírito para possuir animais. Ela também pode criar um vínculo com um Catcoon, cuidar dele e preparar um lar para seu espírito.

![Yuna de frente, de perfil e de costas, com e sem capuz](tools/yuna_corpo.png)

**[English character guide](YUNA_GUIDE.md)** · [Ficha em português](FICHA_YUNA.md) · **[简体中文指南](YUNA_GUIDE_ZH.md)**

Na 2.2.3, a interface da Yuna usa o idioma do jogo em Automático. O anfitrião pode escolher outro idioma na configuração do mod. A interface de convidados segue o idioma de cada pessoa. O mod oferece português do Brasil, chinês simplificado e inglês.

A opção **Idioma** controla o menu e a interface da Yuna para quem hospeda pelo jogo, além das falas compartilhadas. Em **Automático**, as falas seguem o idioma do anfitrião na superfície e nas cavernas. Um dedicado independente usa o idioma do mundo definido no arquivo cluster.ini. Se o idioma estiver ausente ou sem tradução, o mod usa inglês.

Em servidores dedicados, deixe `YUNA_LANGUAGE = "auto"` nas opções da Yuna ou defina `"en"`, `"pt_BR"` ou `"zh"` para fixar as falas. Uma escolha manual salva tem prioridade. Para manter as falas iguais, use a mesma opção nos arquivos `Master/modoverrides.lua` e `Caves/modoverrides.lua`.

## Instalação da versão 2.2.3

1. Baixe o [ZIP instalável da Yuna](versoes/yuna_nekomimi-2.2.3.zip).
2. Extraia a pasta `yuna_nekomimi` em `Don't Starve Together/mods/`. Confira se o arquivo `mods/yuna_nekomimi/modinfo.lua` está diretamente nessa pasta.
3. Ative o mod da Yuna em **Mods do servidor**. O anfitrião e os demais jogadores precisam da mesma versão.
4. Para mudar o idioma da Yuna ao hospedar, abra a engrenagem do mod, escolha **Idioma** e aplique. O menu muda ao aplicar. Reabra o mundo para carregar o HUD e as falas nesse idioma.

O ZIP da versão contém os 103 arquivos usados pelo jogo. O botão **Code → Download ZIP** do GitHub baixa o projeto completo, incluindo as ferramentas de desenvolvimento.

## Ficha da Yuna

Yuna come carne e peixe. Mel e derivados de mel são a única exceção fora da carne.

O Catcoon pode chegar ao nível 20, com 455 de vida e 44 de dano base. A [tabela de níveis e XP](FICHA_YUNA.md#nível-do-catcoon) mostra os requisitos de cada nível.

Na superfície, os botões **Seguir**, **Livre** e **Recuar** no HUD dão ordens ao Catcoon de coleira à distância (o HUD é arrastável segurando o botão direito; `F7` reseta o layout). Ele percorre o caminho a 2× da velocidade normal, inclusive ao sair do próprio tronco para atender à chamada, e `Catcoon: rotas longas` vem em **Médio** por padrão para contornar baías e litorais por terra.

De quatro, Yuna ganha velocidade, dano e visão noturna. A fome cai ao dobro da velocidade normal quando corre e 15% mais rápido quando está parada, por padrão. A postura consome estamina mesmo parada e faz Yuna receber 15% a mais de dano de golpes. Nas cavernas, a visão usa o horário do relógio da caverna.

Pressione **H** com a cabeça livre para ajustar o capuz. Levantado e sem chapéu, ele oferece 70% de proteção contra a chuva. [Ver o capuz](FICHA_YUNA.md#capuz-e-alimentação) · [Hood guide in English](YUNA_GUIDE.md#hood-and-food) · [兜帽与饮食（简体中文）](YUNA_GUIDE_ZH.md#兜帽与饮食)

Yuna é carnívora. Carnes dão 15% a mais nos ganhos de vida, fome e sanidade, e pratos de peixe curam 25% a mais. A carne de monstro não causa dano de vida e aplica metade da perda normal de sanidade.

A [ficha completa da personagem](FICHA_YUNA.md) reúne os atributos, passivas, habilidades, atalhos e custos.

## Tocas e troncos ocos

- Use o **botão direito** para entrar em uma toca de coelho, num montinho de toupeira ou num tronco oco do Catcoon. No tronco, o botão esquerdo oferece **Vasculhar**.
- Use **Shift + botão direito** com a Yuna para convidar outros personagens por **10 segundos**. Clique com o botão direito na saída para subir, mesmo depois de fechar a janela de entrada.
- As salas protegem da chuva e abafam a tempestade. As tocas têm luz quente. O tronco é menor e tem madeira, musgo e iluminação esverdeada. A toupeira e o Catcoon guardam itens que podem ser recolhidos durante a visita.
- Para testar pelo console, use `c_spawn("rabbithole")`, `c_spawn("molehill")` ou `c_spawn("catcoonden")`.

[Regras das tocas, visitantes e moradores](FICHA_YUNA.md#tocas-e-visitantes)

## Companheiro Catcoon

Brinque de buscar com a **Bolinha de Palha** e conquiste a confiança de um Catcoon selvagem com brincadeiras, comida, presentes (pétalas, pinha, bolota, cone de graveto ou pedra) e carinho — até **20 pontos de confiança por dia**. Ao chegar a 100 de confiança, Yuna pode ter um companheiro. A **Coleira do Vínculo** permite dar um nome, consultar a personalidade e pedir para seguir (distância curta: acompanha a partir de 8 unidades e para em 4), ficar, passear livremente ou voltar ao tronco. Em Seguir, ele acompanha Yuna para dentro do próprio tronco oco e sai junto (em tocas de coelho ou toupeira, aguarda na superfície). No modo Livre, ele alterna passeios e descanso conforme a confiança e a satisfação. O nome aparece acima do companheiro e ele aceita ordens mesmo com fome.

### Personalidades do Catcoon

Sua rotina diária molda uma das quatro personalidades (com a **Coleira do Vínculo** equipada):

| Personalidade | Como treinar | Limite de hábito/dia | Bônus com coleira |
| --- | --- | ---: | --- |
| **Brincalhão (Playful)** | Devolver a Bolinha de Palha | 2 | Buscar a bolinha recupera **+5 de sanidade** (até 2×/dia) |
| **Caçador (Hunter)** | Abater presas pequenas perto da Yuna | 1 | **+20% de dano** contra presas pequenas (fora da possessão) |
| **Carinhoso (Affectionate)** | Carinho ou 60 s de companhia | 1 | Cochilos recuperam **+8 de sanidade/min** da dona próxima (100% até 6 u, queda suave até 8 u; não acorda com a dona por perto) |
| **Colecionador (Collector)** | Dar pétalas, pinha, bolota, cone de graveto ou pedra | 1 | **20% de chance** de variar o presente natural (pétalas, pena de corvo, pinha ou teia) |

- A primeira categoria a atingir **6 pontos** define a personalidade ativa; outra categoria assume quando ultrapassar a pontuação da atual.
- Cada categoria **acima de 6 pontos** perde **1 ponto por dia perdido** sem praticar a atividade, até o piso mínimo de **6 pontos** (categorias abaixo de 6 não caem), com teto máximo de **20 pontos**, facilitando trocar de personalidade em mundos longos.
- Os 5 presentes de colecionador também dão **+1 de confiança** (até **3×/dia**) e são consumidos diretamente, sem ir para o inventário do Catcoon nem para o depósito do tronco oco.

Quando o Catcoon morre, seu espírito aparece onde ele caiu e depois repousa no ninho. Se ele ficar sem casa, use um **Kit de Mudança**. A alma chega ao novo ninho em **30 segundos de jogo**. No tronco esgotado, um **Fragmento de Alma** recupera uma vida, e o ritual completo restaura nove. [Vidas espirituais e retorno](FICHA_YUNA.md#vidas-espirituais-do-catcoon)

![Fragmento de Alma e espírito do Catcoon](tools/sprites_catcoon/sprites.png)

## Guizo espiritual

Yuna começa com o Guizo Espiritual carregado no encaixe próprio da barra. Para mover um guizo de uma versão anterior, use o botão direito sobre ele no inventário. A durabilidade do item indica **100%** com carga e **0%** quando vazio. O Guizo permanece com Yuna ao morrer nos modos com fantasma, equipado ou no inventário principal. Com o Guizo carregado e equipado no slot próprio, clique com o botão direito nos próprios ossos para gastar a carga e voltar com 1 de vida.

Para recarregar, equipe o Guizo vazio no slot próprio e use **Shift + V** em vida. A meditação leva 3 segundos e custa 50 de mana e 1 Combustível do Pesadelo. Se perder o item, fabrique um guizo vazio na aba **Personagem** ou **Magia** com 2 pepitas de ouro, 1 seda e 1 Combustível do Pesadelo.

Sem carga, a emergência ressuscita Yuna com 1 HP e 20 de sanidade. Os atributos mantêm a base de 150. No início, ficam disponíveis até 15 de vida, 45 de fome e 30 de sanidade. A área azul das barras indica a parte bloqueada e diminui durante 5 minutos. O espaço liberado precisa ser preenchido normalmente. Ao fim desse prazo, outra emergência fica disponível. O fantasma ainda pode possuir animais e recupera 3 de mana por segundo quando está livre.

## Possessão e combate

Como espírito, clique numa criatura para se aproximar e possuir automaticamente, ou pressione **Espaço** para escolher a criatura mais próxima. Como fantasma, use o botão direito. Durante a possessão, clique com o botão esquerdo para seguir e atacar um inimigo. **WASD** cancela a ordem de movimento ou ataque.

Uma alminha azulada indica aos jogadores próximos que a Yuna está no animal. Com o PvP desligado, o Catcoon domesticado fica protegido contra dano de jogadores mesmo durante a posse. Os demais hospedeiros seguem as regras de combate do jogo.

A barra de possessão mostra os comandos da criatura, os atalhos e a recarga do ataque, do especial e do Blink. Aves comuns começam no chão. **Espaço** ou **F** alterna entre decolar e pousar. [Ver os ícones](tools/yuna_actions.png)

## Arquivos do projeto

- [Revisar falas da Yuna em português e inglês](FALAS_YUNA.md) · [Catálogo em JSON](FALAS_YUNA.json)
- [Código e recursos do mod](yuna_nekomimi/) · [Histórico e controles](CHANGELOG_YUNA.md)
- [Yuna no Spriter](yuna_nekomimi/exported/yuna/yuna.scml) · [Fantasma no Spriter](yuna_nekomimi/exported/ghost_yuna_build/ghost_yuna_build.scml)
- [Folha de peças](tools/yuna_pecas.png) · [PNG transparente](tools/yuna_pecas_transparente.png) · [Mapa de recortes](tools/yuna_pecas.json)
- [Corrida, repouso e saída da postura selvagem](tools/yuna_feral.gif) · [Golpe de garra](tools/yuna_claws.gif) · [Animação do capuz](tools/yuna_hood.gif)

## Esboços iniciais

Dois desenhos feitos no papel durante a criação da Yuna.

- [Yuna de corpo inteiro](docs/esbocos/yuna-corpo-inteiro.png) mostra a primeira ideia para o moletom, as orelhas e a cauda.
- [Estudos do rosto e do capuz](docs/esbocos/yuna-rosto-e-capuz.png) reúne variações da franja e do capuz, além de um esboço da Yuna sentada.

## Desenvolvimento

Os [scripts em Python](tools/) usam Pillow e NumPy. Para atualizar as folhas a partir dos projetos do Spriter, execute `python tools/yuna_sheet.py` na raiz deste repositório.

A geração completa usa também o modelo local `dummy_template` em uma pasta irmã deste repositório. As rotinas de compilação e prévia procuram o jogo e as ferramentas da Klei na instalação local da Steam. Esses recursos externos ficam fora deste repositório. O ZIP instalável já contém os recursos compilados.

Para testar a lógica com componentes simulados, rode `lua5.1 tools/test_yuna_balance.lua` na raiz do projeto.

Veja o [guia de desenvolvimento](GUIA_MODDING_DST_YUNA.md).

## Licença

MarceloOwO disponibiliza o material original da Yuna sob a [licença MIT](LICENSE). Partes derivadas do modelo base do Spriter e recursos da Klei seguem os termos de seus titulares, inclusive quando aparecem em arquivos compilados no ZIP. [Avisos e licenças de terceiros](THIRD_PARTY_NOTICES.md)

## Créditos

Yuna é uma personagem de fã gratuita e não oficial, baseada nos esboços originais do criador. O desenvolvimento teve auxílio de IA no código, na arte procedural, na localização e nos testes.

- Modelo base da personagem e configuração do Spriter. [Extended Sample Character DST, de Dragon Wolf Leo](https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether)
- Inspiração para a movimentação no modo selvagem e a projeção espiritual. [MangEM (芒伊木), de Mem-芒伊木 e colaboradores](https://steamcommunity.com/sharedfiles/filedetails/?id=3027486043)
- Don't Starve Together e Don't Starve Mod Tools são da Klei Entertainment.

[Guia completo (EN)](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE.md) · [Ficha completa (PT-BR)](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/FICHA_YUNA.md) · [完整角色指南 (简体中文)](https://github.com/NekomimiOwO/yuna-nekomimi/blob/main/YUNA_GUIDE_ZH.md)

[Créditos para a Workshop](CREDITOS_WORKSHOP.txt)
