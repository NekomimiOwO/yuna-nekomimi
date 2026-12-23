-- DST reads this file before loading world settings. Its menu uses the
-- game's locale. YUNA_LANGUAGE below controls the text inside the world.
local function T(en, pt)
    if locale == "pt" or locale == "pt_BR" or locale == "pt-br" then return pt end
    return en
end

name = T("Yuna - The Nekomimi", "Yuna - Gata Espiritual")
description = T([[
Yuna - The Nekomimi

- 150 Health, Hunger and Sanity. 100 Mana and Stamina.
- Z enters feral stance. Move 40% faster, deal 50% more damage and see at night. Take 15% more combat damage and drain stamina even when still.
- X projects your spirit. Click a creature to approach and possess it, or press Space for the nearest one. Click an enemy to chase and attack.
- V meditates to recover mana, health, sanity and stamina at the cost of hunger. Shift + V charges the Spirit Bell.
- Middle mouse blinks up to 5.5 units for 10 mana.
- Start with one charge. Right-click your bones to revive with 1 HP. An emergency revival locks 90% of health and sanity and 70% of hunger. The limits recover over 5 minutes.
- H raises the hood. With no hat, gain 70% rain protection.
- Carnivore. Meat gives 15% more positive stats and fish dishes heal 25% more. Monster meat is safe to eat.
- Right-click a rabbit hole, molehill or hollow stump to enter. Shift + right-click opens the entrance to guests for 10 seconds.
- Play fetch to befriend a Catcoon. Earn its trust to tame one companion, give it a collar and build it a home. Its spirit can return through a hollow stump.

Fan-made with AI assistance. Character template by Dragon Wolf Leo.
https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether
]], [[
Yuna - Gata Espiritual

- 150 de vida, fome e sanidade. 100 de mana e estamina.
- Z ativa o modo selvagem. Ganhe 40% de velocidade, 50% de dano e visão noturna. Receba 15% a mais de dano de combate e gaste estamina mesmo parada.
- X projeta o espírito. Clique numa criatura para se aproximar e possuir ou use Espaço para escolher a mais próxima. Clique num inimigo para seguir e atacar.
- V medita para recuperar mana, vida, sanidade e estamina consumindo fome. Shift + V recarrega o Guizo Espiritual.
- O botão do meio usa Blink de até 5,5 unidades por 10 de mana.
- Comece com uma carga. Use o botão direito nos seus ossos para voltar com 1 HP. A emergência bloqueia 90% da vida e sanidade e 70% da fome. Os limites se recuperam em 5 minutos.
- H levanta o capuz. Sem chapéu, ganhe 70% de proteção contra chuva.
- Carnívora. Carne dá 15% a mais nos ganhos e pratos de peixe curam 25% a mais. Come carne de monstro sem penalidades.
- Clique com o botão direito numa toca ou num tronco oco para entrar. Shift + botão direito abre a passagem para visitantes por 10 segundos.
- Brinque de buscar para ganhar a confiança de um Catcoon. Domestique um companheiro, dê uma coleira a ele e construa seu lar. O espírito dele pode voltar pelo tronco.

Mod de fã com auxílio de IA. Modelo de personagem de Dragon Wolf Leo.
https://github.com/DragonWolfLeo/extendedsamplecharacter-dontstarvetogether
]])
author = "Yuna Mod Team"
version = "1.9.63"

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

local key_options = {
    {description = T("Z (Default)", "Z (Padrão)"), data = "KEY_Z"},
    {description = "X", data = "KEY_X"},
    {description = "C", data = "KEY_C"},
    {description = "V", data = "KEY_V"},
    {description = "B", data = "KEY_B"},
    {description = "N", data = "KEY_N"},
    {description = "G", data = "KEY_G"},
    {description = "H", data = "KEY_H"},
    {description = "J", data = "KEY_J"},
    {description = "K", data = "KEY_K"},
    {description = "L", data = "KEY_L"},
    {description = "R", data = "KEY_R"},
    {description = "T", data = "KEY_T"},
    {description = "F", data = "KEY_F"},
    {description = "Q", data = "KEY_Q"},
    {description = "E", data = "KEY_E"},
    {description = T("Left Shift", "Shift esquerdo"), data = "KEY_LSHIFT"},
    {description = T("Left Alt", "Alt esquerdo"), data = "KEY_LALT"},
    {description = T("Left Ctrl", "Ctrl esquerdo"), data = "KEY_LCTRL"},
}

local hood_key_options = {
    {description = T("H (Default)", "H (Padrão)"), data = "KEY_H"},
    {description = "C", data = "KEY_C"},
    {description = "V", data = "KEY_V"},
    {description = "X", data = "KEY_X"},
    {description = "Z", data = "KEY_Z"},
    {description = "B", data = "KEY_B"},
    {description = "G", data = "KEY_G"},
    {description = "J", data = "KEY_J"},
    {description = "K", data = "KEY_K"},
    {description = "R", data = "KEY_R"},
    {description = T("Disabled", "Desativado"), data = "NONE"},
}

configuration_options = {
    {
        name = "YUNA_LANGUAGE",
        label = T("Language", "Idioma"),
        hover = T("Sets Yuna's in-game text for everyone in this world. The setup menu follows the game's language.",
                  "Define o idioma da Yuna para todos neste mundo. O menu de configuração segue o idioma do jogo."),
        options = {
            {description = "English", data = "en"},
            {description = "Português (Brasil)", data = "pt_BR"},
        },
        default = "en",
    },
    {
        name = "KEY_SPIRIT",
        label = T("Spirit projection key", "Tecla de projeção"),
        hover = T("Leave your body or return to it. Key conflicts use the first available key among X, V and B.", "Saia do corpo ou volte a ele. Em caso de conflito, usa a primeira tecla livre entre X, V e B."),
        options = {
            {description = T("X (Default)", "X (Padrão)"), data = "KEY_X"},
            {description = "Z", data = "KEY_Z"},
            {description = "C", data = "KEY_C"},
            {description = "V", data = "KEY_V"},
            {description = "B", data = "KEY_B"},
            {description = "G", data = "KEY_G"},
            {description = "J", data = "KEY_J"},
            {description = "K", data = "KEY_K"},
        },
        default = "KEY_X",
    },
    {
        name = "KEY_QUADRUPED",
        label = T("Feral stance key", "Tecla do modo selvagem"),
        hover = T("Move faster and deal 50% more damage. Take 15% more combat damage and drain stamina even when still.", "Ganhe velocidade e 50% de dano. Gaste estamina mesmo parada e receba 15% a mais de dano de combate."),
        options = key_options,
        default = "KEY_Z",
    },
    {
        name = "KEY_HOOD",
        label = T("Hood key", "Tecla do capuz"),
        hover = T("Raise or lower your hood. Without a hat, the raised hood provides 70% rain protection.", "Levante ou abaixe o capuz. Sem chapéu, o capuz levantado dá 70% de proteção contra chuva."),
        options = hood_key_options,
        default = "KEY_H",
    },
    {
        name = "KEY_DODGE",
        label = T("Blink key", "Tecla de Blink"),
        hover = T("Blink as Yuna or as a possessed creature. Costs 10 mana and grants 0.4 s of invulnerability. Cooldown of 1.5 s.", "Use Blink no corpo da Yuna ou durante a posse. Custa 10 de mana e dá 0,4 s de invulnerabilidade. Recarga de 1,5 s."),
        options = {
            {description = T("Middle mouse (Default)", "Botão do meio (Padrão)"), data = "MOUSEBUTTON_MIDDLE"},
            {description = "C", data = "KEY_C"},
            {description = "V", data = "KEY_V"},
            {description = "B", data = "KEY_B"},
            {description = "G", data = "KEY_G"},
            {description = "J", data = "KEY_J"},
            {description = "K", data = "KEY_K"},
            {description = "R", data = "KEY_R"},
            {description = "Q", data = "KEY_Q"},
            {description = T("Left Alt", "Alt esquerdo"), data = "KEY_LALT"},
        },
        default = "MOUSEBUTTON_MIDDLE",
    },
    {
        name = "KEY_MEDITATE",
        label = T("Meditation key", "Tecla de meditação"),
        hover = T("Recover mana, health, sanity and stamina. Hold Shift and press this key to charge the bell in 3 s for 50 mana and 1 Nightmare Fuel.", "Recupere mana, vida, sanidade e estamina. Use Shift com esta tecla para carregar o guizo em 3 s por 50 de mana e 1 Combustível do Pesadelo."),
        options = {
            {description = T("V (Default)", "V (Padrão)"), data = "KEY_V"},
            {description = "C", data = "KEY_C"},
            {description = "B", data = "KEY_B"},
            {description = "G", data = "KEY_G"},
            {description = "J", data = "KEY_J"},
            {description = "K", data = "KEY_K"},
            {description = "R", data = "KEY_R"},
            {description = "N", data = "KEY_N"},
        },
        default = "KEY_V",
    },
    {
        name = "DEFAULT_HOOD",
        label = T("Starting hood", "Capuz inicial"),
        hover = T("Choose whether Yuna starts with her hood up or down.", "Escolha se Yuna começa com o capuz levantado ou abaixado."),
        options = {
            {description = T("Down", "Abaixado"), data = false},
            {description = T("Up", "Levantado"), data = true},
        },
        default = false,
    },
    {
        name = "QUAD_SPEED_MULT",
        label = T("Feral movement speed", "Velocidade no modo selvagem"),
        hover = T("Movement speed bonus while on all fours.", "Bônus de velocidade ao andar de quatro."),
        options = {
            {description = "+25%", data = 1.25},
            {description = T("+40% (Default)", "+40% (Padrão)"), data = 1.40},
            {description = "+50%", data = 1.50},
            {description = "+65%", data = 1.65},
        },
        default = 1.40,
    },
    {
        name = "QUAD_HUNGER_MULT",
        label = T("Feral hunger drain", "Fome no modo selvagem"),
        hover = T("How fast hunger drains in feral stance.", "Velocidade do gasto de fome no modo selvagem."),
        options = {
            {description = "Normal", data = 1.0},
            {description = T("+15% (Default)", "+15% (Padrão)"), data = 1.15},
            {description = "+25%", data = 1.25},
        },
        default = 1.15,
    },
    {
        name = "NIGHT_VISION_MODE",
        label = T("Feline night vision", "Visão noturna felina"),
        hover = T("See in the dark at night while in feral stance, even when standing still.", "Enxergue no escuro à noite enquanto estiver de quatro, mesmo parada."),
        options = {
            {description = T("Feral at night (Default)", "De quatro à noite (Padrão)"), data = "quad"},
            {description = T("Off", "Desativada"), data = "off"},
        },
        default = "quad",
    },
    {
        name = "CLAW_DAMAGE",
        label = T("Claw damage", "Dano das garras"),
        hover = T("Base damage with empty hands. Feral stance multiplies it by 1.5.", "Dano base de mãos vazias. O modo selvagem multiplica esse valor por 1,5."),
        options = {
            {description = T("27.2 (Default)", "27,2 (Padrão)"), data = 27.2},
            {description = T("34 (Spear)", "34 (Lança)"), data = 34.0},
            {description = T("42.5 (Strong)", "42,5 (Forte)"), data = 42.5},
        },
        default = 27.2,
    },
    {
        name = "YUNA_HEALTH",
        label = T("Maximum health", "Vida máxima"),
        hover = T("Yuna's maximum health.", "Vida máxima da Yuna."),
        options = {
            {description = "125", data = 125},
            {description = T("150 (Default)", "150 (Padrão)"), data = 150},
            {description = "175", data = 175},
            {description = "200", data = 200},
        },
        default = 150,
    },
    {
        name = "YUNA_HUNGER",
        label = T("Maximum hunger", "Fome máxima"),
        hover = T("Yuna's maximum hunger.", "Fome máxima da Yuna."),
        options = {
            {description = "125", data = 125},
            {description = T("150 (Default)", "150 (Padrão)"), data = 150},
            {description = "175", data = 175},
            {description = "200", data = 200},
        },
        default = 150,
    },
    {
        name = "YUNA_SANITY",
        label = T("Maximum sanity", "Sanidade máxima"),
        hover = T("Yuna's maximum sanity.", "Sanidade máxima da Yuna."),
        options = {
            {description = "125", data = 125},
            {description = T("150 (Default)", "150 (Padrão)"), data = 150},
            {description = "175", data = 175},
            {description = "200", data = 200},
        },
        default = 150,
    },
}
