-- Use the local DST language until the host's saved settings are loaded.
local function Pick(entry)
    if locale == "pt" or locale == "pt_BR" or locale == "pt-br" then return entry.pt_BR end
    if locale == "zh" or locale == "zhr" or locale == "chs" or locale == "zh_CN" or locale == "zh-cn" then return entry.zh end
    return entry.en
end

local pending = {}
local function T(en, pt, zh)
    local entry = { en = en, pt_BR = pt, zh = zh }
    pending[entry] = entry
    return entry
end

name = T("Yuna - The Nekomimi", "Yuna - Gata Espiritual", "Yuna - 猫娘")
description = T([[
Yuna - The Nekomimi

- 150 Health, Hunger and Sanity. 100 Mana and Stamina.
- Z enters feral stance. Move 25% faster, deal 25% more damage and see at night. Take 15% more combat damage. Hunger drains twice as fast while running and 15% faster at rest by default. Even standing still costs stamina.
- X projects your spirit. Click a creature to approach and possess it, or press Space for the nearest one. Click an enemy to chase and attack.
- V meditates to recover mana, stamina and sanity. Healing spends stamina and a little hunger. Shift + V charges the equipped Spirit Bell.
- Middle mouse blinks up to 5.5 units for 20 mana (4 s cooldown).
- Start with one charge. With a charged Spirit Bell equipped, right-click your bones to revive with 1 HP. An emergency revival starts at 1 HP and 20 sanity, locking 90% of health, 80% of sanity and 70% of hunger. The limits recover over 5 minutes.
- H raises the hood. With no hat, gain 70% rain protection.
- Carnivore. Meat gives 15% more positive stats and fish dishes heal 25% more. Monster meat causes no health damage and half the usual sanity loss. Honey and honey-based foods are the exception to her meat diet. Knows both fishing rod recipes from the start.
- Right-click a rabbit hole, molehill or hollow stump to enter. Shift + right-click opens the entrance to guests for 10 seconds.
- Play fetch to befriend a Catcoon. Earn its trust to tame one companion, give it a collar and build it a home. Its spirit can return through a hollow stump.

Fan-made with AI assistance. Character template by Dragon Wolf Leo.
https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether
]], [[
Yuna - Gata Espiritual

- 150 de vida, fome e sanidade. 100 de mana e estamina.
- Z ativa o modo selvagem. Ganhe 25% de velocidade, 25% de dano e visão noturna. Receba 15% a mais de dano de combate. Por padrão, a fome cai em dobro correndo e 15% mais rápido parada. Mesmo parada, Yuna gasta estamina.
- X projeta o espírito. Clique numa criatura para se aproximar e possuir ou use Espaço para escolher a mais próxima. Clique num inimigo para seguir e atacar.
- V medita para recuperar mana, estamina e sanidade. Curar vida gasta estamina e pouca fome. Shift + V recarrega o Guizo Espiritual equipado.
- O botão do meio usa Blink de até 5,5 unidades por 20 de mana (4 s de recarga).
- Comece com uma carga. Com o Guizo Espiritual carregado e equipado, use o botão direito nos seus ossos para voltar com 1 HP. A emergência volta com 1 HP e 20 de sanidade, bloqueando 90% da vida, 80% da sanidade e 70% da fome. Os limites se recuperam em 5 minutos.
- H levanta o capuz. Sem chapéu, ganhe 70% de proteção contra chuva.
- Carnívora. Carne dá 15% a mais nos ganhos e pratos de peixe curam 25% a mais. Carne de monstro não tira vida e causa metade da perda normal de sanidade. Mel e derivados são a exceção à dieta de carne. Já conhece as receitas das varas de pesca desde o início.
- Clique com o botão direito numa toca ou num tronco oco para entrar. Shift + botão direito abre a passagem para visitantes por 10 segundos.
- Brinque de buscar para ganhar a confiança de um Catcoon. Domestique um companheiro, dê uma coleira a ele e construa seu lar. O espírito dele pode voltar pelo tronco.

Mod de fã com auxílio de IA. Modelo de personagem de Dragon Wolf Leo.
https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether
]], [[
Yuna - 猫娘

- 150 生命值、饥饿值与理智值，100 魔力与体力。
- 按 Z 进入野性姿态：移速提高 25%，伤害提高 25%，并获得夜视能力；受到的战斗伤害增加 15%。默认情况下，奔跑时饥饿消耗翻倍，静止时加快 15%；即使原地站立也会消耗体力。
- 按 X 投射灵魂。点击生物即可靠近并附身，或按空格键选择最近的生物；点击敌人即可追击并攻击。
- 按 V 冥想以恢复魔力、体力和理智值。恢复生命会消耗体力和少量饥饿值。按住 Shift + V 可为装备中的灵铃充能。
- 按鼠标中键发动灵闪，最远瞬移 5.5 单位，消耗 20 魔力（冷却 4 秒）。
- 开局自带一次充能。装备已充能的灵铃时，右键点击自己的遗骸即可以 1 点生命复活。紧急复活会以 1 点生命和 20 点理智起身，并锁定 90% 生命、80% 理智与 70% 饥饿上限，上限会在 5 分钟内逐渐恢复。
- 按 H 戴上兜帽。未佩戴帽子时可获得 70% 防雨效果。
- 肉食性角色。肉类食物提供的正面属性提升 15%，鱼类料理的生命值恢复量提高 25%。吃怪物肉不会扣生命值，理智值损失减半。蜂蜜及蜂蜜制品是肉食饮食的例外。开局即掌握两种钓竿配方。
- 右键点击兔洞、鼹鼠丘或空心树桩即可进入。按住 Shift + 右键可向访客开放入口 10 秒。
- 通过玩捡球游戏结交浣猫，赢得信任度即可驯服一只伙伴，为它戴上羁绊项圈并建造家园。它的灵魂可通过空心树桩归来。

粉丝自制模组（含 AI 辅助）。角色模板作者：Dragon Wolf Leo。
https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether
]])
author = "MarceloOwO"
version = "2.2.3"

forumthread = ""

api_version = 10

dst_compatible = true
dont_starve_compatible = false
reign_of_giants_compatible = false
shipwrecked_compatible = false

all_clients_require_mod = true

icon_atlas = "modicon.xml"
icon = "modicon.tex"

server_filter_tags = {
    "character",
    "yuna",
    "nekomimi",
}

-- Apply saves the choices for the next time the world opens.
local function Choice(description, data, is_default, hover_override)
    return {
        description = description,
        data = data,
        hover = hover_override
            or (is_default and T("Default. Apply, then reopen the world.", "Padrão. Aplique e reabra o mundo.", "默认。应用后重新打开世界生效。")
                or T("Apply, then reopen the world.", "Aplique e reabra o mundo.", "应用后重新打开世界生效。")),
    }
end

local key_options = {
    Choice("Z", "KEY_Z", true),
    Choice("X", "KEY_X"),
    Choice("C", "KEY_C"),
    Choice("V", "KEY_V"),
    Choice("B", "KEY_B"),
    Choice("N", "KEY_N"),
    Choice("G", "KEY_G"),
    Choice("H", "KEY_H"),
    Choice("J", "KEY_J"),
    Choice("K", "KEY_K"),
    Choice("L", "KEY_L"),
    Choice("R", "KEY_R"),
    Choice("T", "KEY_T"),
    Choice("F", "KEY_F"),
    Choice("Q", "KEY_Q"),
    Choice("E", "KEY_E"),
    Choice(T("Left Shift", "Shift esquerdo", "左 Shift"), "KEY_LSHIFT"),
    Choice(T("Left Alt", "Alt esquerdo", "左 Alt"), "KEY_LALT"),
    Choice(T("Left Ctrl", "Ctrl esquerdo", "左 Ctrl"), "KEY_LCTRL"),
}

local hood_key_options = {
    Choice("H", "KEY_H", true),
    Choice("C", "KEY_C"),
    Choice("V", "KEY_V"),
    Choice("X", "KEY_X"),
    Choice("Z", "KEY_Z"),
    Choice("B", "KEY_B"),
    Choice("G", "KEY_G"),
    Choice("J", "KEY_J"),
    Choice("K", "KEY_K"),
    Choice("R", "KEY_R"),
    Choice(T("Disabled", "Desativado", "禁用"), "NONE"),
}

configuration_options = {
    {
        name = "YUNA_LANGUAGE",
        label = T("Language", "Idioma", "语言"),
        hover = T("Sets the host's Yuna interface and shared dialogue. In Auto, dialogue follows the host or dedicated server. Guests use their own game language.",
            "Define a interface da Yuna para o anfitrião e as falas compartilhadas. No Automático, as falas seguem o anfitrião ou o dedicado. Convidados usam o idioma do próprio jogo.",
            "设置房主的 Yuna 界面和共享台词语言。自动模式下，台词跟随房主或专用服务器的语言。其他玩家的界面跟随各自的游戏语言。"),
        options = {
            Choice(T("Automatic", "Automático", "自动"), "auto", true),
            Choice("English", "en"),
            Choice("Português (Brasil)", "pt_BR"),
            Choice("简体中文", "zh"),
        },
        default = "auto",
    },
    {
        name = "CATCOON_LONG_FOLLOW",
        label = T("Catcoon long routes", "Catcoon: rotas longas", "浣猫远距离寻路"),
        hover = T("Land detours for Follow and Retreat. Higher levels find long paths faster, using more host CPU.",
            "Desvios por terra para Seguir e Recuar. Níveis maiores acham rotas longas mais rápido e usam mais CPU.",
            "跟随与撤退时的陆地绕行寻路。档位越高，长距离寻路越快，但主机 CPU 占用也越高。"),
        options = {
            Choice(T("OFF", "OFF", "关闭"), false, false,
                T("Off. Uses only the game's normal pathfinding.",
                  "Desativado. Usa apenas o caminho normal do jogo.",
                  "关闭。仅使用游戏原版寻路。")),
            Choice(T("Light", "Leve", "轻度"), "light", false,
                T("Lowest host CPU use; long routes take a few seconds to plan.",
                  "Menor uso de CPU; rotas longas levam alguns segundos para calcular.",
                  "主机 CPU 占用最低；远距离路线需要数秒规划。")),
            Choice(T("Medium", "Médio", "适中"), "medium", true,
                T("Default. Balanced speed (~1-1.5 s) and moderate host CPU on long routes.",
                  "Padrão. Equilibrado (~1-1,5 s) com uso moderado de CPU em rotas longas.",
                  "默认。速度均衡（约 1-1.5 秒），远距离寻路时主机 CPU 占用适中。")),
            Choice(T("High", "Alto", "高速"), "high", false,
                T("Fastest (<1 s far from home), with higher host CPU spikes during planning.",
                  "Mais rápido (<1 s longe de casa), com picos maiores de CPU ao calcular.",
                  "速度最快（远离家园时小于 1 秒），但规划瞬间主机 CPU 峰值更高。")),
        },
        default = "medium",
    },
    {
        name = "KEY_SPIRIT",
        label = T("Spirit projection key", "Tecla de projeção", "灵魂投射按键"),
        hover = T("Project or return to your body. Conflicts try X, V or B.",
            "Projete o espírito ou volte ao corpo. Conflitos tentam X, V ou B.",
            "投射灵魂或返回本体。键位冲突时会自动尝试 X、V 或 B。"),
        options = {
            Choice("X", "KEY_X", true),
            Choice("Z", "KEY_Z"),
            Choice("C", "KEY_C"),
            Choice("V", "KEY_V"),
            Choice("B", "KEY_B"),
            Choice("G", "KEY_G"),
            Choice("J", "KEY_J"),
            Choice("K", "KEY_K"),
        },
        default = "KEY_X",
    },
    {
        name = "KEY_QUADRUPED",
        label = T("Feral stance key", "Tecla do modo selvagem", "野性姿态按键"),
        hover = T("Move on all fours. Faster, stronger and more vulnerable.",
            "Ande de quatro. Mais rápida, mais forte e mais vulnerável.",
            "四足移动。更快、更强，但也更脆弱。"),
        options = key_options,
        default = "KEY_Z",
    },
    {
        name = "KEY_HOOD",
        label = T("Hood key", "Tecla do capuz", "兜帽按键"),
        hover = T("Toggle the hood. Grants 70% rain protection without a hat.",
            "Alterne o capuz. Sem chapéu, ele protege 70% da chuva.",
            "切换兜帽状态。未佩戴帽子时提供 70% 防雨效果。"),
        options = hood_key_options,
        default = "KEY_H",
    },
    {
        name = "KEY_DODGE",
        label = T("Blink key", "Tecla de Blink", "灵闪按键"),
        hover = T("Blink costs 20 mana and has a 4 s cooldown.",
            "Blink custa 20 de mana e recarrega em 4 s.",
            "灵闪消耗 20 魔力，冷却时间为 4 秒。"),
        options = {
            Choice(T("Middle mouse", "Botão do meio", "鼠标中键"), "MOUSEBUTTON_MIDDLE", true),
            Choice("C", "KEY_C"),
            Choice("V", "KEY_V"),
            Choice("B", "KEY_B"),
            Choice("G", "KEY_G"),
            Choice("J", "KEY_J"),
            Choice("K", "KEY_K"),
            Choice("R", "KEY_R"),
            Choice("Q", "KEY_Q"),
            Choice(T("Left Alt", "Alt esquerdo", "左 Alt"), "KEY_LALT"),
        },
        default = "MOUSEBUTTON_MIDDLE",
    },
    {
        name = "KEY_MEDITATE",
        label = T("Meditation key", "Tecla de meditação", "冥想按键"),
        hover = T("Meditate to recover. Hold Shift with this key to charge the bell.",
            "Medite para se recuperar. Use Shift com esta tecla para carregar o guizo.",
            "冥想以恢复状态。按住 Shift 加此键可为灵铃充能。"),
        options = {
            Choice("V", "KEY_V", true),
            Choice("C", "KEY_C"),
            Choice("B", "KEY_B"),
            Choice("G", "KEY_G"),
            Choice("J", "KEY_J"),
            Choice("K", "KEY_K"),
            Choice("R", "KEY_R"),
            Choice("N", "KEY_N"),
        },
        default = "KEY_V",
    },
    {
        name = "KEY_HUD_RESET",
        label = T("Reset HUD key", "Tecla de resetar HUD", "重置 HUD 按键"),
        hover = T("Puts the Yuna meters back in their default places.",
            "Devolve os medidores da Yuna aos lugares padrão.",
            "将 Yuna 的状态指示器重置回默认位置。"),
        options = {
            Choice(T("Disabled", "Desativado", "禁用"), "NONE"),
            Choice("F7", "KEY_F7", true),
            Choice("F8", "KEY_F8"),
            Choice("F9", "KEY_F9"),
            Choice("Home", "KEY_HOME"),
            Choice("End", "KEY_END"),
        },
        default = "KEY_F7",
    },
    {
        name = "DEFAULT_HOOD",
        label = T("Starting hood", "Capuz inicial", "初始兜帽状态"),
        hover = T("Choose whether Yuna starts with her hood up or down.",
            "Escolha se Yuna começa com o capuz levantado ou abaixado.",
            "选择 Yuna 开局时是戴上还是放下兜帽。"),
        options = {
            Choice(T("Down", "Abaixado", "放下"), false, true),
            Choice(T("Up", "Levantado", "戴上"), true),
        },
        default = false,
    },
    {
        name = "QUAD_SPEED_MULT",
        label = T("Feral speed", "Velocidade selvagem", "野性姿态移速"),
        hover = T("Movement speed bonus while on all fours.",
            "Bônus de velocidade ao andar de quatro.",
            "处于野性姿态时的移动速度加成。"),
        options = {
            Choice("+25%", 1.25, true),
            Choice("+40%", 1.40),
            Choice("+50%", 1.50),
            Choice("+65%", 1.65),
        },
        default = 1.25,
    },
    {
        name = "QUAD_HUNGER_MULT",
        label = T("Feral hunger at rest", "Fome parada de quatro", "野性姿态静止饥饿消耗"),
        hover = T("Hunger drain on all fours while still. Running always costs 2x.",
            "Fome de quatro sem se mover. Correndo, o gasto sempre dobra.",
            "处于野性姿态且静止时的饥饿消耗速率。奔跑时始终为 2 倍。"),
        options = {
            Choice(T("Normal", "Normal", "正常"), 1.0),
            Choice("+15%", 1.15, true),
            Choice("+25%", 1.25),
        },
        default = 1.15,
    },
    {
        name = "NIGHT_VISION_MODE",
        label = T("Night vision", "Visão noturna", "夜视"),
        hover = T("See in the dark at night while in feral stance, even when standing still.",
            "Enxergue no escuro à noite enquanto estiver de quatro, mesmo parada.",
            "夜晚处于野性姿态时可在黑暗中视物，静止时同样生效。"),
        options = {
            Choice(T("Feral at night", "De quatro à noite", "夜晚野性姿态"), "quad", true),
            Choice(T("Off", "Desativada", "关闭"), "off"),
        },
        default = "quad",
    },
    {
        name = "CLAW_DAMAGE",
        label = T("Claw damage", "Dano das garras", "利爪伤害"),
        hover = T("Base damage with empty hands. Feral stance multiplies it by 1.25.",
            "Dano base de mãos vazias. O modo selvagem multiplica esse valor por 1,25.",
            "空手时的基础伤害。野性姿态会将其乘以 1.25。"),
        options = {
            Choice(T("27.2", "27,2", "27.2"), 27.2, true),
            Choice(T("34 (Spear)", "34 (Lança)", "34（长矛）"), 34.0),
            Choice(T("42.5 (Strong)", "42,5 (Forte)", "42.5（强力）"), 42.5),
        },
        default = 27.2,
    },
    {
        name = "YUNA_HEALTH",
        label = T("Maximum health", "Vida máxima", "最大生命值"),
        hover = T("Yuna's maximum health.", "Vida máxima da Yuna.", "Yuna 的最大生命值。"),
        options = {
            Choice("125", 125),
            Choice("150", 150, true),
            Choice("175", 175),
            Choice("200", 200),
        },
        default = 150,
    },
    {
        name = "YUNA_HUNGER",
        label = T("Maximum hunger", "Fome máxima", "最大饥饿值"),
        hover = T("Yuna's maximum hunger.", "Fome máxima da Yuna.", "Yuna 的最大饥饿值。"),
        options = {
            Choice("125", 125),
            Choice("150", 150, true),
            Choice("175", 175),
            Choice("200", 200),
        },
        default = 150,
    },
    {
        name = "YUNA_SANITY",
        label = T("Maximum sanity", "Sanidade máxima", "最大理智值"),
        hover = T("Yuna's maximum sanity.", "Sanidade máxima da Yuna.", "Yuna 的最大理智值。"),
        options = {
            Choice("125", 125),
            Choice("150", 150, true),
            Choice("175", 175),
            Choice("200", 200),
        },
        default = 150,
    },
}

local function Resolve(value)
    local entry = value ~= nil and pending[value]
    if entry then
        return Pick(entry), entry
    end
    return value, nil
end

yuna_menu_text = { options = {} }
name, yuna_menu_text.name = Resolve(name)
description, yuna_menu_text.description = Resolve(description)
for i = 1, #configuration_options do
    local option = configuration_options[i]
    local option_text = { choices = {} }
    option.label, option_text.label = Resolve(option.label)
    option.hover, option_text.hover = Resolve(option.hover)
    for j = 1, #option.options do
        local choice = option.options[j]
        local choice_text = {}
        choice.description, choice_text.description = Resolve(choice.description)
        choice.hover, choice_text.hover = Resolve(choice.hover)
        option_text.choices[j] = choice_text
    end
    yuna_menu_text.options[option.name] = option_text
end
