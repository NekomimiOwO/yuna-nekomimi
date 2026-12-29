-- Each row contains English first, then Brazilian Portuguese.
local messages = {
    title = { "Yuna - The Nekomimi", "Yuna - Gata Espiritual" },
    about = {
        "I can slip out of my body to possess animals or run on all fours to see in the dark. Going feral makes me faster and stronger, but hits hurt more and I tire quickly. I recover by meditating and dodge with Blink. My hood keeps the rain off. I start with a charged Spirit Bell and can use it to revive at my own remains. I already know how to craft fishing rods from the start. I earn a Catcoon's trust by playing fetch and looking after it. Once we bond, I can give it a collar and help its spirit find its way home.",
        "Posso sair do meu corpo para possuir animais ou correr de quatro e enxergar no escuro. No modo selvagem, fico mais rápida e forte, mas os golpes doem mais e me canso depressa. Recupero as forças meditando e esquivo com o Blink. Meu capuz me protege da chuva. Começo com o Guizo Espiritual carregado e posso usá-lo para reviver nos meus próprios ossos. Já sei fabricar varas de pesca desde o início. Ganho a confiança do Catcoon brincando de buscar e cuidando dele. Quando viramos companheiros, posso dar uma coleira a ele e ajudar seu espírito a encontrar o caminho de casa.",
    },
    trait_spirit = { "*Possesses animals as a spirit", "*Projeta e possui animais" },
    trait_catcoon = { "*Bonds with one Catcoon", "*Domestica um Catcoon" },
    trait_feral = { "*Sees in the dark on all fours", "*De quatro, vê no escuro" },
    selection_resources = { "Mana %d  •  Stamina %d", "Mana %d  •  Estamina %d" },
    trait_bell = { "*Starts with her Spirit Bell", "*Começa com Guizo Espiritual" },
    trait_diet = { "*Fish restore her sanity", "*Peixe recupera sanidade" },
    trait_accuracy = { "*Misses 15% of melee hits", "*Erra 15% dos golpes de perto" },
    quote = { "\"Meow! Bet I can beat you there!\"", "\"Miau! Aposto que chego primeiro!\"" },
    survival = { "Moderate", "Moderada" },
    den_enter = { "Enter", "Entrar" },
    stump_enter = { "Enter stump", "Entrar no tronco" },
    den_leave = { "Climb out", "Voltar à superfície" },
    den_open_guests = { "Open for guests", "Abrir para visitantes" },
    den_exit = { "Burrow exit", "Saída da toca" },
    den_inspect = { "I can smell fresh air up this tunnel.", "Sinto cheiro de ar fresco vindo desse túnel." },
    den_blocked = { "The tunnel is blocked.", "O túnel está bloqueado." },
    strawball = { "Straw Ball", "Bolinha de Palha" },
    strawball_recipe = { "Play fetch with a Catcoon.", "Jogue para um Catcoon buscar." },
    fetch_trust = { "You brought it back! Another throw?", "Você trouxe de volta! Quer mais uma?" },
    fragment_name = { "Soul Fragment", "Fragmento de Alma" },
    fragment_inspect = { "A life left behind by a wild Catcoon.", "Uma vida deixada por um Catcoon selvagem." },
    fragment_apply = { "Offer Soul Fragment", "Oferecer Fragmento de Alma" },
    fragment_return = { "One life restored. Rest here for a day, little one.", "Uma vida recuperada. Descanse aqui por um dia, pequenino." },
    spirit_rite = { "Call back Catcoon", "Fazer ritual do Catcoon" },
    spirit_lives = { "Spiritual lives remaining: %d.", "Vidas espirituais restantes: %d." },
    spirit_resting = { "Its spirit is resting here for a day.", "O espírito dele descansa aqui por um dia." },
    spirit_exhausted = { "Its spirit needs a ritual to return.", "O espírito dele precisa de um ritual para voltar." },
    spirit_need = { "I need 40 mana, 2 Nightmare Fuel and a Purple Gem.", "Preciso de 40 de mana, 2 Combustíveis do Pesadelo e 1 Gema Roxa." },
    spirit_started = { "Nine lives restored. Rest here for a day, little one.", "Nove vidas recuperadas. Descanse aqui por um dia, pequenino." },
    spirit_on_its_way = { "Its spirit is still finding its way here.", "O espírito dele ainda está a caminho." },
    spirit_rehoused = { "Your spirit has a home again. I'll wait for you.", "Seu espírito agora tem um lar. Vou esperar por você." },
    move_kit = { "Catcoon Moving Kit", "Kit de Mudança do Catcoon" },
    move_recipe = { "Set up a new home for your tame Catcoon.", "Prepare um lar para o seu Catcoon domesticado." },
    move_inspect = { "An empty stump, ready for its resident.", "Um tronco vazio, pronto para receber seu morador." },
    move_old = { "Abandoned Stump", "Tronco Abandonado" },
    move_abandoned = { "I could salvage some wood with a hammer.", "Com um martelo, dá pra recuperar madeira." },
    move_home = { "Set new home", "Estabelecer novo lar" },
    move_spirit_housed = { "My Catcoon's spirit already has a home. I'll check its hollow stump.", "A alma do meu Catcoon já tem um lar. Vou examinar o tronco dele." },
    move_near = { "I need my tame Catcoon nearby.", "Preciso do meu Catcoon domesticado por perto." },
    move_wait = { "Let's try when things calm down.", "Vamos tentar quando tudo se acalmar." },
    move_invalid = { "I need my own kit on solid ground.", "Preciso do meu próprio kit em terra firme." },
    move_occupied = { "Let's wait for the visitors to leave.", "Vamos esperar as visitas saírem." },
    move_full = { "We need more room in the old stump.", "Precisamos liberar espaço no tronco antigo." },
    move_done = { "Welcome home, little one!", "Bem-vindo ao novo lar, pequenino!" },
    home_label = { "Catcoon's Home", "Casa do Catcoon" },
    home_label_named = { "%s's Home", "Casa de %s" },
    bond_pet = { "Pet Catcoon", "Acariciar Catcoon" },
    bond_wake = { "Wake up", "Acordar" },
    bond_status = { "Trust %d/100. Today +%d/20.", "Confiança %d/100. Hoje +%d/20." },
    bond_shy = { "Still a little shy around me.", "Ainda tem receio de mim." },
    bond_unavailable = { "I can only bond with one Catcoon on the surface.", "Só posso criar um vínculo com um Catcoon na superfície." },
    bond_tamed = { "You picked me? I was hoping you would.", "Você me escolheu? Eu tava torcendo por isso." },
    bond_hungry = { "Was that your tummy or mine?", "Foi a sua barriga que roncou ou a minha?" },
    bond_hello = { "How are you, little kitty~", "Como está você, gatinho~" },
    bond_sleep = { "Aww, you're so cute when you're asleep. Chasing a ball in your dreams?", "Ai, que fofo dormindo. Tá correndo atrás da bolinha no sonho?" },
    bond_resentful = { "I'll sit over here. Take your time.", "Vou sentar aqui do lado. Vem quando quiser." },
    bond_wary = { "Here, sniff my paw first.", "Pode cheirar minha patinha primeiro." },
    bond_comfortable = { "Oh, so that's your scratching stump!", "Ah, então é aí que você afia as unhas!" },
    bond_attached = { "Two tails, one trail. Shall we?", "Duas caudas, uma trilha. Vamos?" },
    bond_loyal = { "I know that little step anywhere.", "Eu reconheço esse passinho de longe." },
    bond_spiritual = { "I'd know your purr on the other side, too.", "Até do outro lado eu reconheço seu ronronar." },
    bond_fish = { "I saved you the best bit. Don't tell my tummy.", "Guardei o melhor pedaço pra você. Não conta pra minha barriga." },
    bond_meat = { "Easy, little teeth! My fingers are still there.", "Calma, dentinho! Meus dedos ainda estão aí." },
    bond_fetch = { "That fast? Have you been practising in your sleep?", "Já voltou? Tá treinando até dormindo?" },
    bond_fetch_again = { "All right, one more throw. Last one, I promise.", "Tá bom, mais uma. A última, eu juro." },
    bond_pet_soft = { "Right behind the ears, huh?", "Bem atrás da orelhinha, né?" },
    bond_pet_purr = { "Prrrr... Wait, which one of us was that?", "Prrrr... Pera, qual de nós dois fez isso?" },
    bond_pet_shy = { "Just a little scratch. There you go.", "Só um cafuné de leve. Prontinho." },
    bond_company = { "I like having your little footsteps next to mine.", "Gosto de ouvir seus passinhos junto dos meus." },
    bond_gift = { "A little treasure just for you.", "Um tesourinho só pra você." },
    bond_sorry = { "Oh, whiskers! I'm sorry, little one.", "Ai, miau Deus! Desculpa, pequenino." },
    collar_item = { "Bond Collar", "Coleira do Vínculo" },
    collar_recipe = { "Make your tame Catcoon a collar.", "Faça uma coleira para seu Catcoon domesticado." },
    collar_inspect = { "A sturdy collar with a tiny charm.", "Uma coleira resistente com um pequeno pingente." },
    collar_inspect_yuna = { "So my little buddy never gets lost, nya.", "Assim meu amiguinho nunca se perde, nya." },
    collar_fit = { "Fit collar", "Colocar coleira" },
    collar_need_trust = { "It doesn't trust me enough for a collar yet (%d/100).", "Ele ainda não confia o suficiente em mim para usar coleira (%d/100)." },
    collar_other_owner = { "That Catcoon already belongs to someone else.", "Esse Catcoon já pertence a outra pessoa." },
    collar_menu = { "Catcoon companion", "Companheiro Catcoon" },
    collar_status = { "Trust %d/100", "Confiança %d/100" },
    collar_level = { "Level %d  •  XP %d/%d  •  HP %d/%d", "Nível %d  •  XP %d/%d  •  Vida %d/%d" },
    collar_max_level = { "Level %d (max)  •  HP %d/%d", "Nível %d (máx.)  •  Vida %d/%d" },
    collar_level_compact = { "Level %d (XP %d/%d)  •  Lives %d", "Nível %d (XP %d/%d)  •  Vidas %d" },
    collar_max_level_compact = { "Level %d (max)  •  Lives %d", "Nível %d (máx.)  •  Vidas %d" },
    collar_short_playful = { "Playful", "Brincalhão" },
    collar_short_hunter = { "Hunter", "Caçador" },
    collar_short_affectionate = { "Affectionate", "Carinhoso" },
    collar_short_collector = { "Collector", "Colecionador" },
    collar_short_none = { "Forming personality", "Personalidade em formação" },
    collar_progress = { "Trust today +%d/20  •  Spirit lives %d", "Confiança hoje +%d/20  •  Vidas espirituais %d" },
    collar_playful = { "Playful • Fetch restores a little sanity", "Brincalhão • Buscar a bolinha recupera um pouco de sanidade" },
    collar_hunter = { "Hunter • Deals more damage to small prey", "Caçador • Causa mais dano a presas pequenas" },
    collar_affectionate = { "Affectionate • Naps restore nearby Yuna's sanity", "Carinhoso • Cochilos recuperam a sanidade da Yuna por perto" },
    collar_collector = { "Collector • Finds a wider variety of gifts", "Colecionador • Traz presentes mais variados" },
    collar_none = { "Personality still developing", "Personalidade em formação" },
    collar_name = { "Save name", "Salvar nome" },
    collar_name_hint = { "Choose a name", "Escolha um nome" },
    collar_free = { "Free", "Livre" },
    collar_resentful = { "Resentful", "Ressentido" },
    collar_wary = { "Wary", "Desconfiado" },
    collar_comfortable = { "Comfortable", "Confortável" },
    collar_attached = { "Attached", "Apegado" },
    collar_loyal = { "Loyal", "Leal" },
    collar_spiritual = { "Spirit bond", "Vínculo espiritual" },
    collar_name_retry = { "Name unchanged. Open my companion's menu again.", "O nome não mudou. Abra o menu do companheiro de novo." },
    collar_name_invalid = { "Choose up to 32 characters.", "Escolha até 32 caracteres." },
    collar_name_done = { "That name suits those whiskers!", "Esse nome combina com seus bigodes!" },
    collar_name_clear = { "Little one it is, for now.", "Por enquanto vou te chamar de pequenino." },
    collar_follow = { "Follow", "Seguir" },
    collar_retreat = { "Retreat", "Recuar" },
    collar_call_say = { "Come here, %s!", "Vem cá, %s!" },
    collar_retreat_blocked = { "%s is waiting for a way back on land.", "%s está esperando um caminho de volta por terra." },
    collar_follow_blocked = { "I can't find a way for %s to reach me.", "Não achei um caminho para %s chegar até mim." },
    collar_call_trust = { "%s doesn't trust me enough to answer my call.", "%s não confia o suficiente em mim para atender ao chamado." },
    collar_retreat_say = { "Get out of here, %s!", "Sai daqui, %s!" },
    collar_free_say = { "Go roam free, %s!", "Vai passear livre, %s!" },
    collar_call_blocked = { "The stump won't open right now.", "O tronco não abre agora." },
    collar_catcoon = { "Catcoon", "Catcoon" },
    collar_stay = { "Stay", "Ficar" },
    collar_home = { "Go home", "Voltar para casa" },
    collar_hunt = { "Hunt", "Caçar" },
    collar_peace = { "Peaceful", "Pacífico" },
    collar_support = { "Support", "Suporte" },
    collar_close = { "Close", "Fechar" },
    collar_nohome = { "We need a safe stump first.", "Primeiro precisamos de um tronco seguro." },
    collar_hungry = { "Hungry • Meat or fish restores contentment.", "Com fome • Carne ou peixe recupera a satisfação." },
    guide_item = { "How to Tame a Catcoon", "Como Domar um Catcoon" },
    guide_recipe = { "A field guide to befriending and raising a Catcoon companion.", "Um guia de campo para fazer amizade e criar um Catcoon." },
    guide_inspect = { "Notes on befriending, training, and caring for a Catcoon.", "Anotações sobre como fazer amizade, treinar e cuidar de um Catcoon." },
    guide_inspect_yuna = { "Everything I learned about winning a Catcoon's trust, nya.", "Tudo que aprendi sobre conquistar a confiança de um Catcoon, nya." },
    guide_read = { "Read", "Ler" },
    guide_prev = { "< Previous", "< Anterior" },
    guide_next = { "Next >", "Próxima >" },
    guide_page_fmt = { "Page %d / %d", "Página %d / %d" },
    guide_p1_title = { "1. Befriending & Taming", "1. Amizade e Domesticação" },
    guide_p1_body = {
        "• Craft a Straw Ball (3 Cut Grass), equip it, and right-click the ground to throw.\n"
        .. "• Three returns befriend a wild Catcoon for 2–4 min and earn Trust.\n"
        .. "• Earn up to +20 Trust/day by playing fetch, offering meat or fish, giving small gifts (petals, cones, acorns, rocks — consumed directly, +1 Trust up to 3×/day), spending time together, and petting (Left-Click when available).\n"
        .. "• Trusted Catcoons won't attack on left-click (use Ctrl + Click to attack).\n"
        .. "• If an untamed Catcoon dies with its stump intact, it loses only 10 Trust and keeps the rest for the next resident.\n"
        .. "• At 100/100 Trust, Yuna tames one Catcoon companion.",
        "• Crie uma Bolinha de Palha (3 Capim Cortado), equipe e clique com o botão direito no chão para lançar.\n"
        .. "• Três retornos deixam o Catcoon selvagem amigável por 2–4 min e dão Confiança.\n"
        .. "• Ganhe até +20 Confiança/dia brincando de buscar, oferecendo carne ou peixe, dando presentinhos (pétalas, pinhas, bolotas, pedras — consumidos direto, +1 Confiança até 3×/dia), ficando por perto e fazendo carinho (clique esquerdo quando disponível).\n"
        .. "• Catcoons que confiam em você não sofrem ataque no clique esquerdo (use Ctrl + clique para atacar).\n"
        .. "• Se um Catcoon selvagem morrer com o tronco intacto, ele perde só 10 de Confiança para o próximo morador.\n"
        .. "• Com 100/100 de Confiança, Yuna domestica um único companheiro Catcoon.",
    },
    guide_p2_title = { "2. Bond Collar, Orders & HUD", "2. Coleira, Ordens e HUD" },
    guide_p2_body = {
        "• Bond Collar (2 Rope, 1 Gold Nugget, 2 Petals): right-click your tamed Catcoon to fit it.\n"
        .. "• Left-click pets it (or wakes it while sleeping). Right-click opens the compact collar menu:\n"
        .. "  – Follow / Stay: follows Yuna (and enters its stump) or guards a spot.\n"
        .. "  – Free / Go home: roams near home or returns to rest (injured rests to full HP).\n"
        .. "• Combat stances cycle: Peaceful -> Support -> Hunt -> Peaceful.\n"
        .. "  – Peaceful: never retaliates and flees attacks.\n"
        .. "  – Support: defends itself and helps Yuna, without hunting small prey.\n"
        .. "  – Hunt: self-defends, hunts small prey, and helps Yuna.\n"
        .. "• Surface HUD: live HP badge and quick Follow / Free / Retreat buttons (hold right-click to drag HUD icons; double right-click resets).",
        "• Coleira do Vínculo (2 Cordas, 1 Pepita de Ouro, 2 Pétalas): clique direito no Catcoon domesticado para colocar.\n"
        .. "• Clique esquerdo faz carinho (ou acorda se estiver dormindo). Clique direito abre o painel compacto:\n"
        .. "  – Seguir / Ficar: acompanha a Yuna (e entra no próprio tronco) ou guarda um ponto.\n"
        .. "  – Livre / Voltar para casa: passeia perto da casa ou descansa (ferido cura até 100%).\n"
        .. "• Posturas de combate: Pacífico -> Suporte -> Caçar -> Pacífico.\n"
        .. "  – Pacífico: nunca revida e foge de ataques.\n"
        .. "  – Suporte: se defende e ajuda a Yuna, sem caçar presas pequenas.\n"
        .. "  – Caçar: se defende, caça presas pequenas e ajuda a Yuna.\n"
        .. "• HUD na superfície: vida em tempo real e botões Seguir / Livre / Recuar (segure botão direito para arrastar ícones; duplo clique direito reseta).",
    },
    guide_p3_title = { "3. Personalities (6–20 pts)", "3. Personalidades (6–20 pts)" },
    guide_p3_body = {
        "Daily habits shape one active personality (minimum 6 pts to form, capped at 20 pts; categories above 6 lose 1 pt per missed day):\n\n"
        .. "• Playful (fetch, up to 2/day): eligible returns restore +5 Sanity.\n"
        .. "• Hunter (small prey kills, 1/day): +20% damage to small prey.\n"
        .. "• Affectionate (petting & company, 1/day): naps gently restore up to +8 Sanity/min to nearby Yuna (walking close won't wake it).\n"
        .. "• Collector (petals, cones, acorns, rocks, 1/day): 20% chance for extra variety in hairball gifts.\n\n"
        .. "Trust (0–100): 100 cuts possession mana by 25%; > 80 enables auto-rescue; > 60 answers Follow calls; < 40 hisses when petted; < 20 stops gifts. Drops on death (-10), > 4 unfed days (-2/day), or PvP hits (-15).",
        "Seus hábitos diários definem uma personalidade ativa (mínimo de 6 pts, teto de 20 pts; categorias acima de 6 perdem 1 pt por dia sem prática):\n\n"
        .. "• Brincalhão (buscar bolinha, até 2/dia): retornos recuperam +5 Sanidade.\n"
        .. "• Caçador (presas pequenas, 1/dia): +20% de dano contra presas pequenas.\n"
        .. "• Carinhoso (carinho e companhia, 1/dia): cochilos recuperam até +8 Sanidade/min para a Yuna por perto (chegar perto não acorda).\n"
        .. "• Colecionador (pétalas, pinhas, bolotas, pedras, 1/dia): 20% de chance de variedade extra nos presentes.\n\n"
        .. "Confiança (0–100): 100 reduz o custo de mana ao possuir em 25%; > 80 ativa o resgate automático; > 60 atende ao chamado Seguir; < 40 chia ao receber carinho; < 20 para de dar presentes. Cai ao morrer (-10), após 4 dias sem comer (-2/dia) ou ao apanhar em PvP (-15).",
    },
    guide_p4_title = { "4. Combat, Levels, Bosses & Rescue", "4. Combate, Nível, Chefes e Resgate" },
    guide_p4_body = {
        "• Levels 1–20: grows from 200 to 455 HP, 25 to 44 damage, 1.1x–1.5x combat speed, and faster attacks.\n"
        .. "• XP scales with Max HP (bonus for bosses): 100% joining the fight, or 50% from Yuna's solo kills (even in Caves, delivered on the surface).\n"
        .. "• Safety: ignores player Bee Box bees and is immune to player damage with PvP off (including possessed).\n"
        .. "• Retreat & stances: flees at 2x speed without hiss stun or stump-entry interrupt. Arriving home switches to Free + Hunt (15 s shelter at full HP). Calling from Peaceful switches to Support.\n"
        .. "• Cautious boss finish: in Hunt/Support, helps finish weak bosses (<= 250 HP) if it can survive a hit safely (or deal the lethal blow).\n"
        .. "• Chase rescue (Trust > 80): runs from base or a healthy stump against hostiles chasing Yuna; steps in even if Yuna is low HP when it can win solo.",
        "• Níveis 1–20: evolui de 200 a 455 HP, 25 a 44 de dano, 1,1x–1,5x de velocidade e ataques mais rápidos.\n"
        .. "• XP escala com a vida máxima (bônus para chefes): 100% na luta ou 50% em abates solo da Yuna (até nas Cavernas, entregue na superfície).\n"
        .. "• Segurança: ignora abelhas de Bee Box domésticas e é imune a dano de jogadores com PvP desligado (inclusive possuído).\n"
        .. "• Recuo e posturas: foge a 2x sem travar nem interromper a entrada no tronco. Ao chegar em casa muda para Livre + Caçar (abrigo de 15 s com vida cheia). Chamar em Pacífico muda para Suporte.\n"
        .. "• Finalização cautelosa: em Caçar/Suporte, ajuda em chefes fracos (<= 250 HP) se aguentar um golpe cheio com folga (ou der o golpe final).\n"
        .. "• Resgate (Confiança > 80): corre de perto ou sai de um tronco saudável contra hostis perseguindo a Yuna; ajuda mesmo com ela em vida baixa se puder vencer sozinho.",
    },
    guide_p5_title = { "5. Home, Healing & Spirit Lives", "5. Casa, Cura e Vidas Espirituais" },
    guide_p5_body = {
        "• Home & relocation: build a Catcoon Moving Kit (4 Boards, 2 Rope, 6 Cut Grass, 1 Honey) on solid ground to move your companion's hollow stump. Reserved stumps show a floating home label.\n"
        .. "• Healing: meat or fish restores 20 HP. Napping or resting inside its stump restores 100% HP over 1 game day at any level.\n"
        .. "• Spirit lives: dying costs 1 level (never below 10 once reached) and 10 Trust. While stump lives remain, your Catcoon returns after 1 world day at full HP for its new level.\n"
        .. "• Soul Fragment: wild Catcoons have a 20% chance to drop one when Yuna helps kill them (last 20 s). Right-click an exhausted stump with it to restore 1 life.\n"
        .. "• Full Ritual: when out of lives, right-click the exhausted stump (40 mana, 2 Nightmare Fuel, 1 Purple Gem) to restore all 9 lives and start the 1-day return.",
        "• Casa e mudança: construa um Kit de Mudança do Catcoon (4 Tábuas, 2 Cordas, 6 Capim Cortado, 1 Mel) em terra firme para mover o tronco oco. Troncos reservados exibem o nome do lar.\n"
        .. "• Cura: carne ou peixe cura 20 HP. Cochilar ou descansar no tronco recupera 100% da vida em 1 dia de jogo em qualquer nível.\n"
        .. "• Vidas espirituais: morrer custa 1 nível (não cai abaixo do 10 após atingi-lo) e 10 de Confiança. Enquanto houver vidas no tronco, o Catcoon retorna após 1 dia com vida cheia para o novo nível.\n"
        .. "• Fragmento de Alma: Catcoons selvagens têm 20% de chance de derrubar um quando Yuna ajuda a matar (últimos 20 s). Clique direito no tronco esgotado com ele para restaurar 1 vida.\n"
        .. "• Ritual completo: sem vidas, clique direito no tronco esgotado (40 mana, 2 Combustível do Pesadelo, 1 Gema Roxa) para restaurar as 9 vidas e iniciar o retorno de 1 dia.",
    },
    fetch_friend = { "We're friends now!", "Agora somos amigos!" },
    strawball_inspect = { "A little ball of woven grass.", "Uma bolinha de capim trançado." },
    strawball_yuna = { "Ready for another throw?", "Vamos brincar mais uma vez?" },
    throw_strawball = { "Throw ball", "Jogar bolinha" },
    bell = { "Spirit Bell", "Guizo Espiritual" },
    recipe = { "An empty bell. Only Yuna can charge it with her spirit.", "Um guizo vazio que só Yuna consegue carregar com seu espírito." },
    bell_inspect = { "A little bronze bell.", "Um pequeno guizo de bronze." },
    bell_yuna = { "When it's charged, I can hear it from the other side.", "Quando está carregado, consigo ouvi-lo até do outro lado." },
    need_bell = { "I need my Spirit Bell equipped.", "Preciso estar com o Guizo Espiritual equipado." },
    full_bell = { "My bell is already charged.", "O guizo já está carregado." },
    need_mana = { "I need 50 mana to charge my bell.", "Preciso de 50 de mana para o guizo." },
    need_fuel = { "I need one Nightmare Fuel.", "Preciso de 1 Combustível do Pesadelo." },
    charging = { "Charging my bell...", "Carregando o guizo..." },
    charged = { "My Spirit Bell is charged!", "Guizo espiritual carregado!" },
    emergency_in = { "Emergency revival in ", "Emergência em " },
    exhausted = { "I'm back! I'll be exhausted for 5 minutes.", "Retorno de emergência! Estou exausta por 5 minutos." },
    revived = { "My bell brought me back!", "O guizo me trouxe de volta!" },
    need_stamina = { "I need more stamina to go feral!", "Sem estamina suficiente para o modo selvagem!" },
    hood_on = { "Kitty hood up! :3", "Capuz de gatinho colocado! :3" },
    hood_off = { "I can feel the breeze on my ears~", "Orelhinhas livres ao vento~" },
    out_mana = { "Out of spirit mana...", "Sem mana espiritual..." },
    out_stamina = { "I'm out of breath... I need a rest!", "Sem fôlego... preciso recuperar estamina!" },
    ate_fish = { "Nya~! Delicious fish! :3", "Nya~! Peixinho delicioso! :3" },
    melee_miss = { "Miss!", "Errou!" },
    need_spirit = { "I need at least 5 mana!", "Preciso de pelo menos 5 de mana!" },
    shock = { "Ouch! I felt that all the way back in my body!", "Ai! O choque espiritual feriu meu corpo!" },
    no_target = { "No target in range!", "Nenhum alvo ao alcance!" },
    need_blink = { "Not enough mana to blink!", "Sem mana para usar blink!" },
    exhaustion = { "Exhaustion\n", "Exaustão\n" },
    spirit_title = { "Yuna's Spirit", "Espírito da Yuna" },
    ghost_mana = { "Yuna's Ghost  •  Mana ", "Fantasma da Yuna  •  Mana " },
    ghost_possess = { "Right-click an animal to approach and possess it", "Botão direito: seguir e possuir o animal" },
    ghost_bell = { "Right-click your bones to revive with 1 HP  •  ", "Botão direito nos seus ossos para voltar com 1 HP  •  " },
    ghost_ready = { "  •  Emergency revival ready", "  •  Emergência disponível" },
    ghost_penalty = { "Bones • 1 HP, 20 sanity, −90% health, −80% sanity, −70% hunger  •  ", "Ossos: 1 HP, 20 sanidade, −90% vida, −80% sanidade, −70% fome  •  " },
    ghost_wait = { "  •  Emergency revival in ", "  •  Emergência em " },
    far = { "Get closer to your body!", "Volte para perto do corpo!" },
    bones = { "Your remains", "Seus restos mortais" },
    wait = { "Emergency revival in ", "Retorno de emergência em " },
    closer = { "Move closer to revive", "Aproxime-se para retornar" },
    revive = { "Right-click to use your bell and revive with 1 HP", "Botão direito: usar guizo e voltar com 1 HP" },
    emergency = { "Right-click for emergency revival (1 HP, 20 sanity, −90% health, −80% sanity, −70% hunger)", "Botão direito: emergência (1 HP, 20 sanidade, −90% vida, −80% sanidade, −70% fome)" },
    rmb_follow = { "Right-click to approach and possess", "Botão direito: Seguir e possuir" },
    return_body = { "Click to return to your body", "Clique: Voltar ao corpo" },
    click_follow = { "Click to approach and possess", "Clique: Seguir e possuir" },
    lock_hint = { "Left-click to lock on  •  WASD to cancel", "Botão Esquerdo: Fixar alvo de ataque  •  WASD: Cancelar" },
    float_hint = { "WASD to float  •  Click an animal or press Space for the nearest  •  Click your body or press %s to return", "WASD para flutuar  •  Clique no animal ou Espaço para o mais próximo  •  Clique no corpo ou %s para voltar" },
    release_hint = { "Right-click to release  •  %s to return", "Botão direito para soltar  •  %s para voltar" },
    rmb_combat = { "Right-click to possess (combat)", "Botão Direito: Possuir (Combate)" },
    rmb_passive = { "Right-click to possess (passive)", "Botão Direito: Possuir (Pacífico)" },
    click_combat = { "Click to possess (combat)", "Clique: Possuir (Combate)" },
    click_passive = { "Click to possess (passive)", "Clique: Possuir (Pacífico)" },
    space = { "Space", "Espaço" },
    space_f = { "Space/F", "Espaço/F" },
    inspect_catcoon = { "A little cousin! Race you on all fours? :3", "Um primo gatinho! Vamos correr de 4 patas juntos? :3" },
    inspect_fish = { "Nyaaa! Fresh fish! My favorite! :3", "Nyaaa! Peixinho fresco!! Meu favorito! :3" },
    inspect_fish_cooked = { "Grilled fish smells so good! Nya~", "Cheirinho maravilhoso de peixe assado! Nya~!" },
    inspect_hound = { "Hsss! Back off, you big mutt!", "Hsss! Sai pra lá, cachorrão feio!" },
    inspect_monstermeat = { "Smells odd... but this kitty can stomach it! Nya~", "Cheira estranho, mas meu estômago felino aguenta! Nya~" },
    inspect_describe_generic = { "Nya~ What's this? :3", "Nya~ O que é isso? :3" },
}

local actions = {
    generic = { "Special", "Especial" },
    move = { "Move", "Mover" },
    sprint = { "Sprint", "Correr" },
    attack = { "Attack", "Atacar" },
    target = { "Lock on", "Fixar alvo" },
    blink = { "Blink", "Blink" },
    release = { "Release", "Soltar" },
    ["return"] = { "Return", "Voltar" },
    takeoff = { "Take off", "Decolar" },
    land = { "Land", "Pousar" },
    dig = { "Dig", "Cavar" },
    emerge = { "Emerge", "Emergir" },
    shell = { "Shell", "Casco" },
    unhide = { "Come out", "Sair" },
    lure = { "Lure", "Isca" },
    leap = { "Leap", "Salto" },
    pounce = { "Pounce", "Bote" },
    hairball = { "Hairball", "Bola de pelo" },
    spit = { "Spit", "Cuspe" },
    acid = { "Acid", "Ácido" },
    spikes = { "Spikes", "Espinhos" },
    heal = { "Heal", "Cura" },
    ink = { "Ink", "Tinta" },
    dart = { "Dart", "Dardo" },
    charge = { "Charge", "Investida" },
    spin = { "Spin", "Giro" },
    flame = { "Flame", "Chamas" },
    slam = { "Slam", "Impacto" },
    throw = { "Throw", "Arremesso" },
    combo = { "Combo", "Combo" },
    spores = { "Spores", "Esporos" },
    jaws = { "Leap", "Salto" },
    bite = { "Bite", "Mordida" },
    howl = { "Howl", "Uivo" },
    wind = { "Gust", "Sopro" },
    roll = { "Roll", "Rolar" },
    summon = { "Summon", "Invocar" },
    dive = { "Dive", "Mergulhar" },
    bellow = { "Bellow", "Berrar" },
    taunt = { "Taunt", "Provocar" },
}

local L = { actions = {} }

function L.SetLanguage(language)
    local column = language == "pt_BR" and 2 or 1
    L.language = column == 2 and "pt_BR" or "en"
    for id, row in pairs(messages) do L[id] = row[column] or row[1] end
    for id, row in pairs(actions) do L.actions[id] = row[column] or row[1] end
end

L.SetLanguage("en")
return L
