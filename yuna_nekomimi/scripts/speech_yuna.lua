-- Read the generic dialogue from the installed game. Each character needs
-- independent tables because DST and mods can add inspections after loading.
local L = require("yuna_strings")

local function GetPortuguese()
    if LanguageTranslator.languages.pt then return LanguageTranslator end
    local translator = Translator()
    local file = require("languages/loc").GetStringFile(LANGUAGE.PORTUGUESE_BR)
    translator:LoadPOFile(file, "pt")
    return translator
end

local translator
local overrides = {}
if L.language == "pt_BR" then
    local ok, result = pcall(GetPortuguese)
    if ok then translator = result end
    overrides = {
        ["ACTIONFAIL.SAIL.REPAIR"] = "Não precisa de conserto.",
        ["ANNOUNCE_NODANGERAFK"] = "Agora não é hora de fugir da briga!",
        ["DESCRIBE.ABIGAIL"] = "Ah, que lacinho fofo!",
        ["DESCRIBE.BAT"] = "Ai! Que susto!",
        ["DESCRIBE.DRAGONFLYCHEST"] = "Quase tão seguro quanto um cofre!",
        ["DESCRIBE.MIGRATION_PORTAL.FULL"] = "Parece que está cheio do outro lado.",
        ["DESCRIBE.MIGRATION_PORTAL.GENERIC"] = "Talvez eu encontre meus amigos do outro lado.",
        ["DESCRIBE.MIGRATION_PORTAL.OPEN"] = "Se eu atravessar, ainda vou ser eu?",
        ["DESCRIBE.MUSHTREE_TALL_WEBBED"] = "As aranhas devem gostar muito desta árvore.",
        ["DESCRIBE.ROCKY"] = "Que garras assustadoras!",
        ["DESCRIBE.ROTTENEGG"] = "Eca! Que fedor!",
        ["DESCRIBE.SPOILED_FOOD"] = "Uma bola de comida podre cheia de pelos.",
        ["DESCRIBE.WAXWELLJOURNAL"] = "Sinistro.",
    }
end

local function CopySpeech(source, prefix)
    local lines = {}
    for key, value in pairs(source) do
        local path = prefix .. key
        if type(value) == "table" then
            lines[key] = CopySpeech(value, path .. ".")
            -- Several inspections now have separate lines for acid, upgrades, etc.
            if overrides[path] then
                if lines[key].GENERIC then
                    lines[key].GENERIC = overrides[path]
                elseif path == "DESCRIBE.ABIGAIL" then
                    lines[key].LEVEL1 = overrides[path]
                end
            end
        elseif type(value) == "string" and translator ~= nil then
            lines[key] = overrides[path] or translator:GetTranslatedString(
                "STRINGS.CHARACTERS.GENERIC." .. path, "pt") or value
        else
            lines[key] = overrides[path] or value
        end
    end
    return lines
end

local speech = CopySpeech(require("speech_wilson"), "")
speech.DESCRIBE.CATCOON = L.inspect_catcoon
speech.DESCRIBE.FISH = L.inspect_fish
speech.DESCRIBE.PONDFISH = L.inspect_fish
speech.DESCRIBE.FISH_COOKED = L.inspect_fish_cooked
speech.DESCRIBE.HOUND = L.inspect_hound
speech.DESCRIBE.MONSTERMEAT = L.inspect_monstermeat
speech.DESCRIBE_GENERIC = L.inspect_describe_generic
return speech
