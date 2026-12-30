-- Each row contains English first, then Brazilian Portuguese, then Simplified Chinese.
local messages = {
    title = { "Yuna - The Nekomimi", "Yuna - Gata Espiritual", "Yuna - 猫娘" },
    about = {
        "I can slip out of my body to possess animals or run on all fours to see in the dark. Going feral makes me faster and stronger, but hits hurt more and I tire quickly. I recover by meditating and dodge with Blink. My hood keeps the rain off. I start with a charged Spirit Bell and can use it to revive at my own remains. I already know how to craft fishing rods from the start. I earn a Catcoon's trust by playing fetch and looking after it. Once we bond, I can give it a collar and help its spirit find its way home.",
        "Posso sair do meu corpo para possuir animais ou correr de quatro e enxergar no escuro. No modo selvagem, fico mais rápida e forte, mas os golpes doem mais e me canso depressa. Recupero as forças meditando e esquivo com o Blink. Meu capuz me protege da chuva. Começo com o Guizo Espiritual carregado e posso usá-lo para reviver nos meus próprios ossos. Já sei fabricar varas de pesca desde o início. Ganho a confiança do Catcoon brincando de buscar e cuidando dele. Quando viramos companheiros, posso dar uma coleira a ele e ajudar seu espírito a encontrar o caminho de casa.",
        "我可以灵魂出窍附身动物，也能切换野性姿态四足奔跑并在黑暗中视物。野性姿态下我更快更强，但受伤更痛且体力消耗得快。我靠冥想恢复状态，并用灵闪躲避攻击。我的兜帽可以遮雨。我开局自带一枚已充能的灵铃，可在自己的遗骸旁借此复活，而且一开始就会制作钓竿。通过陪浣猫玩捡球游戏和悉心照料，我能赢得它的信任；建立羁绊后，我可以给它戴上项圈，并指引它的灵魂找到回家的路。",
    },
    trait_spirit = { "*Possesses animals as a spirit", "*Projeta e possui animais", "*灵魂出窍并附身动物" },
    trait_catcoon = { "*Bonds with one Catcoon", "*Domestica um Catcoon", "*可与一只浣猫建立羁绊" },
    trait_feral = { "*Sees in the dark on all fours", "*De quatro, vê no escuro", "*野性姿态可在黑暗中视物" },
    selection_resources = { "Mana %d  •  Stamina %d", "Mana %d  •  Estamina %d", "魔力 %d  •  体力 %d" },
    trait_bell = { "*Starts with her Spirit Bell", "*Começa com Guizo Espiritual", "*开局自带灵铃" },
    trait_diet = { "*Fish restore her sanity", "*Peixe recupera sanidade", "*吃鱼可恢复理智" },
    trait_accuracy = { "*Misses 15% of melee hits", "*Erra 15% dos golpes de perto", "*近战攻击有15%几率落空" },
    quote = { "\"Meow! Bet I can beat you there!\"", "\"Miau! Aposto que chego primeiro!\"", "\"喵！我打赌，肯定是我先到！\"" },
    survival = { "Moderate", "Moderada", "中等" },
    den_enter = { "Enter", "Entrar", "进入" },
    stump_enter = { "Enter stump", "Entrar no tronco", "进入树桩" },
    den_leave = { "Climb out", "Voltar à superfície", "爬出地面" },
    den_open_guests = { "Open for guests", "Abrir para visitantes", "允许访客进入" },
    den_exit = { "Burrow exit", "Saída da toca", "洞穴出口" },
    den_inspect = { "I can smell fresh air up this tunnel.", "Sinto cheiro de ar fresco vindo desse túnel.", "顺着这条通道能闻到外面的新鲜空气。" },
    den_blocked = { "The tunnel is blocked.", "O túnel está bloqueado.", "通道被堵住了。" },
    strawball = { "Straw Ball", "Bolinha de Palha", "草球" },
    strawball_recipe = { "Play fetch with a Catcoon.", "Jogue para um Catcoon buscar.", "陪浣猫玩捡球游戏。" },
    fetch_trust = { "You brought it back! Another throw?", "Você trouxe de volta! Quer mais uma?", "你叼回来啦！还要再扔一次吗？" },
    fragment_name = { "Soul Fragment", "Fragmento de Alma", "灵魂碎片" },
    fragment_inspect = { "A life left behind by a wild Catcoon.", "Uma vida deixada por um Catcoon selvagem.", "野生浣猫遗留下的一缕生命。" },
    fragment_apply = { "Offer Soul Fragment", "Oferecer Fragmento de Alma", "献上灵魂碎片" },
    fragment_return = { "One life restored. Rest here for a day, little one.", "Uma vida recuperada. Descanse aqui por um dia, pequenino.", "恢复了一条生命。小家伙，先在这里休息一天吧。" },
    spirit_rite = { "Call back Catcoon", "Fazer ritual do Catcoon", "召回浣猫" },
    spirit_lives = { "Spiritual lives remaining: %d.", "Vidas espirituais restantes: %d.", "剩余命数：%d。" },
    spirit_resting = { "Its spirit is resting here for a day.", "O espírito dele descansa aqui por um dia.", "它的灵魂要在这里休息一天。" },
    spirit_exhausted = { "Its spirit needs a ritual to return.", "O espírito dele precisa de um ritual para voltar.", "它的灵魂需要仪式才能归来。" },
    spirit_need = { "I need 40 mana, 2 Nightmare Fuel and a Purple Gem.", "Preciso de 40 de mana, 2 Combustíveis do Pesadelo e 1 Gema Roxa.", "我需要40点魔力、2个噩梦燃料和1颗紫宝石。" },
    spirit_started = { "Nine lives restored. Rest here for a day, little one.", "Nove vidas recuperadas. Descanse aqui por um dia, pequenino.", "九条命都恢复了。小家伙，先在这里休息一天吧。" },
    spirit_on_its_way = { "Its spirit is still finding its way here.", "O espírito dele ainda está a caminho.", "它的灵魂还在赶来的路上。" },
    spirit_rehoused = { "Your spirit has a home again. I'll wait for you.", "Seu espírito agora tem um lar. Vou esperar por você.", "你的灵魂又有家了，我会在这里等你。" },
    move_kit = { "Catcoon Moving Kit", "Kit de Mudança do Catcoon", "浣猫搬家工具包" },
    move_recipe = { "Set up a new home for your tame Catcoon.", "Prepare um lar para o seu Catcoon domesticado.", "为驯服的浣猫布置一个新家。" },
    move_inspect = { "An empty stump, ready for its resident.", "Um tronco vazio, pronto para receber seu morador.", "一个空树桩，正等着它的新主人。" },
    move_old = { "Abandoned Stump", "Tronco Abandonado", "废弃树桩" },
    move_abandoned = { "I could salvage some wood with a hammer.", "Com um martelo, dá pra recuperar madeira.", "用锤子应该能拆出些木头。" },
    move_home = { "Set new home", "Estabelecer novo lar", "设为新家" },
    move_spirit_housed = { "My Catcoon's spirit already has a home. I'll check its hollow stump.", "A alma do meu Catcoon já tem um lar. Vou examinar o tronco dele.", "我家浣猫的灵魂已经有家了，去看看它的空心树桩吧。" },
    move_near = { "I need my tame Catcoon nearby.", "Preciso do meu Catcoon domesticado por perto.", "我的浣猫得在附近才行。" },
    move_wait = { "Let's try when things calm down.", "Vamos tentar quando tudo se acalmar.", "等周围安静下来再试吧。" },
    move_invalid = { "I need my own kit on solid ground.", "Preciso do meu próprio kit em terra firme.", "需要把我自己的搬家工具包放在陆地上。" },
    move_occupied = { "Let's wait for the visitors to leave.", "Vamos esperar as visitas saírem.", "等里面的访客都出来再说吧。" },
    move_full = { "We need more room in the old stump.", "Precisamos liberar espaço no tronco antigo.", "旧树桩里需要腾出更多空间。" },
    move_done = { "Welcome home, little one!", "Bem-vindo ao novo lar, pequenino!", "欢迎回家，小家伙！" },
    home_label = { "Catcoon's Home", "Casa do Catcoon", "浣猫的家" },
    home_label_named = { "%s's Home", "Casa de %s", "%s的家" },
    bond_pet = { "Pet Catcoon", "Acariciar Catcoon", "抚摸浣猫" },
    bond_wake = { "Wake up", "Acordar", "叫醒" },
    bond_status = { "Trust %d/100. Today +%d/20.", "Confiança %d/100. Hoje +%d/20.", "信任度 %d/100。今日 +%d/20。" },
    bond_shy = { "Still a little shy around me.", "Ainda tem receio de mim.", "它对我还有点害羞呢。" },
    bond_unavailable = { "I can only bond with one Catcoon on the surface.", "Só posso criar um vínculo com um Catcoon na superfície.", "在地表我只能和一只浣猫建立羁绊。" },
    bond_tamed = { "You picked me? I was hoping you would.", "Você me escolheu? Eu tava torcendo por isso.", "你选了我吗？我一直盼着这一刻呢。" },
    bond_hungry = { "Was that your tummy or mine?", "Foi a sua barriga que roncou ou a minha?", "刚才咕噜叫的是你的肚子，还是我的？" },
    bond_hello = { "How are you, little kitty~", "Como está você, gatinho~", "今天过得怎么样呀，小猫咪~" },
    bond_sleep = { "Aww, you're so cute when you're asleep. Chasing a ball in your dreams?", "Ai, que fofo dormindo. Tá correndo atrás da bolinha no sonho?", "啊呀，睡着的样子好可爱。是在梦里追球吗？" },
    bond_resentful = { "I'll sit over here. Take your time.", "Vou sentar aqui do lado. Vem quando quiser.", "我就坐在这边，你慢慢来。" },
    bond_wary = { "Here, sniff my paw first.", "Pode cheirar minha patinha primeiro.", "来，先闻闻我的小爪子吧。" },
    bond_comfortable = { "Oh, so that's your scratching stump!", "Ah, então é aí que você afia as unhas!", "哦，原来你平时都在这儿磨爪子呀！" },
    bond_attached = { "Two tails, one trail. Shall we?", "Duas caudas, uma trilha. Vamos?", "两条尾巴，一条小路，出发吧？" },
    bond_loyal = { "I know that little step anywhere.", "Eu reconheço esse passinho de longe.", "你这小碎步，我隔老远就能认出来。" },
    bond_spiritual = { "I'd know your purr on the other side, too.", "Até do outro lado eu reconheço seu ronronar.", "哪怕到了彼岸，我也认得出你的呼噜声。" },
    bond_fish = { "I saved you the best bit. Don't tell my tummy.", "Guardei o melhor pedaço pra você. Não conta pra minha barriga.", "我把最好吃的那块留给你了，别让我的肚子知道哦。" },
    bond_meat = { "Easy, little teeth! My fingers are still there.", "Calma, dentinho! Meus dedos ainda estão aí.", "慢点咬，小馋猫！别啃到我手指啦。" },
    bond_fetch = { "That fast? Have you been practising in your sleep?", "Já voltou? Tá treinando até dormindo?", "这么快就回来啦？你该不会连做梦都在练吧？" },
    bond_fetch_again = { "All right, one more throw. Last one, I promise.", "Tá bom, mais uma. A última, eu juro.", "好吧好吧，再扔一次。我保证这是最后一次。" },
    bond_pet_soft = { "Right behind the ears, huh?", "Bem atrás da orelhinha, né?", "最喜欢挠耳朵后面了吧？" },
    bond_pet_purr = { "Prrrr... Wait, which one of us was that?", "Prrrr... Pera, qual de nós dois fez isso?", "呼噜噜……等等，刚才那是谁发出的声音？" },
    bond_pet_shy = { "Just a little scratch. There you go.", "Só um cafuné de leve. Prontinho.", "轻轻挠一下下。好啦，乖哦。" },
    bond_company = { "I like having your little footsteps next to mine.", "Gosto de ouvir seus passinhos junto dos meus.", "真喜欢听见你的小脚步声跟在我身边。" },
    bond_gift = { "A little treasure just for you.", "Um tesourinho só pra você.", "送给你一个小宝贝。" },
    bond_sorry = { "Oh, whiskers! I'm sorry, little one.", "Ai, miau Deus! Desculpa, pequenino.", "哎呀喵！对不起，小家伙。" },
    collar_item = { "Bond Collar", "Coleira do Vínculo", "羁绊项圈" },
    hud_reset_done = { "Yuna HUD reset to the default layout.", "HUD da Yuna restaurado para o layout padrão.", "Yuna 的 HUD 已重置为默认布局。" },
    collar_recipe = { "Make your tame Catcoon a collar.", "Faça uma coleira para seu Catcoon domesticado.", "为驯服的浣猫制作一个项圈。" },
    collar_inspect = { "A sturdy collar with a tiny charm.", "Uma coleira resistente com um pequeno pingente.", "一个结实的项圈，挂着精致的小吊坠。" },
    collar_inspect_yuna = { "So my little buddy never gets lost, nya.", "Assim meu amiguinho nunca se perde, nya.", "这样我的小伙伴就不会走丢啦，喵~" },
    collar_fit = { "Fit collar", "Colocar coleira", "戴上项圈" },
    collar_need_trust = { "It doesn't trust me enough for a collar yet (%d/100).", "Ele ainda não confia o suficiente em mim para usar coleira (%d/100).", "它对我的信任度还不够，暂时戴不上项圈（%d/100）。" },
    collar_other_owner = { "That Catcoon already belongs to someone else.", "Esse Catcoon já pertence a outra pessoa.", "这只浣猫已经有主人了。" },
    collar_menu = { "Catcoon companion", "Companheiro Catcoon", "浣猫伙伴" },
    collar_status = { "Trust %d/100", "Confiança %d/100", "信任度 %d/100" },
    collar_level = { "Level %d  •  XP %d/%d  •  HP %d/%d", "Nível %d  •  XP %d/%d  •  Vida %d/%d", "等级 %d  •  经验 %d/%d  •  生命 %d/%d" },
    collar_max_level = { "Level %d (max)  •  HP %d/%d", "Nível %d (máx.)  •  Vida %d/%d", "等级 %d（满级）  •  生命 %d/%d" },
    collar_level_compact = { "Level %d (XP %d/%d)  •  Lives %d", "Nível %d (XP %d/%d)  •  Vidas %d", "等级 %d（经验 %d/%d）  •  剩余命数 %d" },
    collar_max_level_compact = { "Level %d (max)  •  Lives %d", "Nível %d (máx.)  •  Vidas %d", "等级 %d（满级）  •  剩余命数 %d" },
    collar_short_playful = { "Playful", "Brincalhão", "贪玩" },
    collar_short_hunter = { "Hunter", "Caçador", "猎手" },
    collar_short_affectionate = { "Affectionate", "Carinhoso", "粘人" },
    collar_short_collector = { "Collector", "Colecionador", "收集癖" },
    collar_short_none = { "Forming personality", "Personalidade em formação", "性格养成中" },
    collar_progress = { "Trust today +%d/20  •  Spirit lives %d", "Confiança hoje +%d/20  •  Vidas espirituais %d", "今日信任度 +%d/20  •  剩余命数 %d" },
    collar_playful = { "Playful • Fetch restores a little sanity", "Brincalhão • Buscar a bolinha recupera um pouco de sanidade", "贪玩 • 玩捡球游戏可恢复少量理智" },
    collar_hunter = { "Hunter • Deals more damage to small prey", "Caçador • Causa mais dano a presas pequenas", "猎手 • 对小型猎物造成更高伤害" },
    collar_affectionate = { "Affectionate • Naps restore nearby Yuna's sanity", "Carinhoso • Cochilos recuperam a sanidade da Yuna por perto", "粘人 • 打盹时可恢复附近 Yuna 的理智" },
    collar_collector = { "Collector • Finds a wider variety of gifts", "Colecionador • Traz presentes mais variados", "收集癖 • 吐出的礼物种类更丰富" },
    collar_none = { "Personality still developing", "Personalidade em formação", "性格仍在养成中" },
    collar_name = { "Save name", "Salvar nome", "保存名字" },
    collar_name_hint = { "Choose a name", "Escolha um nome", "输入名字" },
    collar_free = { "Free", "Livre", "自由" },
    collar_resentful = { "Resentful", "Ressentido", "怨恨" },
    collar_wary = { "Wary", "Desconfiado", "警惕" },
    collar_comfortable = { "Comfortable", "Confortável", "安心" },
    collar_attached = { "Attached", "Apegado", "依赖" },
    collar_loyal = { "Loyal", "Leal", "忠诚" },
    collar_spiritual = { "Spirit bond", "Vínculo espiritual", "灵魂羁绊" },
    collar_name_retry = { "Name unchanged. Open my companion's menu again.", "O nome não mudou. Abra o menu do companheiro de novo.", "名字未更改，请重新打开伙伴菜单。" },
    collar_name_invalid = { "Choose up to 32 characters.", "Escolha até 32 caracteres.", "名字最多支持32个字符。" },
    collar_name_done = { "That name suits those whiskers!", "Esse nome combina com seus bigodes!", "这名字配你的小胡子正合适！" },
    collar_name_clear = { "Little one it is, for now.", "Por enquanto vou te chamar de pequenino.", "那暂时就还是叫你小家伙吧。" },
    collar_follow = { "Follow", "Seguir", "跟随" },
    collar_retreat = { "Retreat", "Recuar", "撤退" },
    collar_call_say = { "Come here, %s!", "Vem cá, %s!", "%s，过来！" },
    collar_retreat_blocked = { "%s is waiting for a way back on land.", "%s está esperando um caminho de volta por terra.", "%s暂时找不到回家的陆路，正在等候。" },
    collar_follow_blocked = { "I can't find a way for %s to reach me.", "Não achei um caminho para %s chegar até mim.", "找不到能让%s来到我身边的路。" },
    collar_call_trust = { "%s doesn't trust me enough to answer my call.", "%s não confia o suficiente em mim para atender ao chamado.", "%s对我的信任度还不够，不愿回应呼唤。" },
    collar_retreat_say = { "Get out of here, %s!", "Sai daqui, %s!", "快离开这里，%s！" },
    collar_free_say = { "Go roam free, %s!", "Vai passear livre, %s!", "去自由玩耍吧，%s！" },
    collar_call_blocked = { "The stump won't open right now.", "O tronco não abre agora.", "树桩现在打不开。" },
    collar_catcoon = { "Catcoon", "Catcoon", "浣猫" },
    collar_stay = { "Stay", "Ficar", "停留" },
    collar_home = { "Go home", "Voltar para casa", "回家" },
    collar_hunt = { "Hunt", "Caçar", "狩猎" },
    collar_peace = { "Peaceful", "Pacífico", "和平" },
    collar_support = { "Support", "Suporte", "支援" },
    collar_close = { "Close", "Fechar", "关闭" },
    collar_nohome = { "We need a safe stump first.", "Primeiro precisamos de um tronco seguro.", "我们得先有一个安全的空心树桩。" },
    collar_hungry = { "Hungry • Meat or fish restores contentment.", "Com fome • Carne ou peixe recupera a satisfação.", "饥饿 • 喂食肉类或鱼类可恢复饱足感。" },
    guide_item = { "How to Tame a Catcoon", "Como Domar um Catcoon", "如何驯服浣猫" },
    guide_recipe = { "A field guide to befriending and raising a Catcoon companion.", "Um guia de campo para fazer amizade e criar um Catcoon.", "一本教你结交并培养浣猫伙伴的野外指南。" },
    guide_inspect = { "Notes on befriending, training, and caring for a Catcoon.", "Anotações sobre como fazer amizade, treinar e cuidar de um Catcoon.", "记录着如何与浣猫交朋友、训练和照料它的笔记。" },
    guide_inspect_yuna = { "Everything I learned about winning a Catcoon's trust, nya.", "Tudo que aprendi sobre conquistar a confiança de um Catcoon, nya.", "这里写满了我赢得浣猫信任的全部心得，喵~" },
    guide_read = { "Read", "Ler", "阅读" },
    guide_prev = { "< Previous", "< Anterior", "< 上一页" },
    guide_next = { "Next >", "Próxima >", "下一页 >" },
    guide_page_fmt = { "Page %d / %d", "Página %d / %d", "第 %d / %d 页" },
    guide_p1_title = { "1. Befriending & Taming", "1. Amizade e Domesticação", "1. 结交与驯服" },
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
        "• 制作草球（3个采下的草），装备后右键地面即可抛出。\n"
        .. "• 叼回三次可与野生浣猫结交2–4分钟，并提升信任度。\n"
        .. "• 每日最多获得+20信任度：玩捡球游戏、喂肉或鱼、陪伴、抚摸（可用时左键），\n"
        .. "  或送小礼物（花瓣、松果、桦栗果、石头——直接消耗，+1信任度，每日最多3次）。\n"
        .. "• 信任你的浣猫不会因左键受攻击（按 Ctrl + 左键可强制攻击）。\n"
        .. "• 未驯服的浣猫死亡时，若树桩完好仅扣10点信任度，其余保留给下一位住客。\n"
        .. "• 信任度达到100/100时，Yuna 即可驯服一只浣猫伙伴。",
    },
    guide_p2_title = { "2. Bond Collar, Orders & HUD", "2. Coleira, Ordens e HUD", "2. 羁绊项圈、指令与 HUD" },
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
        "• 羁绊项圈（2根绳子、1个金块、2个花瓣）：右键已驯服的浣猫即可佩戴。\n"
        .. "• 左键抚摸（睡觉时可叫醒）；右键打开快捷项圈菜单：\n"
        .. "  – 跟随 / 停留：跟随 Yuna（可一同进入树桩）或原地守卫。\n"
        .. "  – 自由 / 回家：在家附近活动或回去休息（受伤时会休养至回满生命）。\n"
        .. "• 战斗姿态循环：和平 -> 支援 -> 狩猎 -> 和平。\n"
        .. "  – 和平：绝不反击，遇袭即逃。\n"
        .. "  – 支援：自卫并协助 Yuna，但不主动捕猎小型猎物。\n"
        .. "  – 狩猎：自卫、捕猎小型猎物并协助 Yuna。\n"
        .. "• 地表 HUD：实时生命图标及跟随/自由/撤退按钮（长按右键拖动图标，双击右键重置）。",
    },
    guide_p3_title = { "3. Personalities (6–20 pts)", "3. Personalidades (6–20 pts)", "3. 性格养成（6–20 点）" },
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
        "日常互动决定浣猫的性格，同时只有一种性格生效（6点成形，上限20点；若某项超过6点，当天未进行相应互动则该项扣1点）：\n\n"
        .. "• 贪玩（捡球，2次/天）：有效叼回恢复+5理智。\n"
        .. "• 猎手（击杀小猎物，1次/天）：对小型猎物伤害+20%。\n"
        .. "• 粘人（抚摸与陪伴，1次/天）：打盹为附近 Yuna 恢复至多+8理智/分（靠近不吵醒）。\n"
        .. "• 收集癖（花瓣/松果/桦栗果/石头，1次/天）：20%几率吐出更丰富毛球礼物。\n\n"
        .. "信任度（0–100）：达到100时，附身这只浣猫的魔力消耗降低25%；>80自动救援；>60回应呼唤；<40抚摸哈气；<20停赠礼。死亡扣10点，超过4天未喂食每天扣2点，PvP 中被 Yuna 击中扣15点。",
    },
    guide_p4_title = { "4. Combat, Levels, Bosses & Rescue", "4. Combate, Nível, Chefes e Resgate", "4. 战斗、等级、Boss 与救援" },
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
        "• 等级1–20：生命200→455，伤害25→44，战斗移速1.1x–1.5x，攻速加快。\n"
        .. "• 经验按目标生命上限结算（Boss 加成）：参战100%，Yuna 单杀50%（洞穴也可累计，回地表发放）。\n"
        .. "• 安全机制：忽略玩家蜂箱蜜蜂；关 PvP 时免疫玩家伤害（含附身期间）。\n"
        .. "• 撤退与姿态：以2倍速撤退，不会因哈气而僵直，进树桩也不会被打断；\n"
        .. "  到家切为自由+狩猎（满生命避险15秒）；和平下呼唤切为支援。\n"
        .. "• 谨慎补刀：狩猎/支援下，能稳扛一击或直接击杀时，会协助收尾残血 Boss（<=250生命）。\n"
        .. "• 追击救援（信任度>80）：Yuna被追击时，浣猫会从附近赶来救援，\n"
        .. "  生命充足时也会出树桩帮忙；若能单挑取胜，即使Yuna残血也会出手。",
    },
    guide_p5_title = { "5. Home, Healing & Spirit Lives", "5. Casa, Cura e Vidas Espirituais", "5. 家园、治疗与命数" },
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
        "• 搬家：在陆地上制作浣猫搬家工具包（4木板、2绳子、6采下的草、1蜂蜜）\n"
        .. "  即可迁移空心树桩。已绑定树桩会显示家园标签。\n"
        .. "• 治疗：喂肉或鱼恢复20生命；打盹或在树桩里休息都能回血，任何等级都能在1个游戏日内回满生命。\n"
        .. "• 命数：死亡降1级（达10级后不再跌破10级）并扣10信任度；\n"
        .. "  树桩命数未耗尽时，1个游戏日后将以新等级满生命归来。\n"
        .. "• 灵魂碎片：Yuna 参与击杀野生浣猫（最后20秒内）有20%几率掉落；右键耗尽的树桩可恢复1条生命。\n"
        .. "• 完整仪式：命数耗尽时右键树桩（消耗40魔力、2噩梦燃料、1紫宝石），\n"
        .. "  可恢复全部9条命并开启1日归来倒计时。",
    },
    fetch_friend = { "We're friends now!", "Agora somos amigos!", "现在我们是好朋友啦！" },
    strawball_inspect = { "A little ball of woven grass.", "Uma bolinha de capim trançado.", "一个用草编织的小球。" },
    strawball_yuna = { "Ready for another throw?", "Vamos brincar mais uma vez?", "准备好再来一球了吗？" },
    throw_strawball = { "Throw ball", "Jogar bolinha", "抛出草球" },
    bell = { "Spirit Bell", "Guizo Espiritual", "灵铃" },
    recipe = { "An empty bell. Only Yuna can charge it with her spirit.", "Um guizo vazio que só Yuna consegue carregar com seu espírito.", "一枚空铃铛，只有 Yuna 能用灵力为它充能。" },
    bell_inspect = { "A little bronze bell.", "Um pequeno guizo de bronze.", "一枚小小的青铜铃铛。" },
    bell_yuna = { "When it's charged, I can hear it from the other side.", "Quando está carregado, consigo ouvi-lo até do outro lado.", "充能之后，就算在彼岸我也能听见它的铃声。" },
    need_bell = { "I need my Spirit Bell equipped.", "Preciso estar com o Guizo Espiritual equipado.", "我得先装备灵铃。" },
    full_bell = { "My bell is already charged.", "O guizo já está carregado.", "我的灵铃已经充好能了。" },
    need_mana = { "I need 50 mana to charge my bell.", "Preciso de 50 de mana para o guizo.", "给灵铃充能需要50点魔力。" },
    need_fuel = { "I need one Nightmare Fuel.", "Preciso de 1 Combustível do Pesadelo.", "我需要1个噩梦燃料。" },
    charging = { "Charging my bell...", "Carregando o guizo...", "正在给灵铃充能……" },
    charged = { "My Spirit Bell is charged!", "Guizo espiritual carregado!", "我的灵铃充能完成了！" },
    emergency_in = { "Emergency revival in ", "Emergência em ", "紧急复活冷却中：" },
    exhausted = { "I'm back! I'll be exhausted for 5 minutes.", "Retorno de emergência! Estou exausta por 5 minutos.", "我回来啦！接下来5分钟会处于虚弱状态。" },
    revived = { "My bell brought me back!", "O guizo me trouxe de volta!", "灵铃把我带回来了！" },
    need_stamina = { "I need more stamina to go feral!", "Sem estamina suficiente para o modo selvagem!", "体力不足，无法进入野性姿态！" },
    hood_on = { "Kitty hood up! :3", "Capuz de gatinho colocado! :3", "猫耳兜帽戴好啦！:3" },
    hood_off = { "I can feel the breeze on my ears~", "Orelhinhas livres ao vento~", "微风吹在耳朵上好舒服喵~" },
    out_mana = { "Out of spirit mana...", "Sem mana espiritual...", "灵体魔力耗尽了……" },
    out_stamina = { "I'm out of breath... I need a rest!", "Sem fôlego... preciso recuperar estamina!", "喘不过气了……我得歇会儿！" },
    ate_fish = { "Nya~! Delicious fish! :3", "Nya~! Peixinho delicioso! :3", "喵~！好美味的鱼！:3" },
    melee_miss = { "Miss!", "Errou!", "落空！" },
    need_spirit = { "I need at least 5 mana!", "Preciso de pelo menos 5 de mana!", "我至少需要5点魔力！" },
    shock = { "Ouch! I felt that all the way back in my body!", "Ai! O choque espiritual feriu meu corpo!", "哎呀！灵魂震荡连本体都受伤了！" },
    no_target = { "No target in range!", "Nenhum alvo ao alcance!", "范围内没有目标！" },
    need_blink = { "Not enough mana to blink!", "Sem mana para usar blink!", "魔力不足，无法使用灵闪！" },
    exhaustion = { "Exhaustion\n", "Exaustão\n", "虚弱\n" },
    spirit_title = { "Yuna's Spirit", "Espírito da Yuna", "Yuna 的灵魂" },
    ghost_mana = { "Yuna's Ghost  •  Mana ", "Fantasma da Yuna  •  Mana ", "Yuna 的幽灵  •  魔力 " },
    ghost_possess = { "Right-click an animal to approach and possess it", "Botão direito: seguir e possuir o animal", "右键动物靠近并附身" },
    ghost_bell = { "Right-click your bones to revive with 1 HP  •  ", "Botão direito nos seus ossos para voltar com 1 HP  •  ", "右键遗骸以1点生命复活  •  " },
    ghost_ready = { "  •  Emergency revival ready", "  •  Emergência disponível", "  •  紧急复活已就绪" },
    ghost_penalty = { "Bones • 1 HP, 20 sanity, −90% health, −80% sanity, −70% hunger  •  ", "Ossos: 1 HP, 20 sanidade, −90% vida, −80% sanidade, −70% fome  •  ", "遗骸 • 1生命、20理智、−90%生命、−80%理智、−70%饥饿  •  " },
    ghost_wait = { "  •  Emergency revival in ", "  •  Emergência em ", "  •  紧急复活倒计时 " },
    far = { "Get closer to your body!", "Volte para perto do corpo!", "离你的本体近一点！" },
    bones = { "Your remains", "Seus restos mortais", "你的遗骸" },
    wait = { "Emergency revival in ", "Retorno de emergência em ", "紧急复活倒计时 " },
    closer = { "Move closer to revive", "Aproxime-se para retornar", "靠近一些才能复活" },
    revive = { "Right-click to use your bell and revive with 1 HP", "Botão direito: usar guizo e voltar com 1 HP", "右键使用灵铃并以1点生命复活" },
    emergency = { "Right-click for emergency revival (1 HP, 20 sanity, −90% health, −80% sanity, −70% hunger)", "Botão direito: emergência (1 HP, 20 sanidade, −90% vida, −80% sanidade, −70% fome)", "右键紧急复活（1生命、20理智、−90%生命、−80%理智、−70%饥饿）" },
    rmb_follow = { "Right-click to approach and possess", "Botão direito: Seguir e possuir", "右键靠近并附身" },
    return_body = { "Click to return to your body", "Clique: Voltar ao corpo", "点击返回本体" },
    click_follow = { "Click to approach and possess", "Clique: Seguir e possuir", "点击靠近并附身" },
    lock_hint = { "Left-click to lock on  •  WASD to cancel", "Botão Esquerdo: Fixar alvo de ataque  •  WASD: Cancelar", "左键锁定目标  •  WASD 取消" },
    float_hint = { "WASD to float  •  Click an animal or press Space for the nearest  •  Click your body or press %s to return", "WASD para flutuar  •  Clique no animal ou Espaço para o mais próximo  •  Clique no corpo ou %s para voltar", "WASD 漂浮  •  点击动物或按空格附身最近目标  •  点击本体或按 %s 返回" },
    release_hint = { "Right-click to release  •  %s to return", "Botão direito para soltar  •  %s para voltar", "右键解除附身  •  按 %s 返回" },
    rmb_combat = { "Right-click to possess (combat)", "Botão Direito: Possuir (Combate)", "右键附身（战斗）" },
    rmb_passive = { "Right-click to possess (passive)", "Botão Direito: Possuir (Pacífico)", "右键附身（和平）" },
    click_combat = { "Click to possess (combat)", "Clique: Possuir (Combate)", "点击附身（战斗）" },
    click_passive = { "Click to possess (passive)", "Clique: Possuir (Pacífico)", "点击附身（和平）" },
    space = { "Space", "Espaço", "空格" },
    space_f = { "Space/F", "Espaço/F", "空格/F" },
    inspect_catcoon = { "A little cousin! Race you on all fours? :3", "Um primo gatinho! Vamos correr de 4 patas juntos? :3", "小表亲！要不要用四条腿比比谁跑得快？:3" },
    inspect_fish = { "Nyaaa! Fresh fish! My favorite! :3", "Nyaaa! Peixinho fresco!! Meu favorito! :3", "喵呜~！新鲜的小鱼！我的最爱！:3" },
    inspect_fish_cooked = { "Grilled fish smells so good! Nya~", "Cheirinho maravilhoso de peixe assado! Nya~!", "烤鱼闻起来好香啊！喵~" },
    inspect_hound = { "Hsss! Back off, you big mutt!", "Hsss! Sai pra lá, cachorrão feio!", "哈——！退后，你这只大笨狗！" },
    inspect_monstermeat = { "Smells odd... but this kitty can stomach it! Nya~", "Cheira estranho, mas meu estômago felino aguenta! Nya~", "闻起来怪怪的……不过本喵的胃扛得住！喵~" },
    inspect_describe_generic = { "Nya~ What's this? :3", "Nya~ O que é isso? :3", "喵~ 这是什么呀？:3" },
}

local actions = {
    generic = { "Special", "Especial", "特殊" },
    move = { "Move", "Mover", "移动" },
    sprint = { "Sprint", "Correr", "冲刺" },
    attack = { "Attack", "Atacar", "攻击" },
    target = { "Lock on", "Fixar alvo", "锁定" },
    blink = { "Blink", "Blink", "灵闪" },
    release = { "Release", "Soltar", "解除" },
    ["return"] = { "Return", "Voltar", "返回" },
    takeoff = { "Take off", "Decolar", "起飞" },
    land = { "Land", "Pousar", "降落" },
    dig = { "Dig", "Cavar", "挖掘" },
    emerge = { "Emerge", "Emergir", "钻出" },
    shell = { "Shell", "Casco", "缩壳" },
    unhide = { "Come out", "Sair", "现身" },
    lure = { "Lure", "Isca", "诱饵" },
    leap = { "Leap", "Salto", "飞跃" },
    pounce = { "Pounce", "Bote", "猛扑" },
    hairball = { "Hairball", "Bola de pelo", "吐毛球" },
    spit = { "Spit", "Cuspe", "喷吐" },
    acid = { "Acid", "Ácido", "酸液" },
    spikes = { "Spikes", "Espinhos", "尖刺" },
    heal = { "Heal", "Cura", "治疗" },
    ink = { "Ink", "Tinta", "墨汁" },
    dart = { "Dart", "Dardo", "吹箭" },
    charge = { "Charge", "Investida", "冲锋" },
    spin = { "Spin", "Giro", "旋转" },
    flame = { "Flame", "Chamas", "火焰" },
    slam = { "Slam", "Impacto", "重击" },
    throw = { "Throw", "Arremesso", "投掷" },
    combo = { "Combo", "Combo", "连击" },
    spores = { "Spores", "Esporos", "孢子" },
    jaws = { "Leap", "Salto", "飞跃" },
    bite = { "Bite", "Mordida", "撕咬" },
    howl = { "Howl", "Uivo", "嚎叫" },
    wind = { "Gust", "Sopro", "疾风" },
    roll = { "Roll", "Rolar", "翻滚" },
    summon = { "Summon", "Invocar", "召唤" },
    dive = { "Dive", "Mergulhar", "潜水" },
    bellow = { "Bellow", "Berrar", "咆哮" },
    taunt = { "Taunt", "Provocar", "嘲讽" },
}

local PT_LOCALES = { pt = true, pt_br = true, ["pt-br"] = true }
local ZH_LOCALES = { zh = true, zh_cn = true, ["zh-cn"] = true, zhr = true, chs = true }

local function Column(language)
    local lower = type(language) == "string" and language:lower() or ""
    return PT_LOCALES[lower] and 2 or (ZH_LOCALES[lower] and 3 or 1)
end

-- A listen server has both a local player and shared speech in the same Lua VM.
-- Keep both tables stable for modules loaded before modmain selects the locale.
local languages = { "en", "pt_BR", "zh" }
local L = { actions = {}, speech = {} }

function L.SetLanguage(language, dialogue)
    local column = Column(language)
    local spoken = (dialogue == nil or dialogue == "auto") and column or Column(dialogue)
    L.language = languages[column]
    L.speech.language = languages[spoken]
    for id, row in pairs(messages) do
        L[id] = row[column] or row[1]
        L.speech[id] = row[spoken] or row[1]
    end
    for id, row in pairs(actions) do L.actions[id] = row[column] or row[1] end
end

L.SetLanguage("en")
return L
