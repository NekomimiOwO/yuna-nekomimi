name = "Yuna - The Nekomimi"
description = [[
Jogue com Yuna, a Nekomimi ágil! (Play as Yuna, the Agile Nekomimi!)

🐾 Habilidades / Perks:
• Projeção (X): deixe o corpo no chão e flutue com WASD. Clique direito perto de um animal para possuí-lo ou soltá-lo. Como fantasma, junte 10 de mana para possuir seu esqueleto e reviver com 1 HP!
• Modo selvagem (Z): corra de quatro gastando estamina, com velocidade extra, 1.5x de dano e sangramento no 3º golpe de garra.
• Capuz de Gatinho (H): protege 100% contra chuva quando levantado (sem chapéu) e habilita ataque furtivo à noite/cavernas.
• Instinto Felino: Visão noturna no escuro/cavernas e ataques rápidos com garras quando está de mãos livres ou de 4 patas.
• Dieta Nekomimi: Ama peixes e frutos do mar (+Vida/Fome/Sanidade extra) e pode comer carnes cruas ou de monstro sem penalidades.
]]
author = "Yuna Mod Team"
version = "1.5.9"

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
    {description = "Z (Padrão / Default)", data = "KEY_Z"},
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
    {description = "Left Shift", data = "KEY_LSHIFT"},
    {description = "Left Alt", data = "KEY_LALT"},
    {description = "Left Ctrl", data = "KEY_LCTRL"},
}

local hood_key_options = {
    {description = "H (Padrão / Default)", data = "KEY_H"},
    {description = "C", data = "KEY_C"},
    {description = "V", data = "KEY_V"},
    {description = "X", data = "KEY_X"},
    {description = "Z", data = "KEY_Z"},
    {description = "B", data = "KEY_B"},
    {description = "G", data = "KEY_G"},
    {description = "J", data = "KEY_J"},
    {description = "K", data = "KEY_K"},
    {description = "R", data = "KEY_R"},
    {description = "Desativado / Disabled", data = "NONE"},
}

configuration_options = {
    {
        name = "KEY_SPIRIT",
        label = "Tecla da projeção",
        hover = "Sai do corpo ou volta a ele. Em caso de conflito com os outros atalhos, usa a primeira tecla livre entre X, V e B.",
        options = {
            {description = "X (Padrão)", data = "KEY_X"},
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
        label = "Tecla do modo selvagem (Feral stance)",
        hover = "Corre de quatro gastando estamina, ganhando velocidade extra e 1.5x de dano.",
        options = key_options,
        default = "KEY_Z",
    },
    {
        name = "KEY_HOOD",
        label = "Tecla: Capuz (Hood Toggle Key)",
        hover = "Coloca ou tira o capuz de gatinho. Quando levantado (sem chapéu), impede que a Yuna se molhe na chuva.",
        options = hood_key_options,
        default = "KEY_H",
    },
    {
        name = "KEY_DODGE",
        label = "Tecla: Rolamento / Blink",
        hover = "Rolamento felino (Yuna) ou Blink (animal possuído) com breve invulnerabilidade. Custa 10 de mana e tem recarga de 1.5s.",
        options = {
            {description = "Mouse3 / Botão do Meio (Padrão)", data = "MOUSEBUTTON_MIDDLE"},
            {description = "C", data = "KEY_C"},
            {description = "V", data = "KEY_V"},
            {description = "B", data = "KEY_B"},
            {description = "G", data = "KEY_G"},
            {description = "J", data = "KEY_J"},
            {description = "K", data = "KEY_K"},
            {description = "R", data = "KEY_R"},
            {description = "Q", data = "KEY_Q"},
            {description = "Left Alt", data = "KEY_LALT"},
        },
        default = "MOUSEBUTTON_MIDDLE",
    },
    {
        name = "KEY_MEDITATE",
        label = "Tecla: Meditação",
        hover = "Senta para meditar: regenera mana (+3.5/s), sanidade (+2.5/min) e vida (+0.5/s), consumindo fome (-0.5/s).",
        options = {
            {description = "V (Padrão)", data = "KEY_V"},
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
        label = "Capuz Inicial (Starting Hood)",
        hover = "Escolha se Yuna começa com o capuz abaixado ou levantado.",
        options = {
            {description = "Abaixado (Hood Down)", data = false},
            {description = "Levantado (Hood Up)", data = true},
        },
        default = false,
    },
    {
        name = "QUAD_SPEED_MULT",
        label = "Velocidade de 4 Patas (4-Paw Speed)",
        hover = "Multiplicador de velocidade ao correr de 4 patas.",
        options = {
            {description = "+25% (1.25x)", data = 1.25},
            {description = "+40% (1.40x - Padrão)", data = 1.40},
            {description = "+50% (1.50x)", data = 1.50},
            {description = "+65% (1.65x)", data = 1.65},
        },
        default = 1.40,
    },
    {
        name = "QUAD_HUNGER_MULT",
        label = "Gasto de Fome de 4 Patas",
        hover = "Multiplicador de gasto de fome enquanto estiver no modo de 4 patas.",
        options = {
            {description = "Normal (1.0x)", data = 1.0},
            {description = "+15% (1.15x - Padrão)", data = 1.15},
            {description = "+25% (1.25x)", data = 1.25},
        },
        default = 1.15,
    },
    {
        name = "NIGHT_VISION_MODE",
        label = "Visão Noturna Felina (Night Vision)",
        hover = "Define quando a visão noturna felina da Yuna fica ativa.",
        options = {
            {description = "Sempre à Noite/Cavernas (Padrão)", data = "always"},
            {description = "No escuro, só no modo selvagem", data = "quad"},
            {description = "Desativada (Off)", data = "off"},
        },
        default = "always",
    },
    {
        name = "CLAW_DAMAGE",
        label = "Dano das Garras (Claw Damage)",
        hover = "Dano causado pelas garras quando desarmada ou no modo 4 patas.",
        options = {
            {description = "27.2 (Machado)", data = 27.2},
            {description = "34.0 (Lança - Padrão)", data = 34.0},
            {description = "42.5 (Tentáculo/Forte)", data = 42.5},
        },
        default = 34.0,
    },
    {
        name = "YUNA_HEALTH",
        label = "Vida Máxima (Max Health)",
        hover = "Quantidade de vida inicial da Yuna.",
        options = {
            {description = "125", data = 125},
            {description = "150 (Padrão)", data = 150},
            {description = "175", data = 175},
            {description = "200", data = 200},
        },
        default = 150,
    },
    {
        name = "YUNA_HUNGER",
        label = "Fome Máxima (Max Hunger)",
        hover = "Quantidade de fome máxima da Yuna.",
        options = {
            {description = "125", data = 125},
            {description = "150 (Padrão)", data = 150},
            {description = "175", data = 175},
            {description = "200", data = 200},
        },
        default = 150,
    },
    {
        name = "YUNA_SANITY",
        label = "Sanidade Máxima (Max Sanity)",
        hover = "Quantidade de sanidade máxima da Yuna.",
        options = {
            {description = "125", data = 125},
            {description = "150 (Padrão)", data = 150},
            {description = "175", data = 175},
            {description = "200", data = 200},
        },
        default = 150,
    },
}
