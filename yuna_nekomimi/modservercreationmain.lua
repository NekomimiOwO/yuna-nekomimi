-- DST loads this file for enabled server mods after reading their settings.
-- Translate only Yuna's own metadata. Leave the native window and buttons alone.
local function NormalizeLanguage(language)
    if language == "pt" or language == "pt_BR" or language == "pt-br" then return "pt_BR" end
    if language == "zh" or language == "zhr" or language == "chs" or language == "zh_CN" or language == "zh-cn" then return "zh" end
    if language == "en" then return "en" end
    return nil
end

local function Translate(info)
    if not (info and info.yuna_menu_text and info.configuration_options) then return end
    local language = NormalizeLanguage(GLOBAL.LOC.GetLocaleCode()) or "en"
    for _, option in ipairs(info.configuration_options) do
        if option.name == "YUNA_LANGUAGE" then
            language = NormalizeLanguage(option.saved) or language
            break
        end
    end

    local translations = info.yuna_menu_text
    local function text(entry, fallback)
        return (entry and entry[language]) or fallback
    end
    info.name = text(translations.name, info.name)
    info.description = text(translations.description, info.description)
    local option_texts = translations.options
    if not option_texts then return end
    for _, option in ipairs(info.configuration_options) do
        local option_text = option_texts[option.name]
        if option_text then
            option.label = text(option_text.label, option.label)
            option.hover = text(option_text.hover, option.hover)
            local choices = option_text.choices
            if choices then
                for j, choice in ipairs(option.options) do
                    local choice_text = choices[j]
                    if choice_text then
                        choice.description = text(choice_text.description, choice.description)
                        choice.hover = text(choice_text.hover, choice.hover)
                    end
                end
            end
        end
    end
end

Translate(modinfo)

local path = "screens/redux/modconfigurationscreen"
local ConfigScreen = require(path)
if not ConfigScreen._yuna_language_hook then
    ConfigScreen._yuna_language_hook = true
    AddClassPostConstruct(path, function(screen)
        local info = GLOBAL.KnownModIndex:GetModInfo(screen.modname)
        if screen.client_config or not (info and info.yuna_menu_text) then return end
        local apply = screen.Apply
        screen.Apply = function(self, ...)
            local applied = apply(self, ...)
            Translate(info)
            return applied
        end
    end)
end
