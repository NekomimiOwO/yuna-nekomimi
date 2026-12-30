-- Before a world is selected, use the DST locale. Keep the translations
-- as plain data for the host menu, which loads after the saved settings.
yuna_menu_text = {}
local function T(en, pt)
    yuna_menu_text[en] = pt
    if locale == "pt" or locale == "pt_BR" or locale == "pt-br" then return pt end
    return en
end

name = T("Yuna - The Nekomimi", "Yuna - Gata Espiritual")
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
]])
author = "MarceloOwO"
version = "2.2.2-rc.7"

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
            or (is_default and T("Default. Apply, then reopen the world.", "Padrão. Aplique e reabra o mundo.")
                or T("Apply, then reopen the world.", "Aplique e reabra o mundo.")),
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
    Choice(T("Left Shift", "Shift esquerdo"), "KEY_LSHIFT"),
    Choice(T("Left Alt", "Alt esquerdo"), "KEY_LALT"),
    Choice(T("Left Ctrl", "Ctrl esquerdo"), "KEY_LCTRL"),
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
    Choice(T("Disabled", "Desativado"), "NONE"),
}

configuration_options = {
    {
        name = "YUNA_LANGUAGE",
        label = T("Language", "Idioma"),
        hover = T("Apply and reopen this panel for labels. Restart the world for gameplay.", "Aplique e reabra o painel para ver os textos. Reabra o mundo para jogar."),
        options = {
            Choice("English", "en", true),
            Choice("Português (Brasil)", "pt_BR"),
        },
        default = "en",
    },
    {
        name = "CATCOON_LONG_FOLLOW",
        label = T("Catcoon long routes", "Catcoon: rotas longas"),
        hover = T("Land detours for Follow and Retreat. Higher levels find long paths faster, using more host CPU.",
            "Desvios por terra para Seguir e Recuar. Níveis maiores acham rotas longas mais rápido e usam mais CPU."),
        options = {
            Choice("OFF", false, true,
                T("Off (default). Uses only the game's normal pathfinding.",
                  "Desativado (padrão). Usa apenas o caminho normal do jogo.")),
            Choice(T("Light", "Leve"), "light", false,
                T("Lowest host CPU use; long routes take a few seconds to plan.",
                  "Menor uso de CPU; rotas longas levam alguns segundos para calcular.")),
            Choice(T("Medium", "Médio"), "medium", false,
                T("Balanced speed (~1-1.5 s) and moderate host CPU on long routes.",
                  "Equilibrado (~1-1,5 s) com uso moderado de CPU em rotas longas.")),
            Choice(T("High", "Alto"), "high", false,
                T("Fastest (<1 s far from home), with higher host CPU spikes during planning.",
                  "Mais rápido (<1 s longe de casa), com picos maiores de CPU ao calcular.")),
        },
        default = false,
    },
    {
        name = "KEY_SPIRIT",
        label = T("Spirit projection key", "Tecla de projeção"),
        hover = T("Project or return to your body. Conflicts try X, V or B.", "Projete o espírito ou volte ao corpo. Conflitos tentam X, V ou B."),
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
        label = T("Feral stance key", "Tecla do modo selvagem"),
        hover = T("Move on all fours. Faster, stronger and more vulnerable.", "Ande de quatro. Mais rápida, mais forte e mais vulnerável."),
        options = key_options,
        default = "KEY_Z",
    },
    {
        name = "KEY_HOOD",
        label = T("Hood key", "Tecla do capuz"),
        hover = T("Toggle the hood. Grants 70% rain protection without a hat.", "Alterne o capuz. Sem chapéu, ele protege 70% da chuva."),
        options = hood_key_options,
        default = "KEY_H",
    },
    {
        name = "KEY_DODGE",
        label = T("Blink key", "Tecla de Blink"),
        hover = T("Blink costs 20 mana and has a 4 s cooldown.", "Blink custa 20 de mana e recarrega em 4 s."),
        options = {
            Choice(T("Middle mouse", "Botão do meio"), "MOUSEBUTTON_MIDDLE", true),
            Choice("C", "KEY_C"),
            Choice("V", "KEY_V"),
            Choice("B", "KEY_B"),
            Choice("G", "KEY_G"),
            Choice("J", "KEY_J"),
            Choice("K", "KEY_K"),
            Choice("R", "KEY_R"),
            Choice("Q", "KEY_Q"),
            Choice(T("Left Alt", "Alt esquerdo"), "KEY_LALT"),
        },
        default = "MOUSEBUTTON_MIDDLE",
    },
    {
        name = "KEY_MEDITATE",
        label = T("Meditation key", "Tecla de meditação"),
        hover = T("Meditate to recover. Hold Shift with this key to charge the bell.", "Medite para se recuperar. Use Shift com esta tecla para carregar o guizo."),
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
        name = "DEFAULT_HOOD",
        label = T("Starting hood", "Capuz inicial"),
        hover = T("Choose whether Yuna starts with her hood up or down.", "Escolha se Yuna começa com o capuz levantado ou abaixado."),
        options = {
            Choice(T("Down", "Abaixado"), false, true),
            Choice(T("Up", "Levantado"), true),
        },
        default = false,
    },
    {
        name = "QUAD_SPEED_MULT",
        label = T("Feral speed", "Velocidade selvagem"),
        hover = T("Movement speed bonus while on all fours.", "Bônus de velocidade ao andar de quatro."),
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
        label = T("Feral hunger at rest", "Fome parada de quatro"),
        hover = T("Hunger drain on all fours while still. Running always costs 2x.", "Fome de quatro sem se mover. Correndo, o gasto sempre dobra."),
        options = {
            Choice("Normal", 1.0),
            Choice("+15%", 1.15, true),
            Choice("+25%", 1.25),
        },
        default = 1.15,
    },
    {
        name = "NIGHT_VISION_MODE",
        label = T("Night vision", "Visão noturna"),
        hover = T("See in the dark at night while in feral stance, even when standing still.", "Enxergue no escuro à noite enquanto estiver de quatro, mesmo parada."),
        options = {
            Choice(T("Feral at night", "De quatro à noite"), "quad", true),
            Choice(T("Off", "Desativada"), "off"),
        },
        default = "quad",
    },
    {
        name = "CLAW_DAMAGE",
        label = T("Claw damage", "Dano das garras"),
        hover = T("Base damage with empty hands. Feral stance multiplies it by 1.25.", "Dano base de mãos vazias. O modo selvagem multiplica esse valor por 1,25."),
        options = {
            Choice(T("27.2", "27,2"), 27.2, true),
            Choice(T("34 (Spear)", "34 (Lança)"), 34.0),
            Choice(T("42.5 (Strong)", "42,5 (Forte)"), 42.5),
        },
        default = 27.2,
    },
    {
        name = "YUNA_HEALTH",
        label = T("Maximum health", "Vida máxima"),
        hover = T("Yuna's maximum health.", "Vida máxima da Yuna."),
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
        label = T("Maximum hunger", "Fome máxima"),
        hover = T("Yuna's maximum hunger.", "Fome máxima da Yuna."),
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
        label = T("Maximum sanity", "Sanidade máxima"),
        hover = T("Yuna's maximum sanity.", "Sanidade máxima da Yuna."),
        options = {
            Choice("125", 125),
            Choice("150", 150, true),
            Choice("175", 175),
            Choice("200", 200),
        },
        default = 150,
    },
}
